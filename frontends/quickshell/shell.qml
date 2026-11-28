import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: bar

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: 30
    color: "#e6141418"
    WlrLayershell.layer: WlrLayer.Top

    function levelFor(val, warn, crit) {
        if (val === undefined || val === null) return "normal";
        if (val >= crit) return "critical";
        if (val >= warn) return "warning";
        return "normal";
    }

    readonly property string statusPath: {
        const overridePath = Quickshell.env("ADSYMON_STATUS_FILE") ?? "";
        if (overridePath !== "")
            return overridePath;
        const xdg = Quickshell.env("XDG_RUNTIME_DIR") ?? "";
        return (xdg !== "" ? xdg : "/dev/shm") + "/adsymon/status.json";
    }

    FileView {
        id: statusFile
        path: bar.statusPath
        watchChanges: true
        onFileChanged: statusFile.reload()
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: statusFile.reload()
    }

    readonly property var pills: {
        const raw = statusFile.text();
        if (!raw || raw.trim() === "")
            return [{ label: "adsymon offline", level: "offline" }];

        let m = null;
        try {
            m = JSON.parse(raw);
        } catch (e) {
            return [{ label: "adsymon parse error", level: "critical" }];
        }

        const out = [];
        if (m.cpu?.usage_pct !== undefined) {
            let txt = "CPU " + Math.round(m.cpu.usage_pct) + "%";
            if (m.cpu.temp_c !== undefined)
                txt += " " + Math.round(m.cpu.temp_c) + "°C";
            const t = m.cpu.temp_c ?? 0;
            const lvl = (t >= 85 || m.cpu.usage_pct >= 90) ? "critical"
                      : (t >= 75 || m.cpu.usage_pct >= 75) ? "warning" : "normal";
            out.push({ label: txt, level: lvl });
        }

        if (m.memory?.usage_pct !== undefined) {
            out.push({
                label: "MEM " + Math.round(m.memory.usage_pct) + "%",
                level: bar.levelFor(m.memory.usage_pct, 75, 90)
            });
        }

        if (m.disk) {
            const dKeys = Object.keys(m.disk);
            if (dKeys.length > 0) {
                const d = m.disk[dKeys[0]];
                const pct = d.fill_pct ?? d.usage_pct;
                if (pct !== undefined)
                    out.push({ label: "DSK " + Math.round(pct) + "%", level: bar.levelFor(pct, 80, 90) });
            }
        }

        if (m.gpu) {
            const gKeys = Object.keys(m.gpu);
            for (let i = 0; i < gKeys.length; i++) {
                const g = m.gpu[gKeys[i]];
                const name = gKeys.length === 1 ? "GPU" : (g.vram_total_mb !== undefined ? "dGPU" : "iGPU");
                const u = g.usage_pct ?? g.freq_pct;
                if (u !== undefined) {
                    let txt = name + " " + Math.round(u) + "%";
                    if (g.vram_used_pct !== undefined)
                        txt += " VRAM " + Math.round(g.vram_used_pct) + "%";
                    const peak = Math.max(u, g.vram_used_pct ?? 0);
                    const gt = g.temp_c ?? 0;
                    const lvl = (gt >= 85 || peak >= 90) ? "critical"
                              : (gt >= 75 || peak >= 75) ? "warning" : "normal";
                    out.push({ label: txt, level: lvl });
                }
            }
        }

        if (m.fans) {
            const fKeys = Object.keys(m.fans);
            if (fKeys.length > 0 && m.fans[fKeys[0]]?.rpm !== undefined)
                out.push({ label: "FAN " + Math.round(m.fans[fKeys[0]].rpm) + "rpm", level: "normal" });
        }

        return out.length > 0 ? out : [{ label: "adsymon", level: "normal" }];
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter

        Text {
            text: "adsymon // quickshell"
            color: "#a1a1aa"
            font.family: "monospace"
            font.pixelSize: 12
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Repeater {
            model: bar.pills

            Rectangle {
                required property var modelData
                height: 22
                width: pillLabel.implicitWidth + 18
                radius: 4
                color: "#14ffffff"

                Text {
                    id: pillLabel
                    anchors.centerIn: parent
                    text: parent.modelData.label
                    font.family: "monospace"
                    font.pixelSize: 12
                    color: {
                        if (parent.modelData.level === "critical") return "#f87171";
                        if (parent.modelData.level === "warning") return "#facc15";
                        if (parent.modelData.level === "offline") return "#71717a";
                        return "#e6e6eb";
                    }
                }
            }
        }
    }
}
