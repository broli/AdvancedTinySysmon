#!/usr/bin/env bash
set -euo pipefail

MODE="${1:---poll}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${ADSYMON_JQ_LIB:-$SCRIPT_DIR/../lib}"
STATUS_FILE="${ADSYMON_STATUS_FILE:-${XDG_RUNTIME_DIR:-/dev/shm}/adsymon/status.json}"
INTERVAL_SEC="${ADSYMON_INTERVAL_SEC:-2}"
DISK_DEV="${ADSYMON_DISK:-}"

OFFLINE_JSON='[{"name":"adsymon","full_text":"adsymon offline","color":"#71717a"}]'
JQ_FILTER='
  include "adsymon";
  def hex($s):
    if $s == "critical" then "#f87171"
    elif $s == "warning" then "#facc15"
    elif $s == "offline" then "#71717a"
    else "#e6e6eb" end;
  collect_segments($disk) | map(
    {name: "adsymon_\(.id)", full_text: .text, color: hex(.sev)} +
    (if .instance != null then {instance: .instance} else {} end)
  )
'

printf '{"version": 1}\n[\n'

if [[ "$MODE" == "--stream" ]]; then
  FIRST=1
  jq --unbuffered -c -L "$LIB_DIR" --arg disk "$DISK_DEV" "$JQ_FILTER" | while IFS= read -r line; do
    if [[ "$FIRST" -eq 1 ]]; then
      printf '%s\n' "$line"
      FIRST=0
    else
      printf ',%s\n' "$line"
    fi
  done
  printf ']\n'
  exit 0
fi

FIRST=1
while true; do
  if [[ -r "$STATUS_FILE" ]]; then
    BLOCKS="$(jq -c -L "$LIB_DIR" --arg disk "$DISK_DEV" "$JQ_FILTER" "$STATUS_FILE" 2>/dev/null || printf '%s' "$OFFLINE_JSON")"
  else
    BLOCKS="$OFFLINE_JSON"
  fi

  if [[ "$FIRST" -eq 1 ]]; then
    printf '%s\n' "$BLOCKS"
    FIRST=0
  else
    printf ',%s\n' "$BLOCKS"
  fi

  if [[ "$MODE" == "--once" ]]; then
    printf ']\n'
    exit 0
  fi

  sleep "$INTERVAL_SEC"
done
