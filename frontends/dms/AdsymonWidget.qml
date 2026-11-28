import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    property string configuredPath: pluginData?.statusFile ?? ""
    property int pollIntervalMs: pluginData?.pollIntervalMs ?? 2000
    property bool showTemp: pluginData?.showTemp ?? true
    property bool showDisk: pluginData?.showDisk ?? true
    property bool showGpu: pluginData?.showGpu ?? true
    property bool showFans: pluginData?.showFans ?? true

    readonly property string resolvedPath: {
        if (root.configuredPath !== "")
            return root.configuredPath;
        const envOverride = Quickshell.env("ADSYMON_STATUS_FILE") ?? "";
        if (envOverride !== "")
            return envOverride;
        const xdg = Quickshell.env("XDG_RUNTIME_DIR") ?? "";
        return (xdg !== "" ? xdg : "/dev/shm") + "/adsymon/status.json";
    }

    FileView {
        id: statusFile
        path: root.resolvedPath
        watchChanges: true
        onFileChanged: statusFile.reload()
    }

    // status.json is replaced via rename(); poll reload() so inode swaps in tmpfs are picked up.
    Timer {
        interval: root.pollIntervalMs
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: statusFile.reload()
    }

    readonly property var metrics: {
        const raw = statusFile.text();
        if (!raw || raw.trim() === "")
            return null;
        try {
            return JSON.parse(raw);
        } catch (e) {
            return null;
        }
    }

    readonly property string severity: {
        const m = root.metrics;
        if (!m)
            return "offline";
        let maxTemp = m.cpu?.temp_c ?? 0;
        let peak = Math.max(m.cpu?.usage_pct ?? 0, m.memory?.usage_pct ?? 0);
        let diskPct = 0;

        if (m.disk) {
            const dKeys = Object.keys(m.disk);
            if (dKeys.length > 0) {
                const d = m.disk[dKeys[0]];
                diskPct = d.fill_pct ?? d.usage_pct ?? 0;
            }
        }
        if (m.gpu) {
            for (const k in m.gpu) {
                const g = m.gpu[k];
                peak = Math.max(peak, g.usage_pct ?? g.freq_pct ?? 0, g.vram_used_pct ?? 0);
                maxTemp = Math.max(maxTemp, g.temp_c ?? 0);
            }
        }
        if (maxTemp >= 85 || peak >= 90 || diskPct >= 90)
            return "critical";
        if (maxTemp >= 75 || peak >= 75 || diskPct >= 80)
            return "warning";
        return "normal";
    }

    readonly property color statusColor: {
        if (root.severity === "critical") return "#f87171";
        if (root.severity === "warning") return "#facc15";
        if (root.severity === "offline") return "#71717a";
        return Theme.surfaceText;
    }

    readonly property string summaryText: {
        const m = root.metrics;
        if (!m)
            return "adsymon --";

        const parts = [];
        if (m.cpu?.usage_pct !== undefined) {
            let s = "CPU " + Math.round(m.cpu.usage_pct) + "%";
            if (root.showTemp && m.cpu.temp_c !== undefined)
                s += " " + Math.round(m.cpu.temp_c) + "°C";
            parts.push(s);
        }
        if (m.memory?.usage_pct !== undefined)
            parts.push("MEM " + Math.round(m.memory.usage_pct) + "%");

        if (root.showDisk && m.disk) {
            const keys = Object.keys(m.disk);
            if (keys.length > 0) {
                const d = m.disk[keys[0]];
                const pct = d.fill_pct ?? d.usage_pct;
                if (pct !== undefined)
                    parts.push("DSK " + Math.round(pct) + "%");
            }
        }
        if (root.showGpu && m.gpu) {
            const gKeys = Object.keys(m.gpu);
            for (let i = 0; i < gKeys.length; i++) {
                const g = m.gpu[gKeys[i]];
                const lbl = gKeys.length === 1 ? "GPU" : (g.vram_total_mb !== undefined ? "dGPU" : "iGPU");
                const u = g.usage_pct ?? g.freq_pct;
                if (u !== undefined) {
                    let gs = lbl + " " + Math.round(u) + "%";
                    if (g.vram_used_pct !== undefined)
                        gs += " VRAM " + Math.round(g.vram_used_pct) + "%";
                    parts.push(gs);
                }
            }
        }
        if (root.showFans && m.fans) {
            const fKeys = Object.keys(m.fans);
            if (fKeys.length > 0 && m.fans[fKeys[0]]?.rpm !== undefined)
                parts.push("FAN " + Math.round(m.fans[fKeys[0]].rpm) + "rpm");
        }

        return parts.length > 0 ? parts.join("  |  ") : "adsymon";
    }

    readonly property string compactVerticalText: {
        const pct = root.metrics?.cpu?.usage_pct;
        return pct === undefined ? "--" : Math.round(pct) + "%";
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS
            leftPadding: Theme.spacingS
            rightPadding: Theme.spacingS

            StyledText {
                text: "󰍛"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.primary
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                text: root.summaryText
                font.pixelSize: Theme.fontSizeSmall
                color: root.statusColor
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXS

            StyledText {
                text: "󰍛"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.primary
                anchors.horizontalCenter: parent.horizontalCenter
            }

            StyledText {
                text: root.compactVerticalText
                font.pixelSize: Theme.fontSizeXS
                color: root.statusColor
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }
}
