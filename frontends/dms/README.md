# DankMaterialShell (DMS) Plugin

QML widget plugin (`PluginComponent`) reading `$XDG_RUNTIME_DIR/adsymon/status.json` via `Quickshell.Io.FileView`.

## Install

```bash
mkdir -p ~/.config/DankMaterialShell/plugins
ln -sfn "$(pwd)/frontends/dms" ~/.config/DankMaterialShell/plugins/adsymon
```

*(For newer `dms` installs, symlink to `~/.config/dms/plugins/adsymon` instead.)*

Enable **Adsymon** in DMS Settings (`Ctrl + ,` → Plugins → Scan for Plugins). Reload edits with:

```bash
dms ipc call plugins reload adsymon
```
