# Task 7 — для ревьюера

Аудит и обеспечение соответствия политике безопасности контейнеров (PodSecurity Admission + OPA Gatekeeper).

## Быстрая проверка

```bash
cd Task7
chmod +x verify/*.sh

# Конфигурация: namespace, Gatekeeper, constraints
./verify/validate-security.sh

# Admission: небезопасные отклоняются, безопасные проходят
./verify/verify-admission.sh
```

Требуется кластер Kubernetes (Minikube или Docker Desktop). Скрипт `verify-admission.sh` при необходимости установит Gatekeeper v3.17.1.

## Что реализовано

| Компонент | Описание |
| --- | --- |
| `01-create-namespace.yaml` | Namespace `audit-zone` с PodSecurity `restricted` |
| `insecure-manifests/` | 3 pod с нарушениями: privileged, hostPath, root (UID 0) |
| `secure-manifests/` | Исправленные манифесты под restricted + Gatekeeper |
| `gatekeeper/` | ConstraintTemplates и Constraints для audit-zone |
| `audit-policy.yaml` | Политика audit log (как в Task 6) |

## Правила Gatekeeper (namespace `audit-zone`)

1. Запрет `privileged: true`
2. Запрет `hostPath` volumes
3. Обязательны `runAsNonRoot: true` и `readOnlyRootFilesystem: true`
4. Запрет `runAsUser: 0`

## Ожидаемый результат verify-admission.sh

- `01-privileged-pod.yaml`, `02-hostpath-pod.yaml`, `03-root-user-pod.yaml` — **отклонены**
- `01-secure.yaml`, `02-secure.yaml`, `03-secure.yaml` — **созданы и Ready**

## Контекст PropDevelopment

Единый специалист ИБ не контролирует все деплои — PodSecurity и Gatekeeper блокируют небезопасные pod до запуска, дополняя RBAC (Task 4) и audit log (Task 6).
