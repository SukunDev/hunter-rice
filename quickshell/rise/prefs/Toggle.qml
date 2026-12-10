import QtQuick
import qs
import qs.components

// тумблер: пилюля, выкл — серый кружок слева, подпись справа от него; вкл — заливка выезжает на всю длину, точка у правого
// края, подпись переезжает влево. Клик, пробел, ↵ — переключить; ← выкл, → вкл.
// rise · sunbreak: off — a midnight capsule in a faint brass rim; on — a crimson brush wash glides across, the rim warms
// to gold and a moonlit bead settles at the right
Rectangle {
    id: root

    property bool on
    property string text
    signal flip

    width: Math.max(170, lab.implicitWidth + 100)
    height: 64
    radius: Theme.corner(32)
    color: Theme.s2
    border { width: 1; color: activeFocus ? Theme.gold : Theme.fade(Theme.gold, on ? 0.6 : 0.2) }
    Behavior on border.color { ColorAnimation { duration: Theme.t } }
    activeFocusOnTab: true
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Space || e.key === Qt.Key_Return || e.key === Qt.Key_Enter) flip();
        else if (e.key === Qt.Key_Left || e.key === Qt.Key_Right) { if (on !== (e.key === Qt.Key_Right)) flip(); }
        else return;
        e.accepted = true;
    }

    // focus: a soft crimson aura
    Rectangle {
        anchors { fill: parent; margins: -5 }
        radius: root.radius + 5
        color: "transparent"
        border { width: 4; color: Theme.fade(Theme.glow, root.activeFocus ? 0.16 : 0) }
        Behavior on border.color { ColorAnimation { duration: Theme.t } }
    }

    Rectangle {
        id: wash
        x: 6
        y: 6
        width: root.on ? root.width - 12 : height
        height: root.height - 12
        radius: Theme.corner(height / 2)
        color: Theme.s3
        border { width: 1; color: root.on ? Theme.fade(Theme.gold, 0.55) : Theme.fade(Theme.gold, 0.25) }
        Behavior on width { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        Rectangle { // the crimson wash
            anchors.fill: parent
            radius: parent.radius
            opacity: root.on ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.calm } }
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.darker(Theme.accent, 1.3) }
                GradientStop { position: 1; color: Theme.accent } }
        }
        Diamond {
            anchors { right: parent.right; rightMargin: root.on ? 18 : (parent.width - width) / 2; verticalCenter: parent.verticalCenter }
            size: root.on ? 14 : 10
            color: root.on ? Theme.fg : Theme.fade(Theme.gold, 0.5)
            Behavior on size { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        }
    }
    Lb {
        id: lab
        x: root.on ? 30 : 76 // вкл — точка справа, подпись уступает ей место
        Behavior on x { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: root.on ? Theme.fg : root.activeFocus ? Theme.gold : Theme.grey
        Behavior on color { ColorAnimation { duration: Theme.t } }
    }
    TapHandler { onTapped: root.flip() }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
