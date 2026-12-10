import QtQuick
import QtQuick.Shapes
import qs

// rise: a brushed ring — a thin track and a smooth ink arc for the lit share f, clockwise from 12, round tip.
// Same API as glyph's dot ring (n is ignored; dot → stroke width), so every gauge in the shell turns fluid at once
Item {
    id: root

    property int n: 44
    property real f: 1
    property real dot: 6
    property color on: Theme.fg
    property color off: Theme.s3
    property real shown: Math.max(0, Math.min(1, f))
    Behavior on shown { NumberAnimation { duration: 700; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    readonly property real r: Math.min(width, height) / 2 - dot / 2

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.off
            strokeWidth: Math.max(1, root.dot * 0.45)
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: root.r; radiusY: root.r; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.shown > 0.002 ? root.on : "transparent"
            strokeWidth: root.dot
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: root.r; radiusY: root.r; startAngle: -90; sweepAngle: 360 * root.shown }
        }
    }
    // a soft bead at the arc's tip, like the last press of a brush
    Rectangle {
        visible: root.shown > 0.01 && root.shown < 0.999
        readonly property real a: (root.shown * 360 - 90) * Math.PI / 180
        width: root.dot * 1.5
        height: width
        radius: width / 2
        color: root.on
        x: root.width / 2 + root.r * Math.cos(a) - width / 2
        y: root.height / 2 + root.r * Math.sin(a) - height / 2
    }
}
