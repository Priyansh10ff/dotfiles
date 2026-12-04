import QtQuick
import qs.modules.mochi

// K03 compact level bar: white track, 3px ink border, flat fill. Drag or scroll to change.
Item {
    id: root
    property real value: 0      // 0..1
    property color fill: Mochi.accent
    property real barHeight: 22
    property bool interactive: true
    signal moved(real value)
    implicitHeight: barHeight

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.barHeight
        radius: Math.min(12, height / 2)
        color: "#ffffff"
        border.width: Mochi.border
        border.color: Mochi.ink
        Rectangle {
            x: Mochi.border; y: Mochi.border
            height: parent.height - Mochi.border * 2
            width: Math.max(0, Math.min(1, root.value)) * (parent.width - Mochi.border * 2)
            radius: Math.max(0, parent.radius - Mochi.border)
            color: root.fill
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        function set(x) { root.moved(Math.max(0, Math.min(1, x / width))); }
        onPressed: e => set(e.x)
        onPositionChanged: e => { if (pressed) set(e.x); }
        onWheel: e => root.moved(Math.max(0, Math.min(1, root.value + (e.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
