#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${ADSYMON_JQ_LIB:-$SCRIPT_DIR/../lib}"
STATUS_FILE="${ADSYMON_STATUS_FILE:-${XDG_RUNTIME_DIR:-/dev/shm}/adsymon/status.json}"
DISK_DEV="${ADSYMON_DISK:-}"

if [[ ! -r "$STATUS_FILE" ]]; then
  printf '#[fg=#71717a]adsymon --#[default]\n'
  exit 0
fi

jq -r -L "$LIB_DIR" --arg disk "$DISK_DEV" '
  include "adsymon";
  def fg($s):
    if $s == "critical" then "#[fg=#f87171]"
    elif $s == "warning" then "#[fg=#facc15]"
    elif $s == "offline" then "#[fg=#71717a]"
    else "#[fg=#e6e6eb]" end;
  collect_segments($disk)
  | map("\(fg(.sev))\(.text)#[default]")
  | join(" #[fg=#52525b]|#[default] ")
' "$STATUS_FILE"
