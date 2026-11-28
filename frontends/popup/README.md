# Popup / Notification & Launcher Menu

Reads `status.json` on keybind for bar-less setups:

- `adsymon-popup.sh notify` — sends a desktop notification (`notify-send`).
- `adsymon-popup.sh menu` — opens `fuzzel --dmenu`, `rofi -dmenu`, or `wofi --dmenu` and copies the chosen line with `wl-copy`.
- `adsymon-popup.sh print` — prints plain text to stdout.

## Niri Keybind (`~/.config/niri/config.kdl`)

```kdl
binds {
    Mod+M { spawn "adsymon-popup.sh" "notify"; }
    Mod+Shift+M { spawn "adsymon-popup.sh" "menu"; }
}
```
