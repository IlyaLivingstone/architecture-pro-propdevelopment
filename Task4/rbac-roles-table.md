# Таблица ролей Kubernetes RBAC — PropDevelopment

Ролевая модель учитывает структуру компании: домены (продажи, ЖКУ, данные), единственный специалист ИБ, DevOps и разработчики функциональных команд.

| Роль | Права роли | Группы пользователей |
| --- | --- | --- |
| `cluster-admin` (встроенная ClusterRole) | Полный доступ ко всем ресурсам кластера, включая secrets, RBAC, namespaces | `security-admins` — специалист по ИБ |
| `propdev-viewer` (ClusterRole) | Только чтение (`get`, `list`, `watch`) pods, services, deployments, configmaps, events, namespaces. **Без доступа к secrets** | `business-viewers` — менеджеры, бизнес-аналитики, владельцы продуктов |
| `propdev-namespace-admin` (ClusterRole) | Полное управление ресурсами в namespace домена: deployments, services, secrets, configmaps, ingress. Без прав на кластерные RBAC-объекты | `devops-engineers` — DevOps-инженеры доменных команд |
| `propdev-developer` (ClusterRole) | Чтение ресурсов в namespace, `exec`/`logs`/`port-forward` в pods. **Без доступа к secrets** и без изменения deployments | `developers` — разработчики доменных команд |

## Namespaces по доменам PropDevelopment

| Namespace | Домен | Примеры сервисов |
| --- | --- | --- |
| `sales` | Продажи | client-mart-app, client-crm-app, витрина продаж |
| `tenant-services` | ЖКУ и собственники | tenant-core-app, CRM, умный дом (Task 3) |
| `data` | Данные | хранилище, BI, отчётность |

## Принципы

- **Минимальные привилегии** — каждая роль получает только необходимые права.
- **Изоляция по доменам** — DevOps и разработчики работают в своём namespace.
- **Защита secrets** — доступ к секретам только у ИБ (cluster-admin) и DevOps в своём namespace.
- **Связь с кейсом** — ограничение доступа снижает риск утечки данных между клиентами и неконтролируемых изменений без участия ИБ.
