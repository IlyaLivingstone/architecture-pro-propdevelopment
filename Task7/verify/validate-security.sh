#!/usr/bin/env bash
# Проверка конфигурации PodSecurity и Gatekeeper

set -euo pipefail

NAMESPACE="audit-zone"
pass() { echo "[OK] $*"; }
fail() { echo "[FAIL] $*" >&2; exit 1; }

echo "=== Task 7: проверка политик безопасности ==="

enforce="$(kubectl get namespace "$NAMESPACE" -o jsonpath='{.metadata.labels.pod-security\.kubernetes\.io/enforce}' 2>/dev/null || true)"
[[ "$enforce" == "restricted" ]] && pass "PodSecurity enforce=restricted" || fail "PodSecurity enforce=$enforce (ожидалось restricted)"

audit="$(kubectl get namespace "$NAMESPACE" -o jsonpath='{.metadata.labels.pod-security\.kubernetes\.io/audit}' 2>/dev/null || true)"
[[ "$audit" == "restricted" ]] && pass "PodSecurity audit=restricted" || fail "PodSecurity audit=$audit"

kubectl get deployment gatekeeper-controller-manager -n gatekeeper-system >/dev/null 2>&1 \
  && pass "Gatekeeper controller установлен" \
  || fail "Gatekeeper controller не найден"

ready="$(kubectl get deployment gatekeeper-controller-manager -n gatekeeper-system \
  -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo 0)"
[[ "${ready:-0}" -ge 1 ]] && pass "Gatekeeper controller готов (replicas=$ready)" \
  || fail "Gatekeeper controller не готов"

check_constraint() {
  local resource="$1"
  local name="$2"
  kubectl get "$resource" "$name" >/dev/null 2>&1 \
    && pass "Constraint $name" \
    || fail "Constraint $name не найден ($resource)"
}

check_constraint k8spspprivilegedcontainer deny-privileged
check_constraint k8spsphostfilesystem deny-hostpath
check_constraint k8scontainersecurity require-container-security

echo ""
echo "=== Конфигурация в порядке ==="
