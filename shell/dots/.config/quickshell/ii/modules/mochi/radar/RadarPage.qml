pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// F10 Wi-Fi radar. `mochi-radar scan` runs only while this page is open. Networks not marked
// as yours are never scanned: only your laptop is shown. MochiOs.arg = an IP to select (door).
RowLayout {
    id: root
    property real u: 1
    spacing: 20
    property var scan: null
    property var sel: null
    property var ports: ({})            // ip -> {ports, error} | "scanning"
    readonly property var devices: scan?.devices ?? []
    readonly property bool mine: scan?.mine === true
    readonly property string bin: `${Quickshell.env("HOME")}/.local/bin/mochi-radar`

    Process {
        running: MochiConfig.radar
        command: [root.bin, "scan"]
        stdout: SplitParser {
            onRead: line => {
                try { root.scan = JSON.parse(line); } catch (e) { return; }
                if (root.sel) root.sel = root.devices.find(d => d.id === root.sel.id) ?? root.sel;
                else if (typeof MochiOs.arg === "string") root.sel = root.devices.find(d => d.ip === MochiOs.arg) ?? null;
            }
        }
    }
    Process { id: once }
    function run(args) { once.command = [bin, ...args]; once.running = true; }
    Process {
        id: portScan
        property string ip: ""
        stdout: StdioCollector { onStreamFinished: { try { const r = JSON.parse(text); const p = Object.assign({}, root.ports); p[r.ip] = r; root.ports = p; } catch (e) {} } }
    }
    function scanPorts(ip) {
        const p = Object.assign({}, ports); p[ip] = "scanning"; ports = p;
        portScan.ip = ip; portScan.command = [bin, "ports", ip]; portScan.running = true;
    }
    function dist(d) { // 0..1 from the middle
        if (d.kind === "bluetooth") return d.rssi ? Math.min(0.95, Math.max(0.25, (-d.rssi - 35) / 60)) : 0.85;
        if (d.router) return 0.35;
        return d.rtt ? Math.min(0.92, 0.3 + Math.log10(1 + d.rtt) * 0.3) : 0.8;
    }
    function angle(d) { // stable per device
        let h = 0;
        for (const ch of d.id) h = (h * 31 + ch.charCodeAt(0)) >>> 0;
        return (h % 360) * Math.PI / 180;
    }
    function label(d) { return d.name || d.mdns || (d.router ? "router" : "?"); }
    function when(t) { return Qt.locale("en_GB").toString(new Date(t * 1000), "d MMM, h:mm ap").toLowerCase(); }

    // ---- the radar
    Item {
        id: radar
        Layout.preferredWidth: Math.min(root.height, root.width * 0.58)
        Layout.fillHeight: true
        readonly property real r: Math.min(width, height) / 2 - 10
        readonly property real cx: width / 2
        readonly property real cy: height / 2
        Repeater {
            model: [1, 0.72, 0.44]
            delegate: Rectangle {
                required property real modelData
                x: radar.cx - radar.r * modelData; y: radar.cy - radar.r * modelData
                width: radar.r * 2 * modelData; height: width; radius: width / 2
                color: modelData === 1 ? Mochi.dough : "transparent"
                border.width: 2.5; border.color: Mochi.line
            }
        }
        Shape { // sweep
            id: sweep
            anchors.fill: parent
            visible: root.mine
            preferredRendererType: Shape.CurveRenderer
            RotationAnimation on rotation { from: 0; to: 360; duration: 4000; loops: Animation.Infinite; running: root.mine }
            ShapePath {
                strokeWidth: 0; strokeColor: "transparent"
                fillGradient: ConicalGradient {
                    centerX: radar.cx; centerY: radar.cy; angle: 0
                    GradientStop { position: 0; color: Qt.rgba(0.81, 0.91, 0.83, 0.9) }
                    GradientStop { position: 0.12; color: Qt.rgba(0.81, 0.91, 0.83, 0) }
                    GradientStop { position: 1; color: Qt.rgba(0.81, 0.91, 0.83, 0) }
                }
                startX: radar.cx; startY: radar.cy
                PathAngleArc { centerX: radar.cx; centerY: radar.cy; radiusX: radar.r; radiusY: radar.r; startAngle: -45; sweepAngle: 45 }
            }
        }
        // you
        Rectangle {
            x: radar.cx - 34; y: radar.cy - 28; width: 68; height: 56; radius: 14
            color: Mochi.paper; border.width: 3; border.color: Mochi.ink
            Text { anchors.centerIn: parent; text: "you"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold }
        }
        // devices
        Repeater {
            model: root.devices
            delegate: Item {
                id: dev
                required property var modelData
                readonly property real a: root.angle(modelData)
                readonly property real d: root.dist(modelData) * radar.r
                readonly property bool stranger: !modelData.name
                x: radar.cx + Math.cos(a) * d - 22; y: radar.cy + Math.sin(a) * d - 20
                width: 44; height: 40
                MochiSvg {
                    anchors.fill: parent
                    svg: `<svg xmlns="http://www.w3.org/2000/svg" width="44" height="40" viewBox="0 0 44 40"><path d="M4 35 C 2 16 12 5 22 5 C 32 5 42 16 40 35 C 30 38 14 38 4 35 Z" fill="${dev.stranger ? "#ffb3a7" : (dev.modelData.color || "#cfe8d4")}" stroke="#4a3530" stroke-width="3.5"/><circle cx="16" cy="22" r="2.6" fill="#4a3530"/><circle cx="28" cy="22" r="2.6" fill="#4a3530"/>${dev.modelData.kind === "bluetooth" ? '<path d="M38 4 l4 4 -4 4 M38 4 v8" stroke="#4a3530" stroke-width="2" fill="none"/>' : ""}</svg>`
                }
                Text {
                    visible: dev.stranger
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: -4 }
                    text: "?"; color: Mochi.alert; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.Bold
                }
                Text {
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 1 }
                    text: root.label(dev.modelData); color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12
                }
                Rectangle { visible: root.sel?.id === dev.modelData.id; anchors.fill: parent; anchors.margins: -6; radius: 14; color: "transparent"; border.width: 2.5; border.color: Mochi.ink }
                MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.sel = dev.modelData }
            }
        }
    }

    // ---- side: question, list, card
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            Text { text: "wi-fi radar"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 26; font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }
            Text { // MOCHI-WIN #2: forget unnamed devices seen before (named ones stay)
                text: "forget unnamed history"; color: rfm.containsMouse ? Mochi.ink : Mochi.inkSoft
                font.family: Mochi.font; font.pixelSize: 13; font.underline: rfm.containsMouse
                MouseArea { id: rfm; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MochiRecents.clear(["radar"]) }
            }
        }
        Text {
            Layout.fillWidth: true; wrapMode: Text.WordWrap
            text: !root.scan ? "looking…" : root.scan.network ? `${root.scan.network.label} · ${root.scan.network.cidr}` : (root.scan.note ?? "")
            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
        }
        // first time on a network
        Rectangle {
            visible: !!root.scan?.network && root.scan.mine === null
            Layout.fillWidth: true
            implicitHeight: askCol.implicitHeight + 24; radius: 18
            color: Mochi.butter; border.width: 2.5; border.color: Mochi.ink
            ColumnLayout {
                id: askCol
                x: 14; y: 12; width: parent.width - 28
                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: `is "${root.scan?.network?.label ?? ""}" your network?`; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17; font.weight: Font.DemiBold }
                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "the radar only scans networks you own or are allowed to test (your home, not a college or café network)."; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
                Row { spacing: 8
                    OsButton { text: "yes, it's mine"; fill: Mochi.mint; onClicked: root.run(["mark", root.scan.network.id, "yes"]) }
                    OsButton { text: "no"; onClicked: root.run(["mark", root.scan.network.id, "no"]) } }
            }
        }
        Text {
            visible: root.scan?.mine === false
            Layout.fillWidth: true; wrapMode: Text.WordWrap
            text: root.scan?.note ?? ""
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14
        }
        Text {
            visible: root.mine
            text: `${root.devices.length} devices · ${root.devices.filter(d => !d.name).length} strangers${root.scan?.bluetooth ? "" : " · bluetooth off"}`
            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
        }
        // device card
        Rectangle {
            visible: root.sel !== null
            Layout.fillWidth: true
            implicitHeight: card.implicitHeight + 24; radius: 20
            color: Mochi.paper; border.width: 3; border.color: root.sel && !root.sel.name ? Mochi.alert : Mochi.ink
            ColumnLayout {
                id: card
                x: 14; y: 12; width: parent.width - 28
                spacing: 4
                Text { text: root.sel ? (root.sel.name || (root.sel.router ? "router" : "unknown device")) : ""; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.DemiBold }
                Text {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    text: !root.sel ? "" : [
                        `maker: ${root.sel.maker}`,
                        root.sel.mdns ? `calls itself: ${root.sel.mdns}` : "",
                        `first seen: ${root.when(root.sel.first)}`,
                        root.sel.kind === "bluetooth" ? `signal: ${root.sel.rssi ? root.sel.rssi + " dBm" : "known, not in range"}` : `signal: ${root.sel.rtt ? (root.sel.rtt < 10 ? "strong" : root.sel.rtt < 60 ? "ok" : "weak") + " (" + root.sel.rtt + " ms)" : "seen, not answering"}`,
                        root.sel.ip ? `address: ${root.sel.ip}${root.sel.mac ? " · " + root.sel.mac : ""}` : root.sel.mac
                    ].filter(x => x).join("\n")
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
                }
                Text {
                    visible: (root.sel?.ip ?? "") !== ""
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    readonly property var p: root.ports[root.sel?.ip ?? ""]
                    text: p === undefined ? "open: not checked" : p === "scanning" ? "open: checking common ports…"
                        : p.error ? `open: ${p.error}` : p.ports.length ? "open: " + p.ports.map(x => `${x.service || "?"} (${x.port})`).join(", ") : "open: nothing common"
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
                }
                RowLayout {
                    spacing: 6
                    TextField_ { id: nameIn; placeholder: "name it"; Layout.preferredWidth: 140 }
                    OsButton { text: "name it"; size: 12; onClicked: if (nameIn.text.trim()) { root.run(["name", root.sel.id, nameIn.text.trim()]); nameIn.text = ""; } }
                    OsButton { text: root.sel?.watch ? "watching" : "watch"; size: 12; fill: root.sel?.watch ? Mochi.mint : Mochi.paper; onClicked: root.run(["watch", root.sel.id, root.sel.watch ? "off" : "on"]) }
                    OsButton { visible: (root.sel?.ip ?? "") !== "" && root.mine; text: "what it exposes"; size: 12; onClicked: root.scanPorts(root.sel.ip) }
                }
            }
        }
        Item { Layout.fillHeight: true }
    }

    component TextField_: Rectangle {
        property alias text: input.text
        property string placeholder: ""
        implicitHeight: 30; radius: 15
        color: Mochi.paper; border.width: 2; border.color: Mochi.ink
        TextInput {
            id: input
            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
            verticalAlignment: TextInput.AlignVCenter
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
            clip: true
            Text { visible: !input.text && !input.activeFocus; anchors.verticalCenter: parent.verticalCenter; text: parent.parent.placeholder; color: Mochi.inkSoft; font: input.font }
        }
    }
}
