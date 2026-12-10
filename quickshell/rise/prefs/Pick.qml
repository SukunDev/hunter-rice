import QtQuick
import qs
import qs.components

// выбор одного из нескольких: пилюля, слева подпись, сегмент переезжает на выбранное. ←→ или клик.
// cur -1 (значения нет среди opts) — сегмента нет.
// rise · sunbreak: a midnight capsule in a faint brass rim; the chosen option rides a crimson brush capsule with a gold rim.
// Segments are as wide as the widest option (Cinzel caps run wide), never under 104
Rectangle {
    id: root

    property string label
    property var opts: []
    property int cur: -1
    signal picked(int i)

    FontMetrics { id: fm; font { family: Theme.mono; pixelSize: 12; weight: Font.DemiBold } }
    readonly property real seg: Math.max(104, ...opts.map(o => fm.advanceWidth(String(o).toUpperCase()) + String(o).length * 12 * 0.14 + 36))
    width: head.width + opts.length * seg + 8
    height: 64
    radius: Theme.corner(32)
    color: Theme.s2
    border { width: 1; color: activeFocus ? Theme.gold : Theme.fade(Theme.gold, 0.2) }
    Behavior on border.color { ColorAnimation { duration: Theme.t } }
    activeFocusOnTab: true
    Keys.onPressed: e => {
        const n = opts.length;
        if (e.key === Qt.Key_Left) picked((Math.max(cur, 0) + n - 1) % n);
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_Space) picked((cur + 1) % n);
        else return;
        e.accepted = true;
    }

    Rectangle { // focus aura
        anchors { fill: parent; margins: -5 }
        radius: root.radius + 5
        color: "transparent"
        border { width: 4; color: Theme.fade(Theme.glow, root.activeFocus ? 0.16 : 0) }
    }

    Row {
        id: head
        anchors.verticalCenter: parent.verticalCenter
        leftPadding: 24
        rightPadding: 14
        spacing: 10
        Diamond { anchors.verticalCenter: parent.verticalCenter; size: 7; color: root.activeFocus ? Theme.gold : Theme.fade(Theme.gold, 0.45) }
        Lb {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.activeFocus ? Theme.gold : Theme.grey
        }
    }
    Rectangle {
        visible: root.cur >= 0
        x: head.width + 4 + Math.max(0, root.cur) * root.seg
        y: 6
        width: root.seg
        height: root.height - 12
        radius: height / 2
        border { width: 1; color: Theme.fade(Theme.gold, 0.75) }
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.darker(Theme.accent, 1.3) }
            GradientStop { position: 1; color: Theme.accent } }
        Behavior on x { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
    }
    Repeater {
        model: root.opts
        Lb {
            required property string modelData
            required property int index
            x: head.width + 4 + index * root.seg
            width: root.seg
            height: root.height
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: modelData
            color: index === root.cur ? Theme.fg : Theme.grey
            Behavior on color { ColorAnimation { duration: Theme.t } }
            TapHandler { onTapped: root.picked(parent.index) }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
    }
}
