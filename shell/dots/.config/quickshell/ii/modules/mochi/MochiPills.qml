import QtQuick
import qs.modules.mochi

// K11 choice pills: one row, the picked one is ink-filled. `picked(option)`.
Row {
    id: root
    property var options: []
    property string current: ""
    property var labels: ({})
    signal picked(string option)
    spacing: 6
    Repeater {
        model: root.options
        delegate: Rectangle {
            id: pill
            required property string modelData
            readonly property bool on: root.current === modelData
            implicitWidth: t.implicitWidth + 26
            implicitHeight: 32
            radius: 16
            color: on ? Mochi.ink : m.containsMouse ? Mochi.dough : Mochi.paper
            border.width: 2.5; border.color: Mochi.ink
            Text {
                id: t
                anchors.centerIn: parent
                text: root.labels[pill.modelData] ?? pill.modelData
                color: pill.on ? Mochi.paper : Mochi.ink
                font.family: Mochi.font; font.pixelSize: 14; font.weight: pill.on ? Font.DemiBold : Font.Normal
            }
            MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(pill.modelData) }
        }
    }
}
