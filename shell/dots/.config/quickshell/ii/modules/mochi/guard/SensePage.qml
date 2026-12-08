pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.mochi

// #32 sixth sense: learning status, pause, learn again, and what each app has done
// (secret locations, destinations, child programs). Click × to forget one thing.
ColumnLayout {
    id: root
    property real u: 1
    spacing: 12
    Component.onCompleted: MochiGuard.refresh()
    readonly property var st: MochiGuard.status

    Text { text: "sixth sense"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 26; font.weight: Font.DemiBold }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: !MochiGuard.connected ? "the guard service isn't running (systemctl --user start mochi-guard)"
            : !MochiConfig.sixthSense ? "switched off (sixthSense in config.json)"
            : root.st.paused ? "paused: nothing is learned or held"
            : root.st.learning ? `learning: day ${root.st.day} of ${root.st.days}. nothing is ever blocked while it learns.`
            : "watching: apps doing something new get flagged; new secret-file opens are held for you."
        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16
    }
    Text {
        visible: MochiGuard.connected && !root.st.helper
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "secret files aren't watched yet: the root helper (mochid) isn't installed. run sudo bash ~/dotfiles/scripts/mochi-os-root.sh. destinations and child programs are learned already."
        color: Mochi.alert; font.family: Mochi.font; font.pixelSize: 14
    }
    Row {
        spacing: 8
        OsButton { text: root.st.paused ? "resume" : "pause"; onClicked: MochiGuard.pause(!root.st.paused) }
        OsButton { text: "learn again (14 days)"; onClicked: MochiGuard.relearn() }
        OsButton { text: "trap"; onClicked: MochiOs.open("trap") }
    }
    Text { text: `${MochiGuard.apps.length} apps learned`; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 10
        model: MochiGuard.apps
        boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle {
            id: appCard
            required property var modelData
            width: ListView.view.width
            height: appCol.implicitHeight + 22
            radius: 18
            color: Mochi.dough
            ColumnLayout {
                id: appCol
                x: 14; y: 11; width: parent.width - 28
                spacing: 6
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: appCard.modelData.name; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                    Text { Layout.fillWidth: true; text: appCard.modelData.app; elide: Text.ElideMiddle; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
                    OsButton { text: "forget app"; size: 11; onClicked: MochiGuard.forget(appCard.modelData.app, "app", "") }
                }
                Repeater {
                    model: [["files", "secrets"], ["dests", "talks to"], ["children", "starts"]]
                    delegate: Flow {
                        id: flow
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 6
                        visible: (appCard.modelData[modelData[0]] ?? []).length > 0
                        Text { text: flow.modelData[1]; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13; width: 70 }
                        Repeater {
                            model: (appCard.modelData[flow.modelData[0]] ?? []).slice(0, 40)
                            delegate: Rectangle {
                                id: chip
                                required property string modelData
                                height: 24; radius: 12
                                width: chipText.implicitWidth + 30
                                color: flow.modelData[0] === "files" ? Mochi.butter : Mochi.paper
                                border.width: 2; border.color: Mochi.ink
                                Text { id: chipText; x: 9; anchors.verticalCenter: parent.verticalCenter; text: chip.modelData; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12 }
                                Text {
                                    anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter }
                                    text: "×"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                        onClicked: MochiGuard.forget(appCard.modelData.app, flow.modelData[0], chip.modelData) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
