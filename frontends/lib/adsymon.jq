def pct($v):
  if $v == null then "--" else "\($v | round)%" end;

def temp($v):
  if $v == null then "" else " \($v | round)°C" end;

def gib($v; $div):
  if $v == null then "--" else "\(($v / $div * 10 | round) / 10)G" end;

def sev($v; $w; $c):
  if $v == null then "offline"
  elif $v >= $c then "critical"
  elif $v >= $w then "warning"
  else "normal" end;

def sev_rank($s):
  if $s == "critical" then 3
  elif $s == "warning" then 2
  elif $s == "normal" then 1
  else 0 end;

def worst_sev($list):
  if ($list | length) == 0 then "offline"
  else $list | max_by(sev_rank(.)) end;

def cpu_sev($c):
  if $c == null then "offline"
  elif (($c.temp_c // 0) >= 85 or ($c.usage_pct // 0) >= 90) then "critical"
  elif (($c.temp_c // 0) >= 75 or ($c.usage_pct // 0) >= 75) then "warning"
  else "normal" end;

def gpu_sev($g):
  if $g == null then "offline"
  else
    ([($g.usage_pct // $g.freq_pct // 0), ($g.vram_used_pct // 0)] | max) as $load |
    if (($g.temp_c // 0) >= 85 or $load >= 90) then "critical"
    elif (($g.temp_c // 0) >= 75 or $load >= 75) then "warning"
    else "normal" end
  end;

def pick_disk($disks; $want):
  if $disks == null then null
  elif $want != "" then
    if $disks[$want] != null then {key: $want, value: $disks[$want]} else null end
  elif $disks["nvme0n1"] != null then
    {key: "nvme0n1", value: $disks["nvme0n1"]}
  else
    ($disks | to_entries[0])
  end;

def gpu_label($count; $g):
  if $count == 1 then "GPU"
  elif $g.vram_total_mb != null then "dGPU"
  else "iGPU" end;

def gpu_text($count; $g):
  "\(gpu_label($count; $g)) \(pct($g.usage_pct // $g.freq_pct))" +
  (if $g.vram_used_pct != null then " VRAM \(pct($g.vram_used_pct))" else "" end);

def collect_segments($disk_want):
  .cpu as $c |
  .memory as $m |
  pick_disk(.disk; $disk_want) as $d |
  (.gpu // {} | to_entries) as $gpus |
  (.fans // {} | to_entries) as $fans |
  [
    (if $c != null and ($c.usage_pct != null or $c.temp_c != null) then {
      id: "cpu",
      text: "CPU \(pct($c.usage_pct))\(temp($c.temp_c))",
      tip: "CPU: \(pct($c.usage_pct))\(if $c.temp_c != null then " | \($c.temp_c | round)°C" else "" end)",
      sev: cpu_sev($c)
    } else empty end),
    (if $m != null and $m.usage_pct != null then {
      id: "memory",
      text: "MEM \(pct($m.usage_pct))",
      tip: "RAM: \(gib($m.used_kb; 1048576)) / \(gib($m.total_kb; 1048576)) (\(pct($m.usage_pct)))",
      sev: sev($m.usage_pct; 75; 90)
    } else empty end),
    (if $d != null then ($d.value.fill_pct // $d.value.usage_pct) as $dp | {
      id: "disk",
      instance: $d.key,
      text: "DSK \(pct($dp))",
      tip: ("Disk \($d.key): " +
        (if $d.value.used_kb != null then "\(gib($d.value.used_kb; 1048576)) / \(gib($d.value.total_kb; 1048576)) (\(pct($dp)))"
         else pct($dp) end)),
      sev: sev($dp; 80; 90)
    } else empty end),
    ($gpus[] | {
      id: "gpu",
      instance: .key,
      text: gpu_text($gpus | length; .value),
      tip: ("\(gpu_label($gpus | length; .value)) (\(.key)): \(pct(.value.usage_pct // .value.freq_pct))" +
        (if .value.vram_used_mb != null then " | VRAM \(gib(.value.vram_used_mb; 1024))/\(gib(.value.vram_total_mb; 1024))" else "" end) +
        temp(.value.temp_c)),
      sev: gpu_sev(.value)
    }),
    ($fans[] | select(.value.rpm != null) | {
      id: "fan",
      instance: .key,
      text: "FAN \(.value.rpm | round)rpm",
      tip: "Fan (\(.key)): \(.value.rpm | round) RPM",
      sev: "normal"
    })
  ];
