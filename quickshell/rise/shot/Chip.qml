import QtQuick
import qs
import qs.components

// rise · sunbreak: a mode chip, like the launcher's — on: a Malzeno crimson capsule with parchment text and a faint brass
// rim; off: grey caps that warm to brass under the cursor
Rectangle {
    id: chip
    property alias text: lb.text
    property bool on
    signal clicked

    width: lb.width + 32
    height: 36
    radius: height / 2
    gradient: Gradient {
        GradientStop { position: 0; color: chip.on ? Qt.lighter(Theme.accent, 1.12) : "transparent" }
        GradientStop { position: 1; color: chip.on ? Qt.darker(Theme.accent, 1.18) : "transparent" }
    }
    border { width: 1; color: chip.on ? Theme.fade(Theme.gold, 0.55) : hover.hovered ? Theme.fade(Theme.gold, 0.3) : "transparent" }
    Behavior on border.color { ColorAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.calm } }

    Lb {
        id: lb
        anchors.centerIn: parent
        px: 11
        color: chip.on ? Theme.fg : hover.hovered ? Theme.gold : Theme.grey
        Behavior on color { ColorAnimation { duration: Theme.t } }
    }
    TapHandler { onTapped: chip.clicked() }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
}
