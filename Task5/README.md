# Задание 5. Сетевые политики Kubernetes

Разграничение трафика между UI и API в одном namespace. Метка `role` определяет роль сервиса.

## Состав

| Файл | Описание |
| --- | --- |
| [non-admin-api-allow.yaml](non-admin-api-allow.yaml) | Сетевые политики (основной артефакт для сдачи) |
| [deploy-services.yaml](deploy-services.yaml) | Namespace + 4 nginx-пода и сервиса |

## Развёртывание

```bash
kubectl apply -f deploy-services.yaml
kubectl wait --for=condition=Ready pod --all -n demo-network-policies --timeout=120s
kubectl apply -f non-admin-api-allow.yaml
```

Альтернатива (как в задании, через `kubectl run`):

```bash
kubectl create namespace demo-network-policies

kubectl run front-end-app --image=nginx --labels role=front-end -n demo-network-policies --expose --port 80
kubectl run back-end-api-app --image=nginx --labels role=back-end-api -n demo-network-policies --expose --port 80
kubectl run admin-front-end-app --image=nginx --labels role=admin-front-end -n demo-network-policies --expose --port 80
kubectl run admin-back-end-api-app --image=nginx --labels role=admin-back-end-api -n demo-network-policies --expose --port 80
```

## Логика политик

| Пара | Разрешённый трафик |
| --- | --- |
| `front-end` ↔ `back-end-api` | Да, в обе стороны |
| `admin-front-end` ↔ `admin-back-end-api` | Да, в обе стороны |
| `front-end` → `admin-back-end-api` | **Нет** |
| `admin-front-end` → `back-end-api` | **Нет** |

Сначала `default-deny` для ingress и egress, затем явные разрешения для двух пар.

## Проверка

```bash
NS=demo-network-policies

# Разрешено: front-end → back-end-api
kubectl exec -n $NS front-end-app -- wget -qO- --timeout=2 http://back-end-api-app

# Разрешено: admin-front-end → admin-back-end-api
kubectl exec -n $NS admin-front-end-app -- wget -qO- --timeout=2 http://admin-back-end-api-app

# Запрещено: front-end → admin-back-end-api (timeout / error)
kubectl exec -n $NS front-end-app -- wget -qO- --timeout=2 http://admin-back-end-api-app

# Запрещено: admin-front-end → back-end-api
kubectl exec -n $NS admin-front-end-app -- wget -qO- --timeout=2 http://back-end-api-app
```

Ожидание: первые две команды возвращают HTML nginx, последние две — ошибку или таймаут.

