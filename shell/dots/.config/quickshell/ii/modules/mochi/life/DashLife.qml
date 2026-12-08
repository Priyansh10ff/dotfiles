pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.mochi
import qs.modules.mochi.taskbar

// MOCHI-OS #1 on the dashboard home tab: age, wardrobe (unlocked items selectable, locked ones
// greyed with how to earn them; the choice is saved) and the memory book (latest 20 lines).
ColumnLayout {
    id: root
    spacing: 10

    Text {
        text: MochiLife.enabled
            ? `mochi is ${MochiLife.age} day${MochiLife.age === 1 ? "" : "s"} old · ${MochiLife.life.commits ?? 0} commits`
            : "mochi grows up is off (life.enable)"
        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
    }

    Text { text: "wardrobe"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.DemiBold }
    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: MochiLife.items
            delegate: Rectangle {
                id: chip
                required property var modelData
                readonly property bool open: MochiLife.isUnlocked(modelData.id)
                readonly property bool worn: MochiLife.chosen === modelData.id
                Layout.fillWidth: true
                implicitHeight: 82
                radius: 16
                color: worn ? Mochi.mint : open ? Mochi.paper : "transparent"
                border.width: open ? Mochi.border : 2
                border.color: open ? Mochi.ink : Mochi.disabled
                opacity: open ? 1 : 0.75
                MochiSvg {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 6
                    width: 56; height: 40
                    opacity: chip.open ? 1 : 0.35
                    // crop the hat area of the 300x300 hat art (it sits at y -60..80)
                    svg: {
                        const s = MochiLife.hatSvg(chip.modelData.id);
                        return s.replace('viewBox="0 -60 300 300"', 'viewBox="20 -60 260 186"').replace('width="300" height="300"', 'width="260" height="186"');
                    }
                }
                Text {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
                    width: parent.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    text: chip.open ? chip.modelData.name : chip.modelData.short
                    color: chip.open ? Mochi.ink : Mochi.inkSoft
                    font.family: Mochi.font; font.pixelSize: 11
                    lineHeight: 0.9
                }
                MouseArea {
                    id: chipMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: chip.open ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (chip.open) MochiLife.choose(chip.modelData.id)
                }
                MochiTooltip {
                    text: chip.open ? (chip.worn ? "wearing · click to take off" : "click to wear") : `earn it: ${chip.modelData.how}`
                    extraVisibleCondition: chipMouse.containsMouse
                }
            }
        }
    }

    Text { text: "memory book"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.DemiBold }
    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 4
        model: MochiLife.memory
        boundsBehavior: Flickable.StopAtBounds
        delegate: Text {
            required property string modelData
            width: ListView.view.width
            wrapMode: Text.WordWrap
            text: modelData
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
        }
        Text {
            visible: parent.count === 0
            text: "nothing yet. mochi writes one line per notable day."
            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
        }
    }
}
