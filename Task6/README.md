# Задание 6. Аудит активности в Kubernetes

Настройка audit log, симуляция инцидентов и анализ подозрительных событий (контекст PropDevelopment).

## Артефакты для сдачи

| Файл | Описание |
| --- | --- |
| [analysis.md](analysis.md) | Отчёт по подозрительным событиям |
| [audit-extract.json](audit-extract.json) | Выжимка подозрительных событий |
| [filter-audit.py](filter-audit.py) | Скрипт фильтрации audit.log |

## Скрипты

| Скрипт | Описание |
| --- | --- |
| [run-audit-demo.sh](run-audit-demo.sh) | Полный прогон всех шагов |
| [scripts/setup-minikube-audit.sh](scripts/setup-minikube-audit.sh) | Шаг 1: Minikube + audit-policy |
| [scripts/simulate-incident.sh](scripts/simulate-incident.sh) | Шаг 2: симуляция инцидентов |
| [scripts/fetch-audit-log.sh](scripts/fetch-audit-log.sh) | Шаг 3: получение audit.log |
| [scripts/analyse-audit.sh](scripts/analyse-audit.sh) | Шаг 4: анализ событий |

## Ремарка: `simulate-incident.sh`

Внесены минимальные правки для корректной проверки на Minikube:

- **Повторный запуск** — перед созданием pods удаляются `attacker-pod` и `privileged-pod` (иначе `kubectl run` падает с `AlreadyExists` при втором прогоне).
- **kubectl exec** — вместо `cat /etc/resolv.conf` используется `/coredns -version`: образ CoreDNS не содержит `cat`, из‑за этого команда не доходила до API и событие `exec` не попадало в audit log.

Остальная логика симуляции (namespace `secure-ops`, SA `monitoring`, privileged pod, RoleBinding `escalate-binding`, ConfigMap `audit-policy`) без изменений.

## Быстрый старт

```bash
cd Task6
./run-audit-demo.sh
```

Или по шагам:

```bash
./scripts/setup-minikube-audit.sh   # запускает minikube
./scripts/simulate-incident.sh
./scripts/fetch-audit-log.sh
./scripts/analyse-audit.sh
# обновить analysis.md по audit-extract.json
```

## Детектируемые инциденты

1. Доступ к **secrets** от непривилегированных service account
2. Создание **privileged** pods
3. **kubectl exec** в pods namespace `kube-system`
4. **RoleBinding** с ролью `cluster-admin`
5. **Удаление** объектов, связанных с audit-policy
