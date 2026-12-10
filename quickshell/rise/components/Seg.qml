import QtQuick
import qs

// rise: a fluid gauge — one rounded track with a smooth fill for the share f (glyph had separate segments; n is kept
// for the API). vertical fills bottom to top. The fill glides and fades into the track at its leading edge
Item {
    id: root

    property int n: 12
    property real f: 0
    property bool vertical: false
    property color on: Theme.fg
    property color off: Theme.s3
    property real spacing: 4 // kept for the API
    property real shown: Math.max(0, Math.min(1, f))
    Behavior on shown { NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    readonly property real thick: vertical ? width : height

    Rectangle {
        anchors.fill: parent
        radius: root.thick / 2
        color: root.off
    }
    Rectangle {
        readonly property real len: (root.vertical ? root.height : root.width) * root.shown
        visible: root.shown > 0.001
        x: 0
        y: root.vertical ? root.height - height : 0
        width: root.vertical ? root.width : Math.max(root.thick, len)
        height: root.vertical ? Math.max(root.thick, len) : root.height
        radius: root.thick / 2
        gradient: Gradient {
            orientation: root.vertical ? Gradient.Vertical : Gradient.Horizontal
            GradientStop { position: 0; color: root.vertical ? root.on : Qt.darker(root.on, 1.25) }
            GradientStop { position: 1; color: root.vertical ? Qt.darker(root.on, 1.25) : root.on }
        }
    }
}
