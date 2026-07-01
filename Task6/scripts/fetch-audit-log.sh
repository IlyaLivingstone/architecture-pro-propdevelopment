#!/usr/bin/env bash
# Шаг 3: получение audit.log из stdout kube-apiserver

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TASK6_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
AUDIT_LOG="${TASK6_ROOT}/audit.log"
APISERVER_POD="${APISERVER_POD:-kube-apiserver-minikube}"

echo "=== Получение audit.log ==="

if ! kubectl get pod -n kube-system "$APISERVER_POD" >/dev/null 2>&1; then
  echo "Ошибка: pod $APISERVER_POD не найден в kube-system" >&2
  exit 1
fi

kubectl logs -n kube-system "$APISERVER_POD" --tail=-1 \
  | grep '"apiVersion":"audit.k8s.io' > "$AUDIT_LOG"

LINES="$(wc -l < "$AUDIT_LOG" | tr -d ' ')"
if [[ "$LINES" -eq 0 ]]; then
  echo "Ошибка: audit-события не найдены. Проверьте audit-policy и simulate-incident.sh" >&2
  exit 1
fi

echo "[*] Сохранено $LINES событий в $AUDIT_LOG"
echo "=== Готово ==="
