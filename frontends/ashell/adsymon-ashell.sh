#!/usr/bin/env bash
set -euo pipefail

MODE="${1:---loop}"
INTERVAL_SEC="${ADSYMON_INTERVAL_SEC:-2}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${ADSYMON_JQ_LIB:-$SCRIPT_DIR/../lib}"
STATUS_FILE="${ADSYMON_STATUS_FILE:-${XDG_RUNTIME_DIR:-/dev/shm}/adsymon/status.json}"
DISK_DEV="${ADSYMON_DISK:-}"

emit_line() {
  if [[ ! -r "$STATUS_FILE" ]]; then
    printf '{"text":"adsymon --","alt":"offline"}\n'
    return
  fi

  jq -c -L "$LIB_DIR" --arg disk "$DISK_DEV" '
    include "adsymon";
    collect_segments($disk) as $s |
    {
      text: (if ($s | length) > 0 then ($s | map(.text) | join("  |  ")) else "adsymon" end),
      alt: worst_sev($s | map(.sev))
    }
  ' "$STATUS_FILE" 2>/dev/null || printf '{"text":"adsymon --","alt":"offline"}\n'
}

if [[ "$MODE" == "--once" ]]; then
  emit_line
  exit 0
fi

while true; do
  emit_line
  sleep "$INTERVAL_SEC"
done
