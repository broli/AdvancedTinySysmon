#!/usr/bin/env bash
set -euo pipefail

MODE="${1:---loop}"
INTERVAL_SEC="${ADSYMON_INTERVAL_SEC:-2}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${ADSYMON_JQ_LIB:-$SCRIPT_DIR/../lib}"
STATUS_FILE="${ADSYMON_STATUS_FILE:-${XDG_RUNTIME_DIR:-/dev/shm}/adsymon/status.json}"
DISK_DEV="${ADSYMON_DISK:-}"

OFFLINE_JSON='{"online":false,"cpu":"adsymon offline","cpu_sev":"offline","mem":"","mem_sev":"offline","disk":"","disk_sev":"offline","gpu":"","gpu_sev":"offline","fan":""}'

emit_json() {
  if [[ ! -r "$STATUS_FILE" ]]; then
    printf '%s\n' "$OFFLINE_JSON"
    return
  fi

  jq -c -L "$LIB_DIR" --arg disk "$DISK_DEV" '
    include "adsymon";
    collect_segments($disk) as $s |
    def first_seg($id): ($s | map(select(.id == $id))[0]);
    ($s | map(select(.id == "gpu"))) as $gpus |
    first_seg("cpu") as $c |
    first_seg("memory") as $m |
    first_seg("disk") as $d |
    first_seg("fan") as $f |
    {
      online: true,
      cpu: ($c.text // ""),
      cpu_sev: ($c.sev // "offline"),
      mem: ($m.text // ""),
      mem_sev: ($m.sev // "normal"),
      disk: ($d.text // ""),
      disk_sev: ($d.sev // "normal"),
      gpu: ($gpus | map(.text) | join("  |  ")),
      gpu_sev: (if ($gpus | length) > 0 then worst_sev($gpus | map(.sev)) else "normal" end),
      fan: ($f.text // "")
    }
  ' "$STATUS_FILE" 2>/dev/null || printf '%s\n' "$OFFLINE_JSON"
}

if [[ "$MODE" == "--once" ]]; then
  emit_json
  exit 0
fi

while true; do
  emit_json
  sleep "$INTERVAL_SEC"
done
