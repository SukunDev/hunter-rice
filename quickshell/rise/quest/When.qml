import QtQuick
import qs
import qs.components

// rise: a pill in the Quest Log that steps through its choices (when, how often). A file of its own: a running shell can't take a
// new inline component into a file it already knows
Rectangle {
    id: pill
    property string icon
    property string text
    property bool lit
    signal hit()
    width: row.width + 24
    height: 30
    radius: 15
    color: ph.containsMouse ? Theme.s3 : Theme.s2
    border { width: 1; color: Theme.fade(Theme.gold, lit ? 0.75 : 0.25) }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon { anchors.verticalCenter: parent.verticalCenter; text: pill.icon; font.pixelSize: 14; color: pill.lit ? Theme.hilite : Theme.grey }
        Lb { anchors.verticalCenter: parent.verticalCenter; text: pill.text; px: 10; color: pill.lit ? Theme.fg : Theme.grey }
    }
    MouseArea { id: ph; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.hit() }
}
