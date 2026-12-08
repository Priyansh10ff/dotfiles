pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.mochi

// F13 permission panel. MochiOs.arg = a bubble name, or { app: "<desktop id>" } to open one.
// Changes apply the next time the app starts in its bubble.
ColumnLayout {
    id: root
    property real u: 1
    spacing: 14
    readonly property var a: MochiOs.arg
    readonly property string appId: (a && typeof a === "object") ? a.app : ""
    readonly property string name: appId ? MochiBubbles.nameFor(appId) : (typeof a === "string" ? a : "")
    readonly property var conf: MochiBubbles.conf(name)
    readonly property var holes: conf?.holes ?? { net: false, folder: "", folderRw: false, camera: false, glass: false }
    readonly property var rt: MochiBubbles.runtime[name] ?? null
    readonly property string downloads: `${Quickshell.env("HOME")}/Downloads`
    Component.onCompleted: MochiBubbles.refresh()

    Text { text: name ? `${conf?.title ?? name} · bubble` : "bubbles"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 26; font.weight: Font.DemiBold }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: !MochiConfig.bubble ? "bubbles are switched off (bubble in config.json)"
            : rt?.status === "running" ? "running sealed off. changes here apply next time it starts."
            : "runs sealed off from the rest of your laptop. poke holes on purpose; some apps need one or two."
        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15
    }

    // ✓ / ✕ chips as on F13 (click the switchable ones)
    GridLayout {
        visible: root.name !== ""
        columns: 2
        columnSpacing: 10; rowSpacing: 10
        Layout.fillWidth: true
        Repeater {
            model: [
                { label: "your files", on: false, fixed: true },
                { label: "network", on: root.holes.net, hole: "net" },
                { label: "camera (mic follows sound)", on: root.holes.camera, hole: "camera" },
                { label: "its own folder", on: true, fixed: true },
                { label: root.holes.folder && root.holes.folder !== root.downloads ? root.holes.folder.replace(Quickshell.env("HOME"), "~") : "downloads", on: root.holes.folder !== "", hole: "folder" },
                { label: "other apps", on: false, fixed: true }
            ]
            delegate: Rectangle {
                id: hole
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 44; radius: 16
                color: modelData.on ? Mochi.mint : Mochi.paper
                border.width: 2.5; border.color: Mochi.ink
                opacity: modelData.fixed ? 0.8 : 1
                Text {
                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    text: `${hole.modelData.on ? "✓" : "✕"}  ${hole.modelData.label}${hole.modelData.hole === "folder" && root.holes.folder ? (root.holes.folderRw ? " (read-write)" : " (read-only)") : ""}`
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: !hole.modelData.fixed
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (hole.modelData.hole === "folder") MochiBubbles.set(root.name, "folder", root.holes.folder ? "" : root.downloads);
                        else MochiBubbles.set(root.name, hole.modelData.hole, !hole.modelData.on);
                    }
                }
            }
        }
    }
    Row {
        visible: root.name !== "" && root.holes.folder !== ""
        spacing: 8
        OsButton { text: root.holes.folderRw ? "make folder read-only" : "let it write there"; size: 12; onClicked: MochiBubbles.set(root.name, "folderRw", !root.holes.folderRw) }
    }

    // glass pipe (#35)
    Rectangle {
        visible: root.name !== "" && MochiConfig.glassPipe
        Layout.fillWidth: true
        implicitHeight: glassRow.implicitHeight + 24; radius: 18
        color: Mochi.dough
        RowLayout {
            id: glassRow
            anchors { fill: parent; margins: 12 }
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: `pipe: ${root.holes.glass ? "glass" : "normal"}`; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    text: "glass: its encrypted traffic becomes readable through a proxy whose certificate is trusted only inside this bubble. it then reaches the internet only through that proxy."
                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                }
            }
            OsButton { text: root.holes.glass ? "make it normal" : "switch to glass"; onClicked: MochiBubbles.set(root.name, "glass", !root.holes.glass) }
            OsButton { visible: root.holes.glass; text: "what it sent"; onClicked: MochiOs.open("glass", root.name) }
        }
    }

    Item { Layout.fillHeight: true }
    Row {
        spacing: 10
        OsButton {
            visible: root.name !== "" && rt?.status !== "running" && (root.appId || (conf?.exec ?? []).length > 0)
            text: "open in a bubble"; fill: Mochi.sky
            onClicked: { MochiBubbles.run(root.appId || (conf.desktop ? conf.desktop.split("/").pop().replace(/\.desktop$/, "") : conf.exec.join(" "))); MochiOs.close(); }
        }
        OsButton {
            visible: conf !== null && rt?.status !== "running"
            text: "pop (delete its home)"
            onClicked: { MochiBubbles.pop(root.name); MochiOs.close(); }
        }
    }

    // all bubbles (when opened without an app)
    Flow {
        visible: root.name === ""
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: MochiBubbles.bubbles
            delegate: OsButton {
                required property var modelData
                text: modelData.title ?? modelData.name
                fill: modelData.runtime?.status === "running" ? Mochi.sky : Mochi.paper
                onClicked: MochiOs.open("bubble", modelData.name)
            }
        }
    }
}
