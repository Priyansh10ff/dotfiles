import QtQuick
import QtQuick.Shapes
import qs.modules.mochi

// Dashed rounded outline (K11 disabled state).
Shape {
    id: root
    property real radius: 24
    property color strokeColor: Mochi.disabled
    property real strokeWidth: Mochi.border
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: root.strokeColor
        strokeWidth: root.strokeWidth
        strokeStyle: ShapePath.DashLine
        dashPattern: [2, 1.5]
        fillColor: "transparent"
        PathRectangle {
            x: root.strokeWidth / 2
            y: root.strokeWidth / 2
            width: root.width - root.strokeWidth
            height: root.height - root.strokeWidth
            radius: root.radius - root.strokeWidth / 2
        }
    }
}
