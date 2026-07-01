#!/usr/bin/env bash
# Привязка пользователей и групп к ролям Kubernetes RBAC.
# Пункт 5 задания.

set -euo pipefail

kubectl apply -f - <<'EOF'
# Привилегированная группа — специалист ИБ
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: propdev-security-admins
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: cluster-admin
subjects:
  - kind: Group
    name: security-admins
    apiGroup: rbac.authorization.k8s.io
---
# Только просмотр — менеджеры и аналитики
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: propdev-business-viewers
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: propdev-viewer
subjects:
  - kind: Group
    name: business-viewers
    apiGroup: rbac.authorization.k8s.io
---
# DevOps — полное управление в namespace tenant-services (ЖКУ / умный дом)
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: propdev-devops-tenant-services
  namespace: tenant-services
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: propdev-namespace-admin
subjects:
  - kind: Group
    name: devops-engineers
    apiGroup: rbac.authorization.k8s.io
---
# DevOps — namespace sales
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: propdev-devops-sales
  namespace: sales
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: propdev-namespace-admin
subjects:
  - kind: Group
    name: devops-engineers
    apiGroup: rbac.authorization.k8s.io
---
# Разработчики — отладка без secrets в tenant-services
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: propdev-developers-tenant-services
  namespace: tenant-services
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: propdev-developer
subjects:
  - kind: Group
    name: developers
    apiGroup: rbac.authorization.k8s.io
EOF

echo "✓ ClusterRoleBinding: security-admins → cluster-admin"
echo "✓ ClusterRoleBinding: business-viewers → propdev-viewer"
echo "✓ RoleBinding: devops-engineers → propdev-namespace-admin (sales, tenant-services)"
echo "✓ RoleBinding: developers → propdev-developer (tenant-services)"
