import QtQuick
import QtQuick.Effects
import qs.modules.common

// Mochi: solid drop shadow, no blur (K11: 0 8px 0 ink on panels).
RectangularShadow {
    required property var target
    anchors.fill: target
    radius: target.radius
    blur: 0
    offset: Qt.vector2d(0.0, 8.0)
    spread: 0
    color: Appearance.colors.colShadow
    cached: true
}
