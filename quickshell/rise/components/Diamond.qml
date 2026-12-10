import QtQuick

// a small rotated square — studs, bullets, crests
Item {
    id: root
    property real size: 8
    property color color: "white"
    property color border: "transparent"
    default property alias inside: sq.data
    width: size
    height: size
    Rectangle {
        id: sq
        anchors.centerIn: parent
        width: root.size / Math.SQRT2
        height: width
        rotation: 45
        antialiasing: true
        color: root.color
        border { width: root.border.a > 0 ? 1 : 0; color: root.border }
    }
}
