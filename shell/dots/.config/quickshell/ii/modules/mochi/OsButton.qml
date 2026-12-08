import QtQuick
import qs.modules.mochi

// Small Mochi pill button used across the Mochi OS views.
Rectangle {
    id: b
    property string text: ""
    property color fill: Mochi.paper
    property color ink: Mochi.ink
    property bool enabledLook: true
    property real size: 14
    signal clicked()
    implicitWidth: label.implicitWidth + 26
    implicitHeight: size * 2.3
    radius: height / 2
    color: mouse.containsMouse && enabledLook ? Qt.darker(fill, 1.06) : fill
    border.width: 2.5; border.color: Mochi.ink
    opacity: enabledLook ? 1 : 0.45
    Text {
        id: label
        anchors.centerIn: parent
        text: b.text
        color: b.ink; font.family: Mochi.font; font.pixelSize: b.size; font.weight: Font.DemiBold
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: b.enabledLook ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (b.enabledLook) b.clicked()
    }
}
