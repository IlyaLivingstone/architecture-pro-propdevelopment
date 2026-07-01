# Задание 4. RBAC в Kubernetes

Организация ролевого доступа к кластеру PropDevelopment с учётом доменной структуры и требований безопасности из кейса.

## Состав решения

| Файл | Описание |
| --- | --- |
| [rbac-roles-table.md](rbac-roles-table.md) | Таблица ролей, полномочий и групп пользователей |
| [create-users.sh](create-users.sh) | Создание пользователей (CSR + kubeconfig) |
| [create-roles.sh](create-roles.sh) | Создание namespaces и ClusterRoles |
| [bind-users-to-roles.sh](bind-users-to-roles.sh) | Привязка групп к ролям |

## Быстрый старт (Docker Desktop Kubernetes)

```bash
cd Task4
chmod +x *.sh

./create-roles.sh
./create-users.sh
./bind-users-to-roles.sh
```

## Проверка прав

```bash
# ИБ — полный доступ
kubectl auth can-i get secrets -n tenant-services --as=security-admin --as-group=security-admins

# Аналитик — чтение pods, без secrets
kubectl auth can-i get pods -n tenant-services --as=business-analyst --as-group=business-viewers
kubectl auth can-i get secrets -n tenant-services --as=business-analyst --as-group=business-viewers

# DevOps — управление в своём namespace
kubectl auth can-i create deployment -n tenant-services --as=devops-engineer --as-group=devops-engineers
kubectl auth can-i create deployment -n data --as=devops-engineer --as-group=devops-engineers

# Разработчик — чтение и logs, без secrets
kubectl auth can-i get pods -n tenant-services --as=app-developer --as-group=developers
kubectl auth can-i get pods/log -n tenant-services --as=app-developer --as-group=developers
kubectl auth can-i get secrets -n tenant-services --as=app-developer --as-group=developers
```

Kubeconfig каждого пользователя: `users/<имя>/kubeconfig`.

## Роли

| Роль | Группа | Назначение |
| --- | --- | --- |
| `cluster-admin` | security-admins | ИБ: аудит, secrets, RBAC |
| `propdev-viewer` | business-viewers | Мониторинг без изменений |
| `propdev-namespace-admin` | devops-engineers | Деплой и настройка в namespace домена |
| `propdev-developer` | developers | Отладка приложений |
