import QtQuick
import QtQuick.Shapes
import qs.modules.mochi

// Horizontal dashed rule (K02/K03 footers: 2px dashed #e5d2c4).
Shape {
    id: root
    property color color: Mochi.line
    property real thickness: 2
    implicitHeight: thickness
    ShapePath {
        strokeColor: root.color
        strokeWidth: root.thickness
        strokeStyle: ShapePath.DashLine
        dashPattern: [3, 2]
        fillColor: "transparent"
        startX: 0; startY: root.thickness / 2
        PathLine { x: root.width; y: root.thickness / 2 }
    }
}
