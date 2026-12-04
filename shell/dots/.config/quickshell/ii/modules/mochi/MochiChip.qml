import QtQuick
import qs.modules.mochi

// K03 quick-setting toggle: 58px pill, title + status. on = mint (or butter for "warm" states).
Rectangle {
    id: root
    property string title: ""
    property string status: ""
    property bool on: false
    property color onColor: Mochi.mint
    signal clicked()
    signal rightClicked()
    implicitHeight: 58
    radius: 29
    color: on ? onColor : (mouse.containsMouse ? Mochi.dough : Mochi.paper)
    border.width: Mochi.border
    border.color: Mochi.ink
    Column {
        anchors { left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        Text {
            text: root.title
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            text: root.status
            elide: Text.ElideRight
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: e => e.button === Qt.RightButton ? root.rightClicked() : root.clicked()
    }
}
