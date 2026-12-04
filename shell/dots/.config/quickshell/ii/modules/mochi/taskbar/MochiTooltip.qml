import QtQuick
import Quickshell
import qs.modules.common.widgets
import qs.modules.mochi

// K11 tooltip: ink background, paper text. Shown above the parent while it is hovered.
PopupToolTip {
    id: root
    verticalMargin: 8
    contentItem: Rectangle {
        anchors.centerIn: parent
        implicitWidth: label.implicitWidth + 28
        implicitHeight: label.implicitHeight + 16
        radius: 16
        color: Mochi.ink
        Text {
            id: label
            anchors.centerIn: parent
            text: root.text
            color: Mochi.paper
            font.family: Mochi.font
            font.pixelSize: 14
        }
    }
}
