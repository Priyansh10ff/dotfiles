import QtQuick
import QtQuick.Shapes
import qs.modules.mochi

// N01 ring: 12px line-coloured track with a rounded accent arc; dashed track when "asleep".
Item {
    id: root
    property real value: 0          // 0..1
    property color fill: Mochi.accent
    property bool dashed: false
    property string label: ""
    property color labelColor: Mochi.ink
    property int labelSize: 20
    implicitWidth: 96
    implicitHeight: 96

    readonly property real r: width / 2 - 10
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Mochi.line
            strokeWidth: 12
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            strokeStyle: root.dashed ? ShapePath.DashLine : ShapePath.SolidLine
            dashPattern: [0.5, 0.67]
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.r; radiusY: root.r
                startAngle: 0; sweepAngle: 360
            }
        }
        ShapePath {
            strokeColor: root.value > 0.005 && !root.dashed ? root.fill : "transparent"
            strokeWidth: 12
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.r; radiusY: root.r
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, root.value))
            }
        }
    }
    Text {
        anchors.centerIn: parent
        text: root.label
        color: root.labelColor
        font.family: Mochi.font
        font.pixelSize: root.labelSize
        font.weight: Font.DemiBold
    }
}
