# Waybar Frontend (`adsymon`)

Muestra las métricas de `status.json` en Waybar usando `jq` y módulos `custom/*`.

## Requisitos

- `adsymon` corriendo (por ejemplo con `-i 3000 --cpu --usage --temp --memory --usage --gpu pci-0000:00:02.0 --usage --gpu pci-0000:01:00.0 --usage --mem --disk nvme0n1 --fill`)
- `jq` instalado

## Prueba rápida

Desde la raíz del repo:

```bash
waybar -c frontends/waybar/config.jsonc -s frontends/waybar/style.css
```

Para probar la salida JSON del script directamente:

```bash
./frontends/waybar/adsymon-waybar.sh cpu
./frontends/waybar/adsymon-waybar.sh memory
./frontends/waybar/adsymon-waybar.sh disk
./frontends/waybar/adsymon-waybar.sh igpu
./frontends/waybar/adsymon-waybar.sh dgpu
./frontends/waybar/adsymon-waybar.sh all
```

## Variables opcionales

- `ADSYMON_STATUS_FILE`: ruta a `status.json` (default: `${XDG_RUNTIME_DIR:-/dev/shm}/adsymon/status.json`)
- `ADSYMON_DISK`: ID de disco en `status.json` (default: `nvme0n1`)
- `ADSYMON_IGPU`: ID de GPU integrada en `status.json` (default: `pci-0000:00:02.0`)
- `ADSYMON_DGPU`: ID de GPU discreta en `status.json` (default: `pci-0000:01:00.0`)
