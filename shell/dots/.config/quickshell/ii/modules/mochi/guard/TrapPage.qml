pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// #27 trap mochi: the baits, the fake door, and the catch log (~/.local/state/mochi/trap.jsonl).
ColumnLayout {
    id: root
    property real u: 1
    spacing: 12
    property var catches: []
    FileView {
        path: `${Quickshell.env("HOME")}/.local/state/mochi/trap.jsonl`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const out = [];
            for (const l of text().split("\n")) { try { if (l.trim()) out.push(JSON.parse(l)); } catch (e) {} }
            root.catches = out.slice(-30).reverse();
        }
    }
    function when(t) { return Qt.locale("en_GB").toString(new Date(t * 1000), "d MMM, h:mm ap").toLowerCase(); }

    Text { text: "trap mochi"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 26; font.weight: Font.DemiBold }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "nothing real ever needs these files or this port, so anything that touches them is suspicious."
        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15
    }
    Flow {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: MochiGuard.status.baits ?? []
            delegate: Rectangle {
                required property string modelData
                height: 30; radius: 15; width: bt.implicitWidth + 24
                color: Mochi.butter; border.width: 2; border.color: Mochi.ink
                Text { id: bt; anchors.centerIn: parent; text: "bait · " + parent.modelData.replace(Quickshell.env("HOME"), "~"); color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
            }
        }
        Rectangle {
            height: 30; radius: 15; width: dt.implicitWidth + 24
            color: Mochi.sky; border.width: 2; border.color: Mochi.ink
            Text { id: dt; anchors.centerIn: parent; text: MochiGuard.status.door ? `fake door · ${MochiGuard.status.door}` : "fake door · closed (no network)"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
        }
    }
    Text {
        visible: !MochiGuard.status.helper
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "the bait files are only watched once the root helper (mochid) is installed. the fake door works already."
        color: Mochi.alert; font.family: Mochi.font; font.pixelSize: 14
    }
    Text { text: root.catches.length ? "caught" : "nothing caught yet"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold }
    ListView {
        Layout.fillWidth: true; Layout.fillHeight: true
        clip: true; spacing: 6
        model: root.catches
        delegate: Text {
            required property var modelData
            width: ListView.view.width; wrapMode: Text.WordWrap
            text: (modelData.dojo ? "[dojo] " : "") + root.when(modelData.time) + " · " + (modelData.kind === "door"
                ? `knock from ${modelData.from} on port ${modelData.port}`
                : `${modelData.prog} opened ${modelData.file} (started by ${modelData.parent})`)
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14
        }
    }
}
