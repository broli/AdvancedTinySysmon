# Ironbar

`config.json` defines polled `script` modules (`cpu`, `memory`, `disk`, `gpu`). `adsymon-ironbar.sh watch` also supports Ironbar's persistent `watch` mode.

## Test

```bash
./frontends/ironbar/adsymon-ironbar.sh all
IRONBAR_CONFIG="$(pwd)/frontends/ironbar/config.json" \
IRONBAR_CSS="$(pwd)/frontends/ironbar/style.css" \
ironbar
```
