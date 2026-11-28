# Swaybar / `i3bar`

Outputs `i3bar` protocol v1 JSON blocks (`#facc15` warning, `#f87171` critical).

## Test

```bash
./frontends/swaybar/adsymon-swaybar.sh --once
adsymon --stdout --once --cpu --usage --memory --usage | ./frontends/swaybar/adsymon-swaybar.sh --stream
```

## Sway Config

Include `sway-bar.conf` in `~/.config/sway/config` (commenting out the default `bar` section), or use streaming mode directly:

```text
status_command adsymon -i 2000 --stdout --cpu --usage --memory --usage --disk / --fill | /path/to/adsymon-swaybar.sh --stream
```
