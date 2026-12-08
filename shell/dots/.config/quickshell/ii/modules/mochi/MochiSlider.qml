import QtQuick
import qs.modules.mochi

// K11 slider: dough track with an ink border, accent fill, paper knob. `moved(v)` on release.
Item {
    id: root
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property real value: 0
    property string unit: ""
    signal moved(real v)
    implicitWidth: 220
    implicitHeight: 34
    readonly property real frac: to > from ? (value - from) / (to - from) : 0
    property real dragValue: value
    readonly property real shown: drag.pressed ? dragValue : value
    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        x: 11; width: parent.width - 22; height: 14; radius: 7
        color: Mochi.dough
        border.width: 2.5; border.color: Mochi.ink
        Rectangle {
            x: 2.5; y: 2.5; height: parent.height - 5; radius: height / 2
            width: Math.max(0, (parent.width - 5) * (root.to > root.from ? (root.shown - root.from) / (root.to - root.from) : 0))
            color: Mochi.accent
        }
    }
    Rectangle {
        id: knob
        width: 26; height: 26; radius: 13
        anchors.verticalCenter: parent.verticalCenter
        x: track.x + track.width * (root.to > root.from ? (root.shown - root.from) / (root.to - root.from) : 0) - 13
        color: drag.pressed ? Mochi.butter : Mochi.paper
        border.width: Mochi.border; border.color: Mochi.ink
    }
    MouseArea {
        id: drag
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function at(mx) {
            const f = Math.max(0, Math.min(1, (mx - track.x) / track.width));
            const raw = root.from + f * (root.to - root.from);
            return Math.round(raw / root.stepSize) * root.stepSize;
        }
        onPressed: m => root.dragValue = at(m.x)
        onPositionChanged: m => { if (pressed) root.dragValue = at(m.x); }
        onReleased: root.moved(root.dragValue)
    }
    WheelHandler {
        onWheel: e => root.moved(Math.max(root.from, Math.min(root.to, root.value + (e.angleDelta.y > 0 ? 1 : -1) * root.stepSize)))
    }
}
