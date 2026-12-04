import QtQuick
import qs.modules.mochi

// K11 pill button. kind: "primary" (accent) | "secondary" (paper).
// Pressed: sinks 5px into its hard shadow. Disabled: dashed #c9b2a6 outline, no shadow.
Item {
    id: root
    property string text: ""
    property string kind: "primary"
    property bool enabled: true
    property real fontSize: 16
    signal clicked()

    implicitWidth: label.implicitWidth + 48 + Mochi.border * 2
    implicitHeight: 48 + Mochi.shadowSmall
    opacity: 1

    readonly property bool pressed: mouse.pressed && root.enabled

    Rectangle { // hard shadow
        visible: root.enabled
        y: Mochi.shadowSmall
        width: parent.width
        height: 48
        radius: 24
        color: Mochi.ink
    }

    Rectangle {
        id: face
        y: root.pressed ? Mochi.shadowSmall : 0
        width: parent.width
        height: 48
        radius: 24
        color: !root.enabled ? "transparent" : root.kind === "primary" ? Mochi.accent : Mochi.paper
        border.width: root.enabled ? Mochi.border : 0
        border.color: Mochi.ink
        Behavior on y { NumberAnimation { duration: 60 } }

        MochiDashedOutline {
            visible: !root.enabled
            anchors.fill: parent
            radius: 24
        }
        Text {
            id: label
            anchors.centerIn: parent
            text: root.text
            color: root.enabled ? Mochi.ink : "#a89088"
            font.family: Mochi.font
            font.pixelSize: root.fontSize
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
