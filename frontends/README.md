# Frontend Examples

Reference configs and scripts reading `$XDG_RUNTIME_DIR/adsymon/status.json` (or `adsymon --stdout`). Shell-based adapters share [`lib/adsymon.jq`](lib/adsymon.jq) via `jq -L` (override path with `ADSYMON_JQ_LIB` if copied outside the repo).

| Directory | Target | Integration |
| :--- | :--- | :--- |
| [`noctalia/`](noctalia/README.md) | Noctalia v5+ | Luau plugin (`noctalia.readFile`) |
| [`dms/`](dms/README.md) | DankMaterialShell (DMS) | QML `PluginComponent` + `FileView` |
| [`quickshell/`](quickshell/README.md) | Quickshell / Caelestia | Standalone `PanelWindow` (`qs -p frontends/quickshell`) |
| [`waybar/`](waybar/README.md) | Waybar | `custom/*` JSON modules |
| [`gaybar/`](gaybar/README.md) | `pastthepixels/gaypanel` (ex-gaybar) | GTK4 Blueprint (`panel.blp`) + legacy JSONC |
| [`swaybar/`](swaybar/README.md) | Swaybar / `i3bar` | `i3bar` v1 JSON protocol (`--poll` or `--stream`) |
| [`ironbar/`](ironbar/README.md) | Ironbar | `script` modules (`poll` / `watch`) |
| [`yambar/`](yambar/README.md) | Yambar | Tag blocks on stdout |
| [`ashell/`](ashell/README.md) | Ashell | `[[CustomModule]]` `listen_cmd` |
| [`ags/`](ags/README.md) | AGS v2 / Astal / HyprPanel | `GLib.file_get_contents` + `Widget.Window` |
| [`eww/`](eww/README.md) | Eww | `(deflisten adsymon ...)` Wayland bar |
| [`tmux/`](tmux/README.md) | Tmux | `status-right` `#[fg=...]` |
| [`popup/`](popup/README.md) | Mako / SwayNC + Fuzzel / Rofi / Wofi | `notify-send` toast and dmenu picker |

## VM Testing

VMs usually lack `hwmon` CPU temperature sensors, physical fans, and discrete GPUs. Run `adsymon` with CPU, RAM, and `/` fill:

```bash
cargo build --release
./target/release/adsymon -i 2000 --cpu --usage --memory --usage --disk / --fill &
```

To test multi-GPU (`iGPU` + `dGPU`), NVMe, fan RPMs, and warning/critical color thresholds inside a VM, stop `adsymon` and write synthetic payloads with `mock-status.sh`:

```bash
./frontends/mock-status.sh normal
./frontends/mock-status.sh warning
./frontends/mock-status.sh critical
./frontends/mock-status.sh normal --loop
```
