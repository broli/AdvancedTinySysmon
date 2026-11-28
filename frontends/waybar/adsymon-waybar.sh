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

STATUS_FILE="${ADSYMON_STATUS_FILE:-${XDG_RUNTIME_DIR:-/dev/shm}/adsymon/status.json}"
DISK_DEV="${ADSYMON_DISK:-nvme0n1}"
IGPU_DEV="${ADSYMON_IGPU:-pci-0000:00:02.0}"
DGPU_DEV="${ADSYMON_DGPU:-pci-0000:01:00.0}"

if [[ ! -r "$STATUS_FILE" ]]; then
  jq -nc --arg f "$STATUS_FILE" '{text:"--",tooltip:"adsymon offline (\($f))",class:"offline"}'
  exit 0
fi

jq -c \
  --arg mod "$MODULE" \
  --arg disk "$DISK_DEV" \
  --arg igpu "$IGPU_DEV" \
  --arg dgpu "$DGPU_DEV" '
  def pct(v): if v == null then "--" else "\((v | round))%" end;
  def temp(v): if v == null then "--" else "\((v | round))°C" end;
  def gib(v; div): if v == null then "--" else "\(((v / div * 10 | round) / 10))G" end;
  def sev(v; w; c): if v == null then "offline" elif v >= c then "critical" elif v >= w then "warning" else "normal" end;
  def offline(name): {text: "\(name) --", tooltip: "\(name): unavailable", class: "offline"};

  def cpu_out:
    .cpu as $c |
    if $c == null then offline("CPU")
    else
      {
        text: "CPU \(pct($c.usage_pct)) \(temp($c.temp_c))",
        tooltip: "CPU: \(pct($c.usage_pct)) | Temp: \(temp($c.temp_c))",
        class: (if ($c.temp_c // 0) >= 85 or ($c.usage_pct // 0) >= 90 then "critical"
                elif ($c.temp_c // 0) >= 75 or ($c.usage_pct // 0) >= 75 then "warning"
                else "normal" end)
      }
    end;

  def mem_out:
    .memory as $m |
    if $m == null then offline("MEM")
    else
      {
        text: "MEM \(pct($m.usage_pct))",
        tooltip: "RAM: \(gib($m.used_kb; 1048576)) / \(gib($m.total_kb; 1048576)) (\(pct($m.usage_pct)))",
        class: sev($m.usage_pct; 75; 90)
      }
    end;

  def disk_out:
    (.disk[$disk] // null) as $d |
    if $d == null then offline("DISK")
    else
      {
        text: "DISK \(pct($d.fill_pct))",
        tooltip: "Disk \($disk): \(gib($d.used_kb; 1048576)) / \(gib($d.total_kb; 1048576)) (\(pct($d.fill_pct)))",
        class: sev($d.fill_pct; 80; 90)
      }
    end;

  def igpu_out:
    (.gpu[$igpu] // null) as $g |
    if $g == null then offline("iGPU")
    else
      ($g.usage_pct // $g.freq_pct) as $u |
      {
        text: "iGPU \(pct($u))",
        tooltip: "iGPU (\($igpu)): \(pct($u))" + (if $g.freq_mhz != null then " (\($g.freq_mhz)/\($g.max_freq_mhz // "?") MHz)" else "" end),
        class: sev($u; 75; 90)
      }
    end;

  def dgpu_out:
    (.gpu[$dgpu] // null) as $g |
    if $g == null then offline("dGPU")
    else
      ([$g.usage_pct // 0, $g.vram_used_pct // 0] | max) as $peak |
      {
        text: "dGPU \(pct($g.usage_pct)) VRAM \(pct($g.vram_used_pct))",
        tooltip: "dGPU (\($dgpu)): \(pct($g.usage_pct)) | VRAM: \(gib($g.vram_used_mb; 1024)) / \(gib($g.vram_total_mb; 1024)) (\(pct($g.vram_used_pct)))",
        class: sev($peak; 75; 90)
      }
    end;

  if $mod == "cpu" then cpu_out
  elif $mod == "memory" then mem_out
  elif $mod == "disk" then disk_out
  elif $mod == "igpu" then igpu_out
  elif $mod == "dgpu" then dgpu_out
  else
    [cpu_out, mem_out, disk_out, igpu_out, dgpu_out] as $parts |
    {
      text: ($parts | map(.text) | join("  |  ")),
      tooltip: ($parts | map(.tooltip) | join("\n")),
      class: "normal"
    }
  end
' "$STATUS_FILE"
