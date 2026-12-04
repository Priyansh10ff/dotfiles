import qs.modules.common
import qs.modules.mochi
import QtQuick
import QtQuick.Controls

/**
 * Mochi: K11 toggle switch. On = mint track + ink knob, off = paper track + outlined knob.
 * `scale` is kept for end-4 callers: 0.75 (their default) is the board size, 60x34.
 */
Switch {
    id: root
    property real scale: 0.75
    readonly property real k: root.scale / 0.75
    implicitHeight: 34 * k
    implicitWidth: 60 * k
    property color activeColor: Mochi.mint
    property color inactiveColor: Mochi.paper

    PointingHandInteraction {}

    background: Rectangle {
        width: parent.width
        height: parent.height
        radius: height / 2
        color: root.checked ? root.activeColor : root.inactiveColor
        border.width: Mochi.border
        border.color: root.enabled ? Mochi.ink : Mochi.disabled
        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }

    indicator: Rectangle {
        width: 22 * root.k
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? parent.width - width - 6 * root.k : 6 * root.k
        color: root.checked ? Mochi.ink : Mochi.paper
        border.width: root.checked ? 0 : Mochi.border
        border.color: Mochi.ink
        Behavior on x {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }
    }
}
