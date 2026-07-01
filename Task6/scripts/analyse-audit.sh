#!/usr/bin/env bash
# Шаг 4: анализ audit.log — выделение подозрительных событий

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TASK6_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
AUDIT_LOG="${TASK6_ROOT}/audit.log"
AUDIT_EXTRACT="${TASK6_ROOT}/audit-extract.json"
FILTER_SCRIPT="${TASK6_ROOT}/filter-audit.py"

echo "=== Анализ audit.log ==="

if [[ ! -f "$AUDIT_LOG" ]]; then
  echo "Ошибка: не найден $AUDIT_LOG. Сначала запустите fetch-audit-log.sh" >&2
  exit 1
fi

if [[ ! -f "$FILTER_SCRIPT" ]]; then
  echo "Ошибка: не найден $FILTER_SCRIPT" >&2
  exit 1
fi

python3 "$FILTER_SCRIPT" "$AUDIT_LOG" "$AUDIT_EXTRACT"
echo "=== Готово. Обновите analysis.md по $AUDIT_EXTRACT ==="
