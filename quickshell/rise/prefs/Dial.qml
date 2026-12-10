import QtQuick
import QtQuick.Shapes
import qs
import qs.components

// число кольцом точек: горит доля от 12 по часовой, голова крупнее, в центре Doto. Тянуть по кругу, колесо, ←→ — шаг.
// Пока крутят — своё v (по нему же живёт превью), наружу moved(v) один раз: на отпускании или через 250 мс тишины.
// live — на каждый шаг (яркость). Свои точки, не Ring: его волна 8 мс на точку под пальцем выглядит как лаг
Column {
    id: root

    property real value
    property real from: 0
    property real to: 100
    property real step: 1
    property int n: 40
    property real size: 150
    property string label
    property string text: Math.round(v)
    property bool live: false
    property real v: value
    signal moved(real v)

    readonly property real dot: Math.max(5, size / 26)
    readonly property int lit: Math.round(n * (v - from) / (to - from))
    function put(x) {
        x = Math.max(from, Math.min(to, from + Math.round((x - from) / step) * step));
        if (x === v) return;
        v = x;
        if (live) moved(x);
        else wait.restart();
    }
    onValueChanged: if (!area.pressed && !wait.running) v = value
    Timer { id: wait; interval: 250; onTriggered: if (!area.pressed && root.v !== root.value) root.moved(root.v) }

    spacing: 12
    activeFocusOnTab: true
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Left) put(v - step);
        else if (e.key === Qt.Key_Right) put(v + step);
        else return;
        e.accepted = true;
    }

    Item {
        width: root.size
        height: root.size

        // rise · sunbreak: a faint brass rim around the gauge, a midnight well inside
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.fade(Theme.s2, 0.6)
            border { width: 1; color: Theme.fade(Theme.gold, root.activeFocus ? 0.7 : 0.22) }
            Behavior on border.color { ColorAnimation { duration: Theme.t } }
        }
        // rise: a brushed arc instead of dots — follows the finger with no lag, a round bead at its head (Lunagaron ice)
        Shape {
            id: arc
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            readonly property real r: root.size / 2 - root.dot - 6
            readonly property real f: Math.max(0, Math.min(1, (root.v - root.from) / (root.to - root.from)))
            ShapePath {
                fillColor: "transparent"; strokeColor: Theme.s3; strokeWidth: root.dot * 0.5; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: root.size / 2; centerY: root.size / 2; radiusX: arc.r; radiusY: arc.r; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                fillColor: "transparent"; strokeColor: arc.f > 0.002 ? Theme.teal : "transparent"; strokeWidth: root.dot; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: root.size / 2; centerY: root.size / 2; radiusX: arc.r; radiusY: arc.r; startAngle: -90; sweepAngle: 360 * arc.f }
            }
        }
        Rectangle {
            readonly property real f: Math.max(0, Math.min(1, (root.v - root.from) / (root.to - root.from)))
            readonly property real a: f * 2 * Math.PI - Math.PI / 2
            readonly property real r: root.size / 2 - root.dot - 6
            width: root.dot * 2; height: width; radius: width / 2
            color: Qt.lighter(Theme.teal, 1.25)
            border { width: 1; color: Theme.fg }
            x: root.size / 2 + r * Math.cos(a) - width / 2
            y: root.size / 2 + r * Math.sin(a) - height / 2
        }
        Num { anchors.centerIn: parent; text: root.text; font.pixelSize: Math.max(26, root.size * 0.3) }

        MouseArea {
            id: area
            anchors.fill: parent
            preventStealing: true
            property real last: -1
            property real acc: 0
            function at(x, y) {
                if (Math.hypot(x - width / 2, y - height / 2) < width * 0.2) return; // центр — не угол
                const f = (Math.atan2(x - width / 2, height / 2 - y) / (2 * Math.PI) + 1) % 1;
                if (last >= 0 && Math.abs(f - last) > 0.5) return root.put(last > 0.5 ? root.to : root.from); // через 12 не перескакивать
                last = f;
                root.put(root.from + f * (root.to - root.from));
            }
            onPressed: e => { last = -1; root.forceActiveFocus(); at(e.x, e.y); }
            onPositionChanged: e => at(e.x, e.y)
            onReleased: {
                wait.stop();
                if (root.v !== root.value) root.moved(root.v);
            }
            // тачпад шлёт мелкие дельты — копим до щелчка колеса
            onWheel: w => {
                acc += w.angleDelta.y;
                while (Math.abs(acc) >= 120) {
                    root.put(root.v + Math.sign(acc) * root.step);
                    acc -= Math.sign(acc) * 120;
                }
            }
        }
    }
    // подпись; в фокусе — белый чип
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: lab.implicitWidth + 24
        height: lab.implicitHeight + 12
        radius: height / 2
        color: "transparent"
        border { width: 1; color: root.activeFocus ? Theme.fade(Theme.gold, 0.8) : "transparent" }
        Rectangle { // focus: a crimson capsule
            anchors { fill: parent; margins: 1 }
            radius: height / 2
            opacity: root.activeFocus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.t } }
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.darker(Theme.accent, 1.3) }
                GradientStop { position: 1; color: Theme.accent } }
        }
        Lb { id: lab; anchors.centerIn: parent; text: root.label; color: root.activeFocus ? Theme.fg : Theme.grey }
    }
}
