#!/usr/bin/env bash
# Шаг 1: настройка Minikube с audit-policy и запуск кластера

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TASK6_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
# /etc/ssl/certs монтируется в kube-apiserver (workaround из документации Minikube)
AUDIT_DIR="${HOME}/.minikube/files/etc/ssl/certs"
MINIKUBE_DRIVER="${MINIKUBE_DRIVER:-docker}"

if ! command -v minikube >/dev/null 2>&1; then
  echo "Ошибка: minikube не найден. Установите: brew install minikube" >&2
  exit 1
fi

echo "=== Настройка Minikube с audit log ==="

mkdir -p "$AUDIT_DIR"
cp "$TASK6_ROOT/audit-policy.yaml" "$AUDIT_DIR/audit-policy.yaml"
echo "[*] Политика: $AUDIT_DIR/audit-policy.yaml"

if minikube status -f '{{.Host}}' 2>/dev/null | grep -q Running; then
  echo "[*] Останавливаем текущий кластер для применения audit-policy..."
  minikube delete
fi

echo "[*] Запуск Minikube (driver=$MINIKUBE_DRIVER)..."
minikube start --driver="$MINIKUBE_DRIVER" \
  --extra-config=apiserver.audit-policy-file=/etc/ssl/certs/audit-policy.yaml \
  --extra-config=apiserver.audit-log-path=- \
  --extra-config=apiserver.audit-log-maxage=1

kubectl cluster-info
echo "=== Minikube готов ==="
