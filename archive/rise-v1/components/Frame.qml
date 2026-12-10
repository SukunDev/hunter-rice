import QtQuick
import QtQuick.Shapes
import qs

// The Rise HUD panel: chamfered corners, an outer gold line and a dimmer inner line, tiny diamonds at the corners
// and a crest on top. Children go inside `content` padding.
Item {
    id: root

    property real cut: 14                 // chamfer size
    property color fill: Theme.fade(Theme.s1, 0.94)
    property color line: Theme.gold
    property color inner: Theme.goldDim
    property real inset: 5                // gap between outer and inner line
    property bool crest: true             // diamond on the top edge
    property bool corners: true
    default property alias content: holder.data
    property real padding: 22

    function poly(x0, y0, w, h, c) {
        return [Qt.point(x0 + c, y0), Qt.point(x0 + w - c, y0), Qt.point(x0 + w, y0 + c), Qt.point(x0 + w, y0 + h - c),
                Qt.point(x0 + w - c, y0 + h), Qt.point(x0 + c, y0 + h), Qt.point(x0, y0 + h - c), Qt.point(x0, y0 + c), Qt.point(x0 + c, y0)];
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: root.fill
            strokeColor: root.line
            strokeWidth: 1.2
            joinStyle: ShapePath.MiterJoin
            PathPolyline { path: root.poly(0.6, 0.6, root.width - 1.2, root.height - 1.2, root.cut) }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.inner
            strokeWidth: 1
            joinStyle: ShapePath.MiterJoin
            PathPolyline { path: root.poly(root.inset, root.inset, root.width - 2 * root.inset, root.height - 2 * root.inset, Math.max(2, root.cut - root.inset * 0.6)) }
        }
    }

    // corner studs, sitting on the chamfers
    Repeater {
        model: root.corners ? [[0, 0], [1, 0], [0, 1], [1, 1]] : []
        Diamond {
            required property var modelData
            size: 6
            color: Theme.gold
            x: modelData[0] ? root.width - root.cut / 2 - size / 2 - 1 : root.cut / 2 - size / 2 + 1
            y: modelData[1] ? root.height - root.cut / 2 - size / 2 - 1 : root.cut / 2 - size / 2 + 1
        }
    }

    // crest: a small gold diamond flanked by short rules, breaking the top line
    Row {
        visible: root.crest
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.top }
        spacing: 5
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 22; height: 1; color: Theme.gold }
        Diamond { anchors.verticalCenter: parent.verticalCenter; size: 9; color: Theme.bg; border: Theme.gold
            Diamond { anchors.centerIn: parent; size: 4; color: Theme.red }
        }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 22; height: 1; color: Theme.gold }
    }

    Item {
        id: holder
        anchors { fill: parent; margins: root.padding }
    }
}
