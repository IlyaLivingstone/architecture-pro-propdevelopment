#!/usr/bin/env bash
# Создание namespaces и ролей Kubernetes RBAC.
# Пункт 4 задания.

set -euo pipefail

kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: sales
  labels:
    domain: sales
---
apiVersion: v1
kind: Namespace
metadata:
  name: tenant-services
  labels:
    domain: tenant-services
---
apiVersion: v1
kind: Namespace
metadata:
  name: data
  labels:
    domain: data
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: propdev-viewer
rules:
  - apiGroups: ["", "apps", "batch", "networking.k8s.io"]
    resources:
      - pods
      - pods/log
      - pods/status
      - services
      - endpoints
      - configmaps
      - events
      - namespaces
      - deployments
      - replicasets
      - statefulsets
      - ingresses
      - jobs
      - cronjobs
    verbs: ["get", "list", "watch"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: propdev-namespace-admin
rules:
  - apiGroups: ["", "apps", "batch", "networking.k8s.io", "autoscaling"]
    resources:
      - pods
      - pods/exec
      - pods/log
      - pods/portforward
      - services
      - endpoints
      - configmaps
      - secrets
      - events
      - persistentvolumeclaims
      - deployments
      - replicasets
      - statefulsets
      - daemonsets
      - jobs
      - cronjobs
      - ingresses
      - networkpolicies
      - horizontalpodautoscalers
    verbs: ["*"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: propdev-developer
rules:
  - apiGroups: [""]
    resources: [pods, pods/log, pods/status, services, endpoints, configmaps, events]
    verbs: ["get", "list", "watch"]
  - apiGroups: [""]
    resources: [pods/exec, pods/portforward]
    verbs: ["create", "get"]
  - apiGroups: ["apps"]
    resources: [deployments, replicasets, statefulsets]
    verbs: ["get", "list", "watch"]
EOF

echo "✓ namespaces: sales, tenant-services, data"
echo "✓ ClusterRoles: propdev-viewer, propdev-namespace-admin, propdev-developer"
echo "  (cluster-admin — встроенная роль Kubernetes)"
