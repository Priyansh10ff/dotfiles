pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.mochi

// N01 performance: cpu / intel gpu / nvidia gpu / memory rings, battery and storage cards,
// power / fan / network chips. Polls scripts/mochi/perf.sh every 2s, only while this tab is
// loaded and the dashboard is open. Never wakes the NVIDIA GPU (see perf.sh).
ColumnLayout {
    id: root
    property bool live: false
    spacing: 12

    property var cur: ({})
    property var prev: null
    property real cpu: 0
    property real igpuBusy: -1
    property real rxRate: 0
    property real txRate: 0

    function nums(v) { return (v ?? "").split(" ").map(Number); }
    function gb(bytes) { return (bytes / 1e9).toFixed(bytes >= 1e11 ? 0 : 1); }
    function rate(bps) {
        if (bps >= 1e6) return `${(bps / 1e6).toFixed(1)} mb/s`;
        return `${Math.round(bps / 1e3)} kb/s`;
    }

    function ingest(kv) {
        const p = root.prev;
        if (p) {
            const [b1, t1] = nums(p.cpu), [b2, t2] = nums(kv.cpu);
            if (t2 > t1) root.cpu = (b2 - b1) / (t2 - t1);
            const dt = Number(kv.uptimems) - Number(p.uptimems);
            if (kv.igpurc6 !== undefined && p.igpurc6 !== undefined && dt > 0)
                root.igpuBusy = Math.max(0, Math.min(1, 1 - (Number(kv.igpurc6) - Number(p.igpurc6)) / dt));
            const [r1, x1] = nums(p.net), [r2, x2] = nums(kv.net);
            if (dt > 0) { root.rxRate = Math.max(0, (r2 - r1) * 1000 / dt); root.txRate = Math.max(0, (x2 - x1) * 1000 / dt); }
        }
        root.prev = kv;
        root.cur = kv;
    }

    Process {
        id: sampler
        command: [`${FileUtils.trimFileProtocol(Directories.scriptPath)}/mochi/perf.sh`]
        stdout: StdioCollector {
            onStreamFinished: {
                const kv = {};
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=");
                    if (i > 0) kv[line.slice(0, i)] = line.slice(i + 1);
                }
                root.ingest(kv);
            }
        }
    }
    Timer {
        running: root.live
        interval: root.prev ? 2000 : 400; repeat: true; triggeredOnStart: true
        onTriggered: if (!sampler.running) sampler.running = true
    }

    // ---- derived values ----
    readonly property var mem: nums(cur.mem)                // kB used, total
    readonly property var swp: nums(cur.swap)
    readonly property var disk: nums(cur.disk)
    readonly property var igf: nums(cur.igpufreq)            // MHz act, max
    readonly property bool nvAwake: cur.nvstatus === "active"
    readonly property var nv: (cur.nvsmi ?? "").split(",").map(x => Number(x.trim()))
    readonly property var batParts: (cur.bat ?? "").split(" ")
    readonly property int batPct: Number(batParts[0] ?? 0)
    readonly property string batState: (batParts[1] ?? "").toLowerCase().replace(/_/g, " ")
    readonly property real batWatts: Number(batParts[2] ?? 0) / 1e6
    readonly property real batNow: Number(batParts[3] ?? 0)
    readonly property real batFull: Number(batParts[4] ?? 0)
    readonly property string batLimit: batParts[5] ?? "-"
    readonly property string batTime: {
        if (batWatts <= 0.1) return "";
        let hours;
        if (batState === "charging") {
            const target = batFull * (batLimit !== "-" ? Number(batLimit) / 100 : 1);
            hours = Math.max(0, target - batNow) / 1e6 / batWatts;
            return hours > 0 ? `full in ${fmtH(hours)}` : "";
        }
        if (batState === "discharging") return `${fmtH(batNow / 1e6 / batWatts)} left`;
        return "";
    }
    function fmtH(h) {
        const m = Math.round(h * 60);
        return m >= 60 ? `${Math.floor(m / 60)} h ${m % 60} min` : `${m} min`;
    }

    // ---- rings ----
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        RingCard {
            value: root.cpu
            label: `${Math.round(root.cpu * 100)}%`
            title: "cpu"
            detail: [root.cur.cputemp ? `${Math.round(Number(root.cur.cputemp) / 1000)}°c` : "", root.cur.cpufreq ? `${(Number(root.cur.cpufreq) / 1000).toFixed(1)} ghz` : ""].filter(x => x).join(" · ")
        }
        RingCard {
            fill: "#9cc7f0"
            value: root.igpuBusy >= 0 ? root.igpuBusy : (root.igf[1] > 0 ? root.igf[0] / root.igf[1] : 0)
            label: root.igpuBusy >= 0 ? `${Math.round(root.igpuBusy * 100)}%` : `${root.igf[0] || 0}`
            title: "intel gpu"
            detail: root.igf[0] ? `${(root.igf[0] / 1000).toFixed(1)} ghz · drives the screen` : "drives the screen"
        }
        RingCard {
            card: root.nvAwake ? Mochi.paper : Mochi.dough
            dashed: !root.nvAwake
            fill: Mochi.mint
            value: root.nvAwake && !isNaN(root.nv[0]) ? root.nv[0] / 100 : 0
            label: root.nvAwake ? (isNaN(root.nv[0]) ? "awake" : `${root.nv[0]}%`) : "asleep"
            labelColor: root.nvAwake ? Mochi.ink : Mochi.inkSoft
            labelSize: root.nvAwake && !isNaN(root.nv[0]) ? 20 : 15
            title: "nvidia gpu"
            detail: root.nvAwake ? (isNaN(root.nv[1]) ? "awake" : `${root.nv[1].toFixed(1)} w · awake`) : "0 w · saving battery"
        }
        RingCard {
            fill: Mochi.butter
            value: root.mem[1] > 0 ? root.mem[0] / root.mem[1] : 0
            label: root.mem[1] > 0 ? `${Math.round(root.mem[0] / root.mem[1] * 100)}%` : "–"
            title: "memory"
            detail: root.mem[1] > 0 ? `${(root.mem[0] / 1048576).toFixed(1)} / ${(root.mem[1] / 1048576).toFixed(1)} gb` : ""
        }
    }

    // ---- battery + storage ----
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        BarCard {
            card: Mochi.mint
            title: "battery"
            value: `${root.batPct}%${root.batState ? " · " + root.batState : ""}`
            level: root.batPct / 100
            barColor: Mochi.ink
            detail: [root.batTime, root.batLimit !== "-" ? `limit ${root.batLimit}%` : "", root.batWatts > 0.1 ? `${root.batWatts.toFixed(1)} w` : ""].filter(x => x).join(" · ")
            detailColor: Mochi.ink
        }
        BarCard {
            card: Mochi.dough
            title: "storage"
            value: root.disk[1] > 0 ? `${root.gb(root.disk[0])} / ${root.gb(root.disk[1])} gb` : ""
            level: root.disk[1] > 0 ? root.disk[0] / root.disk[1] : 0
            barColor: Mochi.alert
            detail: root.swp[1] > 0 ? `swap ${(root.swp[0] / 1048576).toFixed(1)} / ${(root.swp[1] / 1048576).toFixed(1)} gb${root.cur.swapkind ? " · " + root.cur.swapkind : ""}` : "no swap"
        }
    }

    // ---- chips ----
    Flow {
        Layout.fillWidth: true
        spacing: 10
        Chip { text: `power: ${root.cur.profile || "–"}` }
        Chip {
            visible: (root.cur.fan ?? "") !== "" || (root.cur.asus ?? "") !== ""
            text: `fan: ${[root.cur.fan ? root.cur.fan + " rpm" : "", root.cur.asus ? "asus " + root.cur.asus : ""].filter(x => x).join(" · ")}`
        }
        Chip { text: `network ↓ ${root.rate(root.rxRate)} ↑ ${root.rate(root.txRate)}` }
    }
    Item { Layout.fillHeight: true }

    component RingCard: Rectangle {
        id: rc
        property alias value: ring.value
        property alias label: ring.label
        property alias labelColor: ring.labelColor
        property alias labelSize: ring.labelSize
        property alias dashed: ring.dashed
        property alias fill: ring.fill
        property color card: Mochi.paper
        property string title: ""
        property string detail: ""
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: rcCol.implicitHeight + 24
        radius: 22
        color: card
        border.width: Mochi.border; border.color: Mochi.ink
        ColumnLayout {
            id: rcCol
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 8 }
            spacing: 6
            MochiRing { id: ring; Layout.alignment: Qt.AlignHCenter; fill: Mochi.accent }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: rc.title
                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: rc.detail
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
            }
        }
    }

    component BarCard: Rectangle {
        id: bc
        property color card: Mochi.dough
        property string title: ""
        property string value: ""
        property real level: 0
        property color barColor: Mochi.ink
        property string detail: ""
        property color detailColor: Mochi.inkSoft
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: bcCol.implicitHeight + 24
        radius: 20
        color: card
        ColumnLayout {
            id: bcCol
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 14 }
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Text { Layout.fillWidth: true; text: bc.title; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold }
                Text { text: bc.value; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 16; radius: 8
                color: Mochi.paper
                border.width: Mochi.border; border.color: Mochi.ink
                Rectangle {
                    x: Mochi.border; y: Mochi.border
                    height: parent.height - Mochi.border * 2
                    width: (parent.width - Mochi.border * 2) * Math.max(0, Math.min(1, bc.level))
                    radius: 5
                    color: bc.barColor
                }
            }
            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: bc.detail
                color: bc.detailColor; font.family: Mochi.font; font.pixelSize: 12
            }
        }
    }

    component Chip: Rectangle {
        property alias text: chipText.text
        implicitWidth: chipText.implicitWidth + 24
        implicitHeight: 32
        radius: 14
        color: "transparent"
        border.width: 2; border.color: Mochi.ink
        Text {
            id: chipText
            anchors.centerIn: parent
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
        }
    }
}
