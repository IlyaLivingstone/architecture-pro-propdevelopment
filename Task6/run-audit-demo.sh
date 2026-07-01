#!/usr/bin/env bash
# Полный прогон задания 6: Minikube → симуляция → audit.log → анализ

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

chmod +x "$ROOT"/scripts/*.sh "$ROOT"/filter-audit.py 2>/dev/null || true

echo "========================================"
echo " Task 6 — аудит активности Kubernetes"
echo "========================================"
echo ""

"$ROOT/scripts/setup-minikube-audit.sh"
echo ""
"$ROOT/scripts/simulate-incident.sh"
echo ""
sleep 2
"$ROOT/scripts/fetch-audit-log.sh"
echo ""
"$ROOT/scripts/analyse-audit.sh"
