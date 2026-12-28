import QtQuick
import qs
import qs.components

// a button of the Guild Seal; lit — the one that lets it through
Rectangle {
    id: b
    property string text
    property bool lit: false
    signal hit()
    width: Math.max(110, lb.implicitWidth + 40)
    height: 40
    radius: 20
    opacity: enabled ? 1 : 0.45
    color: lit ? ma.containsMouse ? Qt.lighter(Theme.accent, 1.15) : Theme.accent : ma.containsMouse ? Theme.s3 : Theme.s2
    border { width: 1; color: Theme.fade(Theme.gold, lit ? 0.75 : 0.3) }
    Lb { id: lb; anchors.centerIn: parent; text: b.text; px: 11; color: b.lit ? Theme.accentText : Theme.fg }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.hit() }
}
