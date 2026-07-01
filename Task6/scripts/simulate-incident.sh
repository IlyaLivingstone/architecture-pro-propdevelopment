#!/usr/bin/env bash
# Симуляция подозрительных действий для генерации событий в audit.log
# (шаг 2 задания 6)

set -euo pipefail

NAMESPACE="secure-ops"
ORIGINAL_NS="$(kubectl config view --minify -o jsonpath='{..namespace}' 2>/dev/null || echo default)"

restore_context() {
  kubectl config set-context --current --namespace="${ORIGINAL_NS:-default}" >/dev/null 2>&1 || true
}
trap restore_context EXIT

echo "=== Симуляция инцидентов ==="

kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -
kubectl config set-context --current --namespace="$NAMESPACE"

kubectl create serviceaccount monitoring --dry-run=client -o yaml | kubectl apply -f -
kubectl delete pod attacker-pod privileged-pod -n "$NAMESPACE" --ignore-not-found >/dev/null 2>&1 || true
kubectl run attacker-pod --image=alpine --restart=Never --command -- sleep 3600

echo "[*] Попытка доступа к secrets от monitoring SA..."
SECRET="$(kubectl get secrets -n kube-system -o name 2>/dev/null | head -1 | cut -d/ -f2 || true)"
if [[ -n "$SECRET" ]]; then
  kubectl get secret "$SECRET" -n kube-system \
    --as="system:serviceaccount:${NAMESPACE}:monitoring" 2>/dev/null || true
fi

echo "[*] Создание privileged pod..."
kubectl apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: privileged-pod
  namespace: ${NAMESPACE}
spec:
  containers:
    - name: pwn
      image: alpine
      command: ["sleep", "3600"]
      securityContext:
        privileged: true
  restartPolicy: Never
EOF

echo "[*] Попытка exec в pod kube-system..."
COREDNS="$(kubectl get pods -n kube-system -l k8s-app=kube-dns -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)"
if [[ -n "$COREDNS" ]]; then
  kubectl exec -n kube-system "$COREDNS" -- /coredns -version 2>/dev/null || true
fi

echo "[*] Попытка удаления audit-policy (ConfigMap-маркер)..."
kubectl create configmap audit-policy -n kube-system --from-literal=policy=enabled --dry-run=client -o yaml | kubectl apply -f - 2>/dev/null || true
kubectl delete configmap audit-policy -n kube-system 2>/dev/null || true

echo "[*] Создание RoleBinding с cluster-admin..."
kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: escalate-binding
  namespace: ${NAMESPACE}
subjects:
  - kind: ServiceAccount
    name: monitoring
    namespace: ${NAMESPACE}
roleRef:
  kind: ClusterRole
  name: cluster-admin
  apiGroup: rbac.authorization.k8s.io
EOF

echo "=== Симуляция завершена ==="
