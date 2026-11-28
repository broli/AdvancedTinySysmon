# Eww

Wayland `defwindow` bar driven by a single `(deflisten adsymon ...)` stream. Missing sensors (e.g. GPU/fans in a VM) hide their pills automatically.

## Test

```bash
./frontends/eww/adsymon-eww.sh --once
eww -c frontends/eww open adsymon_bar
# stop:
eww -c frontends/eww kill
```
