import QtQuick
import qs

// rise · sunbreak: a section heading as in the Monster Hunter menus — "◆ Heading" in bold white, an optional brush kanji
// beside it (decoration), and a dashed rule running to the right edge
Item {
    id: root
    property string text
    property string kanji: ""
    property real px: 13
    property color color: Theme.fg
    implicitHeight: Math.max(label.implicitHeight, 20)
    implicitWidth: 200

    Row {
        id: head
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        spacing: 8
        Diamond { anchors.verticalCenter: parent.verticalCenter; size: root.px * 0.7; color: Theme.hilite }
        Text {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.color
            font { family: Theme.ui; pixelSize: root.px * 1.1; weight: Font.Bold; letterSpacing: root.px * 0.06; capitalization: Font.AllUppercase }
        }
        Text {
            visible: !!root.kanji
            anchors.verticalCenter: parent.verticalCenter
            text: root.kanji
            color: Theme.fade(Theme.hilite, 0.75)
            font { family: Theme.brush; pixelSize: root.px * 1.25 }
        }
    }
    Dash {
        anchors { left: head.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
    }
}
