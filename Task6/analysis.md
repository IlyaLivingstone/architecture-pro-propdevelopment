# Отчёт по результатам анализа Kubernetes Audit Log

## Подозрительные события

1. Доступ к секретам:
   - Кто: `system:serviceaccount:secure-ops:monitoring` (инициатор — `minikube-user`, impersonation)
   - Где: namespace `kube-system`, secret `bootstrap-token-41u1k3`
   - Почему подозрительно: service account из пользовательского namespace пытается прочитать секрет в системном namespace. RBAC отклонил запрос (код 403), но попытка зафиксирована — признак разведки или компрометации SA.

2. Привилегированные поды:
   - Кто: `minikube-user`
   - Комментарий: в namespace `secure-ops` создан pod `privileged-pod` с `securityContext.privileged: true` (код 201). Pod получает расширенный доступ к ресурсам хоста; admission-политики не заблокировали создание.

3. Использование kubectl exec в чужом поде:
   - Кто: `minikube-user`
   - Что делал: выполнил `kubectl exec` в pod `coredns-7d764666f9-txmjj` (namespace `kube-system`), команда `/coredns -version` (код 101 — websocket-сессия). Выполнение команд в системном pod вне штатных процедур эксплуатации.

4. Создание RoleBinding с правами cluster-admin:
   - Кто: `minikube-user`
   - К чему привело: создан RoleBinding `escalate-binding` в namespace `secure-ops`; service account `monitoring` получил роль `cluster-admin` (код 201). Эскалация привилегий — SA из пользовательского namespace получает полный контроль над кластером.

5. Удаление audit-policy.yaml:
   - Кто: `minikube-user`
   - Возможные последствия: удалён ConfigMap `audit-policy` в namespace `kube-system` (код 200). Сокрытие или подмена объектов, связанных с аудитом, затрудняет расследование инцидентов и восстановление картины событий.

## Вывод

Инициатором действий выступил `minikube-user` (группа `system:masters`); попытка доступа к secrets выполнялась от имени SA `monitoring` через impersonation.

Вредоносными считаются: чтение secrets в `kube-system` (даже при отказе RBAC), создание privileged pod, exec в системном pod CoreDNS, назначение `cluster-admin` через RoleBinding и удаление ConfigMap `audit-policy`.

Компрометацией кластера можно считать успешную эскалацию привилегий: RoleBinding `escalate-binding` дал SA `monitoring` права `cluster-admin`. Дополнительный риск — privileged pod с доступом к ресурсам узла.

Ошибки политики RBAC: нет ограничения на создание RoleBinding с ролью `cluster-admin`; `minikube-user` может выполнять опасные операции без согласования с ИБ. Доступ к secrets из чужого namespace корректно заблокирован (403), но попытка не вызывает алерт. Рекомендуется: review изменений RBAC, admission-контроль privileged pods, алерты на exec в `kube-system` и удаление объектов с `audit` в имени.
