import { App, Astal, Gtk, Gdk, Widget } from "astal/gtk3"
import { Variable, GLib } from "astal"

interface AdsymonState {
    text: string
    tooltip: string
    severity: "normal" | "warning" | "critical" | "offline"
}

function resolveStatusPath(): string {
    const override = GLib.getenv("ADSYMON_STATUS_FILE")
    if (override) return override
    const xdg = GLib.getenv("XDG_RUNTIME_DIR")
    return `${xdg || "/dev/shm"}/adsymon/status.json`
}

function resolveCssPath(): string {
    const [filename] = GLib.filename_from_uri(import.meta.url)
    return `${GLib.path_get_dirname(filename)}/style.css`
}

function readAdsymon(): AdsymonState {
    const path = resolveStatusPath()
    try {
        const [ok, bytes] = GLib.file_get_contents(path)
        if (!ok || !bytes) {
            return { text: "adsymon --", tooltip: `Offline (${path})`, severity: "offline" }
        }
        const m = JSON.parse(new TextDecoder("utf-8").decode(bytes))

        const parts: string[] = []
        const tips: string[] = []
        let peak = 0
        let diskPct = 0
        let maxTemp = m.cpu?.temp_c ?? 0

        if (m.cpu?.usage_pct !== undefined) {
            const tempStr = m.cpu.temp_c !== undefined ? ` ${Math.round(m.cpu.temp_c)}°C` : ""
            parts.push(`CPU ${Math.round(m.cpu.usage_pct)}%${tempStr}`)
            tips.push(`CPU: ${Math.round(m.cpu.usage_pct)}%${tempStr}`)
            peak = Math.max(peak, m.cpu.usage_pct)
        }

        if (m.memory?.usage_pct !== undefined) {
            parts.push(`MEM ${Math.round(m.memory.usage_pct)}%`)
            tips.push(`RAM: ${Math.round(m.memory.usage_pct)}%`)
            peak = Math.max(peak, m.memory.usage_pct)
        }

        if (m.disk) {
            const keys = Object.keys(m.disk)
            if (keys.length > 0) {
                const d = m.disk[keys[0]]
                const pct = d.fill_pct ?? d.usage_pct
                if (pct !== undefined) {
                    parts.push(`DSK ${Math.round(pct)}%`)
                    tips.push(`Disk (${keys[0]}): ${Math.round(pct)}%`)
                    diskPct = pct
                }
            }
        }

        if (m.gpu) {
            const gKeys = Object.keys(m.gpu)
            for (const key of gKeys) {
                const g = m.gpu[key]
                const lbl = gKeys.length === 1 ? "GPU" : (g.vram_total_mb !== undefined ? "dGPU" : "iGPU")
                const u = g.usage_pct ?? g.freq_pct
                if (u !== undefined) {
                    const vram = g.vram_used_pct !== undefined ? ` VRAM ${Math.round(g.vram_used_pct)}%` : ""
                    parts.push(`${lbl} ${Math.round(u)}%${vram}`)
                    tips.push(`${lbl} (${key}): ${Math.round(u)}%${vram}`)
                    peak = Math.max(peak, u, g.vram_used_pct ?? 0)
                    maxTemp = Math.max(maxTemp, g.temp_c ?? 0)
                }
            }
        }

        if (m.fans) {
            const fKeys = Object.keys(m.fans)
            if (fKeys.length > 0 && m.fans[fKeys[0]]?.rpm !== undefined) {
                const rpm = Math.round(m.fans[fKeys[0]].rpm)
                parts.push(`FAN ${rpm}rpm`)
                tips.push(`Fan (${fKeys[0]}): ${rpm} RPM`)
            }
        }

        const severity =
            maxTemp >= 85 || peak >= 90 || diskPct >= 90
                ? "critical"
                : maxTemp >= 75 || peak >= 75 || diskPct >= 80
                  ? "warning"
                  : "normal"

        return {
            text: parts.length > 0 ? parts.join("  |  ") : "adsymon",
            tooltip: tips.join("\n"),
            severity,
        }
    } catch {
        return { text: "adsymon --", tooltip: `Offline (${path})`, severity: "offline" }
    }
}

const adsymonState = Variable<AdsymonState>(readAdsymon()).poll(2000, readAdsymon)

function Bar(gdkmonitor: Gdk.Monitor) {
    const { TOP, LEFT, RIGHT } = Astal.WindowAnchor

    return Widget.Window({
        gdkmonitor,
        name: "adsymon-ags-bar",
        className: "adsymon-bar",
        exclusivity: Astal.Exclusivity.EXCLUSIVE,
        anchor: TOP | LEFT | RIGHT,
        child: Widget.CenterBox({
            startWidget: Widget.Label({
                label: "adsymon // ags + astal",
                className: "bar-title",
                halign: Gtk.Align.START,
            }),
            endWidget: Widget.Label({
                halign: Gtk.Align.END,
                label: adsymonState(s => s.text),
                tooltipText: adsymonState(s => s.tooltip),
                className: adsymonState(s => `adsymon-pill ${s.severity}`),
            }),
        }),
    })
}

App.start({
    css: resolveCssPath(),
    main() {
        App.get_monitors().map(Bar)
    },
})
