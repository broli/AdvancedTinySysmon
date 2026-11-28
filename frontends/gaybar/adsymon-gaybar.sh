#!/usr/bin/env bash
set -euo pipefail

MODE="${1:---text}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${ADSYMON_JQ_LIB:-$SCRIPT_DIR/../lib}"
STATUS_FILE="${ADSYMON_STATUS_FILE:-${XDG_RUNTIME_DIR:-/dev/shm}/adsymon/status.json}"
DISK_DEV="${ADSYMON_DISK:-}"

if [[ ! -r "$STATUS_FILE" ]]; then
  case "$MODE" in
    --json) printf '{"text":"adsymon --","tooltip":"adsymon offline","alt":"offline","class":"offline"}\n' ;;
    --notify)
      if command -v notify-send >/dev/null 2>&1; then
        notify-send -u low "adsymon" "Offline ($STATUS_FILE not found)"
      else
        printf 'adsymon offline (%s)\n' "$STATUS_FILE" >&2
      fi
      ;;
    *) printf 'adsymon --\n' ;;
  esac
  exit 0
fi

OUT="$(jq -r -L "$LIB_DIR" --arg disk "$DISK_DEV" --arg mode "$MODE" '
  include "adsymon";
  collect_segments($disk) as $s |
  worst_sev($s | map(.sev)) as $sev |
  (if ($s | length) > 0 then ($s | map(.text) | join("  |  ")) else "adsymon" end) as $txt |
  ($s | map(.tip) | join("\n")) as $tip |
  if $mode == "--json" then {text: $txt, tooltip: $tip, alt: $sev, class: $sev} | tojson
  elif $mode == "--notify" then $tip
  else $txt end
' "$STATUS_FILE")"

if [[ "$MODE" == "--notify" ]] && command -v notify-send >/dev/null 2>&1; then
  notify-send "adsymon" "$OUT"
else
  printf '%s\n' "$OUT"
fi
