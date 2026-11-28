#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-notify}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${ADSYMON_JQ_LIB:-$SCRIPT_DIR/../lib}"
STATUS_FILE="${ADSYMON_STATUS_FILE:-${XDG_RUNTIME_DIR:-/dev/shm}/adsymon/status.json}"

if [[ ! -r "$STATUS_FILE" ]]; then
  MSG="adsymon offline ($STATUS_FILE not found)"
  if [[ "$ACTION" == "notify" ]] && command -v notify-send >/dev/null 2>&1; then
    notify-send -u low "adsymon" "$MSG"
    exit 0
  fi
  printf '%s\n' "$MSG" >&2
  exit 1
fi

RAW="$(jq -r -L "$LIB_DIR" '
  include "adsymon";
  def detail_gib($v; $div): if $v == null then "--" else "\(($v / $div * 10 | round) / 10) GiB" end;
  def detail_temp($v): if $v == null then "" else "  (\($v | round)°C)" end;

  collect_segments("") as $s |
  (if worst_sev($s | map(.sev)) == "critical" then "critical" else "normal" end),
  (if .cpu != null then "CPU       \(pct(.cpu.usage_pct))\(detail_temp(.cpu.temp_c))" else empty end),
  (if .memory != null then
    "Memory    \(detail_gib(.memory.used_kb; 1048576)) / \(detail_gib(.memory.total_kb; 1048576)) (\(pct(.memory.usage_pct)))" +
    (if (.memory.swap_used_kb // 0) > 0 then " | Swap \(detail_gib(.memory.swap_used_kb; 1048576))" else "" end)
   else empty end),
  ((.disk // {} | to_entries[]) |
    "Disk      \(.key): \(pct(.value.fill_pct // .value.usage_pct))" +
    (if .value.used_kb != null then " (\(detail_gib(.value.used_kb; 1048576)) / \(detail_gib(.value.total_kb; 1048576)))" else "" end) +
    detail_temp(.value.temp_c)),
  ((.gpu // {} | to_entries[]) |
    "GPU       \(.key): \(pct(.value.usage_pct // .value.freq_pct))" +
    (if .value.vram_used_mb != null then " | VRAM \(detail_gib(.value.vram_used_mb; 1024)) / \(detail_gib(.value.vram_total_mb; 1024)) (\(pct(.value.vram_used_pct)))" else "" end) +
    (if .value.freq_mhz != null then " | \(.value.freq_mhz) MHz" else "" end) +
    detail_temp(.value.temp_c)),
  ((.fans // {} | to_entries[]) | select(.value.rpm != null) |
    "Fan       \(.key): \(.value.rpm | round) RPM")
' "$STATUS_FILE")" || {
  printf 'adsymon: failed to parse %s\n' "$STATUS_FILE" >&2
  exit 1
}

URGENCY="${RAW%%$'\n'*}"
if [[ "$RAW" == *$'\n'* ]]; then
  LINES="${RAW#*$'\n'}"
else
  LINES="no metrics in $STATUS_FILE"
fi

case "$ACTION" in
  print)
    printf '%s\n' "$LINES"
    ;;
  notify)
    if command -v notify-send >/dev/null 2>&1; then
      notify-send -u "$URGENCY" -a "adsymon" "System Metrics" "$LINES"
    else
      printf '%s\n' "$LINES"
    fi
    ;;
  menu)
    CHOICE=""
    if command -v fuzzel >/dev/null 2>&1; then
      CHOICE="$(printf '%s\n' "$LINES" | fuzzel --dmenu -p "adsymon > " || true)"
    elif command -v rofi >/dev/null 2>&1; then
      CHOICE="$(printf '%s\n' "$LINES" | rofi -dmenu -p "adsymon" || true)"
    elif command -v wofi >/dev/null 2>&1; then
      CHOICE="$(printf '%s\n' "$LINES" | wofi --dmenu -p "adsymon" || true)"
    else
      printf '%s\n' "$LINES"
      exit 0
    fi
    if [[ -n "$CHOICE" ]]; then
      command -v wl-copy >/dev/null 2>&1 && printf '%s' "$CHOICE" | wl-copy
      command -v notify-send >/dev/null 2>&1 && notify-send -a "adsymon" "Copied metric" "$CHOICE"
    fi
    ;;
  *)
    printf 'unknown action: %s (expected: print, notify, menu)\n' "$ACTION" >&2
    exit 2
    ;;
esac
