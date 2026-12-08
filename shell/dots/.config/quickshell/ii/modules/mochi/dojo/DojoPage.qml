pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.mochi

// F19 match screen: red mochi (pretend attacks) vs blue mochi (your real defences); they bump
// for each round. The scorecard lists ✓ caught by / ✕ missed, a score and one fix per miss.
ColumnLayout {
    id: root
    property real u: 1
    spacing: 12
    readonly property var names: ["", "read saved passwords", "read your ssh keys", "start itself at every login", "send a file to an outside server", "read your files from a sandboxed app"]

    RowLayout {
        Layout.fillWidth: true
        Text { Layout.fillWidth: true; text: "dojo"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 26; font.weight: Font.DemiBold }
        OsButton { visible: !MochiDojo.running; text: MochiDojo.score ? "again" : "start a match"; fill: Mochi.mint; onClicked: MochiDojo.start() }
        OsButton { visible: MochiDojo.running; text: "stop"; onClicked: MochiDojo.stop() }
    }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "every attack is a harmless imitation that cleans up after itself. the defences mark their alerts as part of the match."
        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
    }

    // the ring
    Item {
        Layout.fillWidth: true
        implicitHeight: 170
        readonly property bool bump: MochiDojo.running && MochiDojo.current > 0
        Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 14 } height: 6; radius: 3; color: Mochi.line }
        Repeater {
            model: [{ side: -1, fill: "#ffb3a7", label: "red mochi · attacks" }, { side: 1, fill: "#cfe3f5", label: "blue mochi · your defences" }]
            delegate: Item {
                id: fighter
                required property var modelData
                width: 150; height: 150
                x: parent.width / 2 - width / 2 + modelData.side * 140 + off
                y: 0
                property real off: 0
                SequentialAnimation on off {
                    running: MochiDojo.running
                    loops: Animation.Infinite
                    NumberAnimation { to: -fighter.modelData.side * 55; duration: 380; easing.type: Easing.InQuad }
                    NumberAnimation { to: 0; duration: 420; easing.type: Easing.OutBack }
                    PauseAnimation { duration: 700 }
                }
                MochiSvg {
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
                    width: 120; height: 100
                    mirror: fighter.modelData.side > 0
                    svg: `<svg xmlns="http://www.w3.org/2000/svg" width="120" height="100" viewBox="0 0 120 100"><path d="M8 90 C 4 40 30 12 60 12 C 90 12 116 40 112 90 C 84 98 36 98 8 90 Z" fill="${fighter.modelData.fill}" stroke="#4a3530" stroke-width="5"/><path d="M40 52 l 12 6 M80 52 l -12 6" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/><circle cx="46" cy="62" r="4" fill="#4a3530"/><circle cx="74" cy="62" r="4" fill="#4a3530"/><path d="M52 76 q 8 -5 16 0" fill="none" stroke="#4a3530" stroke-width="3.5" stroke-linecap="round"/></svg>`
                }
                Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: fighter.modelData.label; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; y: 4
            visible: MochiDojo.current > 0
            text: `round ${MochiDojo.current}: ${root.names[MochiDojo.current] ?? ""}`
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold
        }
    }

    // scorecard
    Text { text: "scorecard"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17; font.weight: Font.DemiBold }
    ListView {
        Layout.fillWidth: true; Layout.fillHeight: true
        clip: true; spacing: 6
        model: MochiDojo.rounds
        delegate: Rectangle {
            id: r
            required property var modelData
            width: ListView.view.width
            height: rc.implicitHeight + 16; radius: 14
            color: modelData.caught ? Mochi.mint : Mochi.paper
            border.width: 2; border.color: modelData.caught ? Mochi.ink : Mochi.alert
            ColumnLayout {
                id: rc
                x: 12; y: 8; width: parent.width - 24
                spacing: 2
                Text {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    text: `${r.modelData.caught ? "✓" : "✕"} ${r.modelData.move} · ${r.modelData.caught ? "caught by " + r.modelData.by : "missed"}`
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold
                }
                Text { text: r.modelData.technique; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
                Text { visible: !r.modelData.caught; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: `fix: ${r.modelData.fix}`; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
            }
        }
    }
    Text {
        visible: MochiDojo.score !== null
        text: MochiDojo.score ? `${MochiDojo.score.caught}/${MochiDojo.score.total} caught` : ""
        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 22; font.weight: Font.DemiBold
    }
}
