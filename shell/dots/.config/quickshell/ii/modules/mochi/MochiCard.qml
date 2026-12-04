import QtQuick
import qs.modules.mochi

// Paper card with a 3px ink border and a solid (unblurred) ink drop shadow.
// Put content in `data` (default) — it is laid out inside `face`.
Item {
    id: root
    property real radius: Mochi.radiusCard
    property real shadow: Mochi.shadowLarge
    property color color: Mochi.paper
    property real borderWidth: Mochi.border
    default property alias content: face.data
    readonly property alias face: face
    implicitHeight: face.implicitHeight + shadow

    Rectangle {
        x: 0; y: root.shadow
        width: face.width; height: face.height
        radius: root.radius
        color: Mochi.ink
    }
    Rectangle {
        id: face
        width: root.width
        height: root.height - root.shadow
        radius: root.radius
        color: root.color
        border.width: root.borderWidth
        border.color: Mochi.ink
    }
}
