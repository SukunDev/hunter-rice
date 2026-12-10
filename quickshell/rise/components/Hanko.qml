import QtQuick
import qs

// a red seal stamp with a kanji carved in it: slightly rotated, slightly rough, as if pressed by hand
Item {
    id: root
    property string glyph: "狩"
    property real size: 30
    property color ink: Theme.red
    property bool pressed: false
    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        anchors.margins: root.pressed ? 1 : 0
        rotation: -4
        radius: root.size * 0.12
        antialiasing: true
        color: root.pressed ? Theme.redDeep : root.ink
        border { width: Math.max(1, root.size * 0.05); color: Qt.lighter(root.ink, 1.25) }
        Behavior on color { ColorAnimation { duration: 120 } }

        // inner carved border
        Rectangle {
            anchors { fill: parent; margins: root.size * 0.11 }
            radius: root.size * 0.06
            color: "transparent"
            border { width: Math.max(1, root.size * 0.035); color: Theme.fade(Theme.fg, 0.75) }
        }
        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: root.size * 0.02
            text: root.glyph
            color: Theme.fg
            font { family: Theme.brush; pixelSize: root.size * 0.58 }
        }
    }
}
