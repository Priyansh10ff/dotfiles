pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.mochi.menu
import QtQuick.Layouts
import qs.modules.mochi

// MOCHI-WIN #5/#10: a row of picture tiles (layouts or screen setups). Hover/arrow = accent.
Item {
    id: card
    property string title: ""
    property string hint: ""
    property var options: []
    property bool enabledAll: true
    property int sel: 0
    signal picked(string id)
    signal cancel()
    implicitWidth: row.implicitWidth + 56
    implicitHeight: col.implicitHeight + 48 + Mochi.shadowLarge
    focus: true
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape) card.cancel();
        else if (e.key === Qt.Key_Left) sel = Math.max(0, sel - 1);
        else if (e.key === Qt.Key_Right) sel = Math.min(options.length - 1, sel + 1);
        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && enabledAll) card.picked(options[sel].id);
        else { const o = options.find(x => x.key === e.key); if (o && enabledAll) card.picked(o.id); }
        e.accepted = true;
    }
    Rectangle { y: Mochi.shadowLarge; width: parent.width; height: parent.height - Mochi.shadowLarge; radius: Mochi.radiusCard; color: Mochi.ink }
    Rectangle {
        width: parent.width; height: parent.height - Mochi.shadowLarge
        radius: Mochi.radiusCard; color: Mochi.paper
        border.width: Mochi.border; border.color: Mochi.ink
        MouseArea { anchors.fill: parent }
        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 24; leftMargin: 28; rightMargin: 28 }
            spacing: 14
            Text { text: card.title; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 20; font.weight: Font.DemiBold }
            Row {
                id: row
                spacing: 14
                opacity: card.enabledAll ? 1 : 0.45
                Repeater {
                    model: card.options
                    delegate: Rectangle {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool on: card.sel === index && card.enabledAll
                        width: 150; height: 136
                        radius: 22
                        color: on ? Mochi.accent : Mochi.dough
                        border.width: on ? Mochi.border : 2; border.color: on ? Mochi.ink : Mochi.line
                        // the picture
                        Item {
                            id: pic
                            x: 17; y: 14; width: 116; height: 72
                            // layouts: cells inside one screen
                            Rectangle {
                                visible: !!tile.modelData.cells
                                anchors.fill: parent; radius: 10; color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
                                Repeater {
                                    model: tile.modelData.cells ?? []
                                    delegate: Rectangle {
                                        required property var modelData
                                        x: 5 + modelData[0] * (pic.width - 10) + 2; y: 5 + modelData[1] * (pic.height - 10) + 2
                                        width: modelData[2] * (pic.width - 10) - 4; height: modelData[3] * (pic.height - 10) - 4
                                        radius: 5; color: tile.on ? Mochi.butter : Mochi.sky; border.width: 2; border.color: Mochi.ink
                                    }
                                }
                            }
                            // displays: two screens, on or off
                            Row {
                                visible: !!tile.modelData.screens
                                anchors.centerIn: parent
                                spacing: 8
                                Repeater {
                                    model: tile.modelData.screens ?? []
                                    delegate: Rectangle {
                                        required property int modelData
                                        required property int index
                                        width: 52; height: 38; radius: 7
                                        color: modelData ? (tile.on ? Mochi.butter : Mochi.sky) : "transparent"
                                        border.width: 2.5; border.color: modelData ? Mochi.ink : Mochi.disabled
                                        Text { anchors.centerIn: parent; text: tile.modelData.same && modelData ? "1" : String(index + 1)
                                            color: modelData ? Mochi.ink : Mochi.disabled; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold }
                                    }
                                }
                            }
                        }
                        Text {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
                            text: tile.modelData.label; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14; font.weight: tile.on ? Font.DemiBold : Font.Normal
                        }
                        Text { anchors { right: parent.right; top: parent.top; margins: 7 } text: String(tile.index + 1); color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 11 }
                        MouseArea {
                            anchors.fill: parent; hoverEnabled: true
                            cursorShape: card.enabledAll ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onEntered: card.sel = tile.index
                            onClicked: if (card.enabledAll) card.picked(tile.modelData.id)
                        }
                    }
                }
            }
            Text { text: card.hint; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
        }
    }
}
