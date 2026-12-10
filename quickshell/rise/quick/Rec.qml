import QtQuick
import qs
import qs.components

// настройки записи под плитками (правый клик по record): область, звук, fps, качество, курсор.
// Живут в Theme.state, их же берёт запись из скриншотилки (Sys.recArgs)
Rectangle {
    id: root
    signal touched // любой клик внутри — панель приколота
    signal start

    readonly property var st: Theme.state

    height: list.height + 32
    radius: Theme.corner(30)
    // rise · sunbreak: a sunken tray like the Picker; the picked chip is a crimson capsule
    color: Theme.fade(Theme.bg, 0.45)
    border { width: 1; color: Theme.fade(Theme.gold, 0.18) }

    Column {
        id: list
        x: 16
        y: 16
        width: parent.width - 32
        spacing: 8

        Row {
            x: 4
            spacing: 8
            Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: Theme.gold }
            Lb { anchors.verticalCenter: parent.verticalCenter; text: "recording · ~/videos"; px: 11; color: Theme.gold }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "録"; color: Theme.fade(Theme.fg, 0.4); font { family: Theme.brush; pixelSize: 14 } }
        }

        Choice { label: "area"; opts: ["screen", "region"]; cur: root.st.recArea; onPicked: i => root.st.recArea = i }
        Choice { label: "audio"; opts: ["off", "sys", "mic", "both"]; cur: root.st.recAudio; onPicked: i => root.st.recAudio = i }
        Choice { label: "fps"; opts: Sys.recFps; cur: Math.max(0, Sys.recFps.indexOf(root.st.recFps)); onPicked: i => root.st.recFps = Sys.recFps[i] }
        Choice { label: "quality"; opts: ["med", "high", "max", "ultra"]; cur: root.st.recQuality; onPicked: i => root.st.recQuality = i }
        Choice { label: "cursor"; opts: ["on", "off"]; cur: root.st.recCursor ? 0 : 1; onPicked: i => root.st.recCursor = i === 0 }

        // старт/стоп; идёт запись — красная точка, единственное красное на панели
        Rectangle {
            width: list.width
            height: 54
            radius: Theme.corner(27)
            color: Theme.s2
            border { width: 1; color: Theme.fade(Theme.gold, Sys.rec ? 0.3 : 0.75) }
            Rectangle {
                anchors { fill: parent; margins: 1 }
                radius: parent.radius
                visible: !Sys.rec
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.darker(Theme.accent, 1.3) }
                    GradientStop { position: 1; color: Theme.accent } }
            }
            Row {
                anchors.centerIn: parent
                spacing: 10
                Rectangle {
                    visible: Sys.rec
                    anchors.verticalCenter: parent.verticalCenter
                    width: 10; height: 10; radius: 5
                    color: Theme.glow
                    SequentialAnimation on opacity {
                        running: Sys.rec
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.3; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
                    }
                }
                Icon { visible: !Sys.rec; anchors.verticalCenter: parent.verticalCenter; text: "\u{F044A}"; font.pixelSize: 17; color: Theme.fg }
                Lb { anchors.verticalCenter: parent.verticalCenter; text: Sys.rec ? "stop recording" : "start recording"; color: Theme.fg }
            }
            TapHandler { onTapped: root.start() }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
    }

    // ряд выбора: метка слева, белая заливка переезжает к выбранной клетке — как режим питания
    component Choice: Item {
        id: ch
        property string label
        property var opts: []
        property int cur
        signal picked(int i)
        width: list.width
        height: 44
        Lb { x: 4; anchors.verticalCenter: parent.verticalCenter; text: ch.label; px: 10; color: Theme.silver }
        Rectangle {
            id: track
            x: 96
            width: parent.width - x
            height: parent.height
            radius: height / 2
            color: Theme.s2
            border { width: 1; color: Theme.fade(Theme.gold, 0.2) }
            readonly property real cell: (width - 8) / ch.opts.length
            Rectangle {
                x: 4 + track.cell * ch.cur
                y: 4
                width: track.cell
                height: parent.height - 8
                radius: height / 2
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.darker(Theme.accent, 1.3) }
                    GradientStop { position: 1; color: Theme.accent } }
                Behavior on x { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
            }
            Repeater {
                model: ch.opts
                Item {
                    id: cell
                    required property int index
                    required property var modelData
                    x: 4 + track.cell * index
                    width: track.cell
                    height: track.height
                    Lb { anchors.centerIn: parent; px: 10; text: cell.modelData; color: ch.cur === cell.index ? Theme.fg : Theme.grey }
                    TapHandler { onTapped: { root.touched(); ch.picked(cell.index); } }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }
        }
    }
}
