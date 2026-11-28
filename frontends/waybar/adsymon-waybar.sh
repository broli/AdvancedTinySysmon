#!/usr/bin/env bash
set -euo pipefail

MODULE="${1:-all}"
case "$MODULE" in
  cpu|memory|disk|igpu|dgpu|all) ;;
  *)
    printf 'unknown module: %s (expected: cpu, memory, disk, igpu, dgpu, all)\n' "$MODULE" >&2
    exit 2
    ;;
esac

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${ADSYMON_JQ_LIB:-$SCRIPT_DIR/../lib}"
STATUS_FILE="${ADSYMON_STATUS_FILE:-${XDG_RUNTIME_DIR:-/dev/shm}/adsymon/status.json}"
DISK_DEV="${ADSYMON_DISK:-}"
IGPU_DEV="${ADSYMON_IGPU:-pci-0000:00:02.0}"
DGPU_DEV="${ADSYMON_DGPU:-pci-0000:01:00.0}"

if [[ ! -r "$STATUS_FILE" ]]; then
  printf '{"text":"--","tooltip":"adsymon offline","class":"offline"}\n'
  exit 0
fi

jq -c -L "$LIB_DIR" \
  --arg mod "$MODULE" \
  --arg disk "$DISK_DEV" \
  --arg igpu "$IGPU_DEV" \
  --arg dgpu "$DGPU_DEV" '
  include "adsymon";
  def offline($name): {text: "\($name) --", tooltip: "\($name): unavailable", class: "offline"};

  def cpu_out:
    if .cpu == null then offline("CPU")
    else {
      text: "CPU \(pct(.cpu.usage_pct))\(temp(.cpu.temp_c))",
      tooltip: "CPU: \(pct(.cpu.usage_pct))\(if .cpu.temp_c != null then " | Temp: \(.cpu.temp_c | round)°C" else "" end)",
      class: cpu_sev(.cpu)
    } end;

  def mem_out:
    if .memory == null then offline("MEM")
    else {
      text: "MEM \(pct(.memory.usage_pct))",
      tooltip: "RAM: \(gib(.memory.used_kb; 1048576)) / \(gib(.memory.total_kb; 1048576)) (\(pct(.memory.usage_pct)))",
      class: sev(.memory.usage_pct; 75; 90)
    } end;

  def disk_out:
    pick_disk(.disk; $disk) as $d |
    if $d == null then offline("DISK")
    else ($d.value.fill_pct // $d.value.usage_pct) as $p | {
      text: "DISK \(pct($p))",
      tooltip: ("Disk \($d.key): " +
        (if $d.value.used_kb != null then "\(gib($d.value.used_kb; 1048576)) / \(gib($d.value.total_kb; 1048576)) (\(pct($p)))"
         else pct($p) end)),
      class: sev($p; 80; 90)
    } end;

  def igpu_out:
    .gpu[$igpu] as $g |
    if $g == null then offline("iGPU")
    else ($g.usage_pct // $g.freq_pct) as $u | {
      text: "iGPU \(pct($u))",
      tooltip: "iGPU (\($igpu)): \(pct($u))\(if $g.freq_mhz != null then " (\($g.freq_mhz)/\($g.max_freq_mhz // "?") MHz)" else "" end)",
      class: gpu_sev($g)
    } end;

  def dgpu_out:
    .gpu[$dgpu] as $g |
    if $g == null then offline("dGPU")
    else {
      text: "dGPU \(pct($g.usage_pct)) VRAM \(pct($g.vram_used_pct))",
      tooltip: "dGPU (\($dgpu)): \(pct($g.usage_pct)) | VRAM: \(gib($g.vram_used_mb; 1024)) / \(gib($g.vram_total_mb; 1024)) (\(pct($g.vram_used_pct)))",
      class: gpu_sev($g)
    } end;

  if $mod == "cpu" then cpu_out
  elif $mod == "memory" then mem_out
  elif $mod == "disk" then disk_out
  elif $mod == "igpu" then igpu_out
  elif $mod == "dgpu" then dgpu_out
  else
    ([cpu_out, mem_out, disk_out, igpu_out, dgpu_out] | map(select(.class != "offline"))) as $live |
    if ($live | length) == 0 then offline("adsymon")
    else {
      text: ($live | map(.text) | join("  |  ")),
      tooltip: ($live | map(.tooltip) | join("\n")),
      class: worst_sev($live | map(.class))
    } end
  end
' "$STATUS_FILE"
