pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// F11 glass pipe for one bubble (MochiOs.arg = bubble name): a glass tube from the app to
// "[their server]" with the latest requests flowing through it, and the log underneath.
ColumnLayout {
    id: root
    property real u: 1
    spacing: 12
    readonly property string name: typeof MochiOs.arg === "string" ? MochiOs.arg : ""
    readonly property var conf: MochiBubbles.conf(name)
    property var flows: []
    readonly property var reqs: flows.filter(f => f.t === "req")
    readonly property var blocked: flows.filter(f => f.t === "blocked")
    readonly property int nosy: reqs.filter(r => (r.nosy ?? []).length > 0).length
    FileView {
        path: root.name ? `${Quickshell.env("HOME")}/.local/share/mochi/bubbles/${root.name}/glass/flows.jsonl` : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const out = [];
            for (const l of text().split("\n")) { try { if (l.trim()) out.push(JSON.parse(l)); } catch (e) {} }
            root.flows = out.slice(-200);
        }
    }
    function hhmmss(t) { return Qt.locale("en_GB").toString(new Date(t * 1000), "h:mm:ss"); }
    function line(r) {
        return `${hhmmss(r.time)} · ${r.method} ${r.host}${r.path.split("?")[0]}${r.summary ? " · " + r.summary : ""}`;
    }

    Text { text: `${conf?.title ?? name} · glass pipe`; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 26; font.weight: Font.DemiBold }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: `pipe: glass · ${root.reqs.length} request${root.reqs.length === 1 ? "" : "s"} · ${root.nosy} look${root.nosy === 1 ? "s" : ""} nosy`
            + (root.blocked.length ? ` · this app blocks inspection for ${[...new Set(root.blocked.map(b => b.host))].slice(0, 3).join(", ")}` : "")
        color: root.blocked.length ? Mochi.alert : Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15
    }

    // the tube
    Item {
        id: tube
        Layout.fillWidth: true
        implicitHeight: 190
        property real t: 0
        NumberAnimation on t { from: 0; to: 1; duration: 4000; loops: Animation.Infinite; running: root.reqs.length > 0 }
        Rectangle { // app
            id: appBox
            x: 0; anchors.verticalCenter: parent.verticalCenter
            width: 170; height: 110; radius: 20
            color: Mochi.paper; border.width: 3; border.color: Mochi.ink
            Text { anchors.centerIn: parent; width: parent.width - 20; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: `${root.conf?.title ?? root.name}\nrunning…`; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15 }
        }
        Rectangle { // server
            id: server
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 170; height: 110; radius: 20
            color: Mochi.dough; border.width: 3; border.color: Mochi.ink
            Text { anchors.centerIn: parent; width: parent.width - 20; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: root.reqs.length ? `[${root.reqs[root.reqs.length - 1].host}]` : "[their server]"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 }
        }
        Rectangle { // glass
            id: glass
            x: appBox.width + 8; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - appBox.width - server.width - 16; height: 74; radius: 37
            color: Qt.rgba(0.81, 0.89, 0.96, 0.45); border.width: 3; border.color: Mochi.ink
            Rectangle { x: 20; y: 12; width: parent.width - 40; height: 6; radius: 3; color: "white"; opacity: 0.7 }
            Repeater {
                model: root.reqs.slice(-3)
                delegate: Rectangle {
                    id: pkt
                    required property var modelData
                    required property int index
                    readonly property real pos: (tube.t + index / 3) % 1
                    x: pos * (glass.width - width); anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(260, pt.implicitWidth + 20); height: 34; radius: 12
                    color: (modelData.nosy ?? []).length ? "#ffb3a7" : Mochi.paper
                    border.width: 2; border.color: Mochi.ink
                    Text { id: pt; anchors.centerIn: parent; width: parent.width - 12; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
                        text: `${pkt.modelData.method} ${pkt.modelData.path.split("?")[0]}${(pkt.modelData.fields ?? []).length ? " {" + pkt.modelData.fields.slice(0, 2).join(", ") + "…}" : ""}`
                        color: Mochi.ink; font.family: Mochi.monoFont; font.pixelSize: 11 }
                }
            }
        }
    }

    Text { text: "what it sent"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold }
    ListView {
        Layout.fillWidth: true; Layout.fillHeight: true
        clip: true; spacing: 5
        model: root.flows.slice().reverse()
        delegate: Text {
            required property var modelData
            width: ListView.view.width; wrapMode: Text.WordWrap
            text: modelData.t === "blocked" ? `${root.hhmmss(modelData.time)} · ${modelData.host} · this app blocks inspection (pinning); not defeated`
                : root.line(modelData) + ((modelData.nosy ?? []).length ? `  · looks like tracking: ${modelData.nosy.join(", ")}` : "")
            color: modelData.t === "blocked" || (modelData.nosy ?? []).length ? Mochi.alert : Mochi.ink
            font.family: Mochi.font; font.pixelSize: 14
        }
    }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "only this app is inspected. captures stay in its bubble folder and are deleted when it pops. apps that ignore proxy settings or pin certificates can't be read, and mochi doesn't try to force them."
        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
    }
}
