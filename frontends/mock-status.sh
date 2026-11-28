#!/usr/bin/env bash
set -euo pipefail

PROFILE="${1:-normal}"
LOOP="${2:-}"
OUT_DIR="${ADSYMON_OUTPUT_DIR:-${XDG_RUNTIME_DIR:-/dev/shm}/adsymon}"
mkdir -p "$OUT_DIR"

case "$PROFILE" in
  normal)   CPU_U=18.4; CPU_T=49.5; MEM_P=40.0; SWAP_U=0;       IGPU_F=450;  IGPU_T=45.0; DGPU_U=22.0; VRAM_U=2048; DGPU_T=51.0; DSK_U=6.2;  DSK_F=54.3; DSK_T=41.0; FAN=1180 ;;
  warning)  CPU_U=78.2; CPU_T=77.5; MEM_P=80.0; SWAP_U=524288;  IGPU_F=1050; IGPU_T=72.0; DGPU_U=81.0; VRAM_U=6400; DGPU_T=76.0; DSK_U=45.0; DSK_F=83.5; DSK_T=58.0; FAN=2450 ;;
  critical) CPU_U=95.8; CPU_T=89.0; MEM_P=94.0; SWAP_U=4194304; IGPU_F=1250; IGPU_T=86.0; DGPU_U=97.0; VRAM_U=7800; DGPU_T=87.0; DSK_U=92.0; DSK_F=93.2; DSK_T=71.0; FAN=3800 ;;
  *)
    printf 'unknown profile: %s (expected: normal, warning, critical)\n' "$PROFILE" >&2
    exit 2
    ;;
esac

write_sample() {
  local ts=$(( $(date +%s) * 1000 ))
  jq -nc \
    --argjson ts "$ts" \
    --argjson cpu_u "$CPU_U" --argjson cpu_t "$CPU_T" \
    --argjson mem_p "$MEM_P" --argjson swap_u "$SWAP_U" \
    --argjson igpu_f "$IGPU_F" --argjson igpu_t "$IGPU_T" \
    --argjson dgpu_u "$DGPU_U" --argjson vram_u "$VRAM_U" --argjson dgpu_t "$DGPU_T" \
    --argjson dsk_u "$DSK_U" --argjson dsk_f "$DSK_F" --argjson dsk_t "$DSK_T" \
    --argjson fan "$FAN" '
    (32768000 * $mem_p / 100 | round) as $mem_used |
    (1024000000 * $dsk_f / 100 | round) as $dsk_used |
    {
      timestamp_ms: $ts,
      cpu: {usage_pct: $cpu_u, temp_c: $cpu_t},
      memory: {
        total_kb: 32768000,
        available_kb: (32768000 - $mem_used),
        used_kb: $mem_used,
        usage_pct: $mem_p,
        swap_total_kb: 8388608,
        swap_used_kb: $swap_u
      },
      gpu: {
        "pci-0000:00:02.0": {
          freq_mhz: $igpu_f,
          max_freq_mhz: 1300,
          freq_pct: (($igpu_f / 1300 * 10000 | round) / 100),
          temp_c: $igpu_t
        },
        "pci-0000:01:00.0": {
          usage_pct: $dgpu_u,
          vram_used_mb: $vram_u,
          vram_total_mb: 8192,
          vram_used_pct: (($vram_u / 8192 * 10000 | round) / 100),
          temp_c: $dgpu_t
        }
      },
      disk: {
        nvme0n1: {
          usage_pct: $dsk_u,
          read_kb: 24800,
          write_kb: 16400,
          io_ticks_ms: 240,
          fill_pct: $dsk_f,
          used_kb: $dsk_used,
          avail_kb: (1024000000 - $dsk_used),
          total_kb: 1024000000,
          temp_c: $dsk_t
        }
      },
      fans: {
        "hwmon4/fan1": {rpm: $fan},
        "hwmon4/fan2": {rpm: ($fan - 35)}
      }
    }
  ' > "${OUT_DIR}/.status.json.tmp"
  mv "${OUT_DIR}/.status.json.tmp" "${OUT_DIR}/status.json"
}

if [[ "$LOOP" == "--loop" ]]; then
  while true; do
    write_sample
    sleep 2
  done
else
  write_sample
fi
