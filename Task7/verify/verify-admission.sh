#!/usr/bin/env bash
# Проверка PodSecurity Admission и Gatekeeper в namespace audit-zone

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAMESPACE="audit-zone"
GATEKEEPER_URL="https://raw.githubusercontent.com/open-policy-agent/gatekeeper/v3.17.1/deploy/gatekeeper.yaml"

pass() { echo "[OK] $*"; }
fail() { echo "[FAIL] $*" >&2; exit 1; }

expect_reject() {
  local manifest="$1"
  local name
  name="$(basename "$manifest" .yaml)"
  if kubectl apply -f "$manifest" >/tmp/task7-reject.log 2>&1; then
    fail "Ожидался отказ для $name"
  fi
  if grep -qiE 'denied|forbidden|violation|restricted|admission webhook' /tmp/task7-reject.log; then
    pass "Отклонён: $name"
  else
    fail "Нет сообщения об отказе для $name"
  fi
  kubectl delete -f "$manifest" --ignore-not-found >/dev/null 2>&1 || true
}

expect_accept() {
  local manifest="$1"
  local name
  name="$(basename "$manifest" .yaml)"
  kubectl apply -f "$manifest"
  kubectl wait --for=condition=Ready "pod/$(kubectl get -f "$manifest" -o jsonpath='{.metadata.name}')" \
    -n "$NAMESPACE" --timeout=120s
  pass "Принят: $name"
  kubectl delete -f "$manifest" --ignore-not-found >/dev/null 2>&1 || true
}

echo "=== Task 7: проверка admission ==="

if ! kubectl cluster-info >/dev/null 2>&1; then
  fail "Кластер недоступен"
fi

if ! kubectl get crd constrainttemplates.templates.gatekeeper.sh >/dev/null 2>&1; then
  echo "[*] Установка Gatekeeper..."
  kubectl apply -f "$GATEKEEPER_URL"
fi

kubectl wait --for=condition=Available deployment/gatekeeper-controller-manager \
  -n gatekeeper-system --timeout=180s

kubectl apply -f "$ROOT/01-create-namespace.yaml"
kubectl apply -f "$ROOT/gatekeeper/constraint-templates/"
kubectl apply -f "$ROOT/gatekeeper/constraints/"

sleep 5

echo ""
echo "--- Небезопасные манифесты (ожидается отказ) ---"
expect_reject "$ROOT/insecure-manifests/01-privileged-pod.yaml"
expect_reject "$ROOT/insecure-manifests/02-hostpath-pod.yaml"
expect_reject "$ROOT/insecure-manifests/03-root-user-pod.yaml"

echo ""
echo "--- Безопасные манифесты (ожидается успех) ---"
expect_accept "$ROOT/secure-manifests/01-secure.yaml"
expect_accept "$ROOT/secure-manifests/02-secure.yaml"
expect_accept "$ROOT/secure-manifests/03-secure.yaml"

echo ""
echo "=== Все проверки admission пройдены ==="
