# Gaypanel / Gaybar (`pastthepixels/gaypanel`)

`pastthepixels` originally forked Waybar as *gaybar* before rewriting it in Rust + GTK4 + Blueprint as [`gaypanel`](https://codeberg.org/pastthepixels/gaypanel) (AUR: `gaypanel`).

- `panel.blp` + `style.css`: GTK4 Blueprint pill button for `~/.config/gaypanel/` triggering `adsymon-gaybar.sh --notify`.
- `config.jsonc`: JSON module config for older Waybar-fork `gaybar` builds.

## Test

```bash
./frontends/gaybar/adsymon-gaybar.sh
./frontends/gaybar/adsymon-gaybar.sh --json
./frontends/gaybar/adsymon-gaybar.sh --notify
```

If copying `adsymon-gaybar.sh` into `~/.local/bin/`, set `ADSYMON_JQ_LIB=/path/to/frontends/lib`.
