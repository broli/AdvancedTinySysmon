# Ashell

Streams `{"text":"...","alt":"normal|warning|critical|offline"}` lines to `[[CustomModule]]` `listen_cmd`. Clicking runs `frontends/popup/adsymon-popup.sh notify`.

## Test

```bash
./frontends/ashell/adsymon-ashell.sh --once
mkdir -p ~/.config/ashell
cp frontends/ashell/config.toml ~/.config/ashell/config.toml
ashell
```
