import QtQuick
import QtQuick.Shapes
import qs.modules.mochi

// K11 checkbox: 30px, radius 10, 3px ink border; checked = accent with an ink tick.
Item {
    id: root
    property bool checked: false
    property string text: ""
    signal toggled(bool checked)
    implicitWidth: row.implicitWidth
    implicitHeight: 30

    Row {
        id: row
        spacing: 10
        Rectangle {
            width: 30
            height: 30
            radius: 10
            color: root.checked ? Mochi.accent : Mochi.paper
            border.width: Mochi.border
            border.color: Mochi.ink
            Shape {
                visible: root.checked
                anchors.centerIn: parent
                width: 14
                height: 14
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Mochi.ink
                    strokeWidth: 2.4
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    fillColor: "transparent"
                    // M4 12 l5 5 L20 6 in a 24 box, scaled to 14
                    startX: 2.3; startY: 7
                    PathLine { x: 5.25; y: 9.9 }
                    PathLine { x: 11.7; y: 3.5 }
                }
            }
        }
        Text {
            visible: root.text.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: Mochi.ink
            font.family: Mochi.font
            font.pixelSize: 15
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { root.checked = !root.checked; root.toggled(root.checked); }
    }
}
