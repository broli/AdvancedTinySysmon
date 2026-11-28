#!/usr/bin/env bash
set -euo pipefail

MODULE="${1:-all}"
INTERVAL_SEC="${2:-2}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${ADSYMON_JQ_LIB:-$SCRIPT_DIR/../lib}"
STATUS_FILE="${ADSYMON_STATUS_FILE:-${XDG_RUNTIME_DIR:-/dev/shm}/adsymon/status.json}"
DISK_DEV="${ADSYMON_DISK:-}"

render_once() {
  local mod="$1"
  if [[ ! -r "$STATUS_FILE" ]]; then
    printf 'adsymon --\n'
    return
  fi

  jq -r -L "$LIB_DIR" --arg mod "$mod" --arg disk "$DISK_DEV" '
    include "adsymon";
    collect_segments($disk) as $s |
    if $mod == "all" then
      if ($s | length) > 0 then ($s | map(.text) | join("  |  ")) else "adsymon" end
    else
      ($s | map(select(.id == $mod) | .text)) as $m |
      if ($m | length) > 0 then ($m | join("  |  ")) else "\($mod | ascii_upcase) n/a" end
    end
  ' "$STATUS_FILE" 2>/dev/null || printf 'adsymon --\n'
}

if [[ "$MODULE" == "watch" ]]; then
  while true; do
    render_once "all"
    sleep "$INTERVAL_SEC"
  done
else
  render_once "$MODULE"
fi
