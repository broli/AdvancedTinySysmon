#!/usr/bin/env bash
set -euo pipefail

MODE="${1:---loop}"
INTERVAL_SEC="${ADSYMON_INTERVAL_SEC:-2}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${ADSYMON_JQ_LIB:-$SCRIPT_DIR/../lib}"
STATUS_FILE="${ADSYMON_STATUS_FILE:-${XDG_RUNTIME_DIR:-/dev/shm}/adsymon/status.json}"
DISK_DEV="${ADSYMON_DISK:-}"

emit_tags() {
  if [[ ! -r "$STATUS_FILE" ]]; then
    printf 'summary|string|adsymon offline\nstate|string|offline\n\n'
    return
  fi

  jq -r -L "$LIB_DIR" --arg disk "$DISK_DEV" '
    include "adsymon";
    collect_segments($disk) as $s |
    "cpu_pct|int|\((.cpu.usage_pct // 0) | round)\n" +
    "mem_pct|int|\((.memory.usage_pct // 0) | round)\n" +
    "summary|string|\(if ($s | length) > 0 then ($s | map(.text) | join("  |  ")) else "adsymon" end)\n" +
    "state|string|\(worst_sev($s | map(.sev)))\n"
  ' "$STATUS_FILE" 2>/dev/null || printf 'summary|string|adsymon offline\nstate|string|offline\n\n'
}

if [[ "$MODE" == "--once" ]]; then
  emit_tags
  exit 0
fi

while true; do
  emit_tags
  sleep "$INTERVAL_SEC"
done
