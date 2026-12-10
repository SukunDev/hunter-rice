import QtQuick
import qs

// rise · sunbreak: a gauge as in the Monster Hunter HUD — a slim dark track in a hairline frame and a flat fill with a
// soft sheen; the fill glides. f 0…1; color — qurio pink for research/health-like, teal for ice, gold for stamina
Item {
    id: root
    property real f: 0
    property color color: Theme.accent
    property real shown: Math.max(0, Math.min(1, f))
    Behavior on shown { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
    implicitHeight: 10

    Rectangle {
        anchors.fill: parent
        radius: 2
        color: Theme.light ? Theme.s3 : Qt.rgba(0.16, 0.17, 0.2, 0.9)
        border { width: 1; color: Theme.fade(Theme.silver, 0.18) }
    }
    Rectangle {
        x: 2; y: 2
        height: parent.height - 4
        width: (parent.width - 4) * root.shown
        visible: root.shown > 0.002
        radius: 1
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(root.color, 1.3) }
            GradientStop { position: 0.55; color: root.color }
            GradientStop { position: 1; color: Qt.darker(root.color, 1.25) }
        }
    }
}
