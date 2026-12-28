import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// rise · sunbreak — the Hunt Calendar (暦): click the bar's clock. A brass-rimmed Elgado slab hangs just under the clock plate
// (top centre; with a left bar — beside it, centred), a "Hunt Calendar" title tab set into its top edge. Two cards, as in
// Hunter Status — "month": the month in Cinzel, today a crimson disc with a glow, weekends and other months muted; a brass bead marks a day with
// quests, a click on a day lists them below. arrows and ←→ page, clicking the month goes back to today. "focus hunt": the focus timer: a smooth ring (ice while ready, crimson while hunting), minute presets, start/pause (and space), reset.
// While it runs the Glyph edge fills the bottom strip. Esc or a click outside closes
PanelWindow {
    id: root

    property bool open: false
    function toggle() { open = !open; }
    function close() { open = false; }
    property int shift: 0 // months from now
    property var pick: new Date() // the day whose quests are listed
    signal questRequested(real due)
    onOpenChanged: if (open) { shift = 0; pick = new Date(); }

    property real t: open ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-cal"

    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property var en: Qt.locale("en_US")
    readonly property var month: new Date(clock.date.getFullYear(), clock.date.getMonth() + shift, 1)
    readonly property int lead: (month.getDay() + 6) % 7 // days of the previous month before Monday

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.35 * root.t
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Stage {
        Panel {
            id: panel
            readonly property bool atTop: Theme.state.barAt === "top"
            // top bar: the clock plate hangs to 86 px (bar is unscaled) — the tab (18 above the edge) sits just under its point.
            // Left bar: beside the bar pill (14 + 64) with a 14 gap, centred on the clock
            readonly property real off: (atTop ? 112 / Theme.s : 92) - 24 * (1 - root.t)
            x: atTop ? (parent.width - width) / 2 : off
            y: atTop ? off : (parent.height - height) / 2
            width: 480
            height: col.height + 30 + 24
            opacity: root.t
            padding: 0
            tab: "Hunt Calendar"
            tabKanji: "暦"
            glowing: Focus.running ? 0.7 : 0
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) root.close();
                else if (e.key === Qt.Key_Left) root.shift--;
                else if (e.key === Qt.Key_Right) root.shift++;
                else if (e.key === Qt.Key_Space) Focus.toggle();
                else return;
                e.accepted = true;
            }
            MouseArea { anchors.fill: parent } // a click on the panel doesn't close it

            Column {
                id: col
                x: 24
                y: 30
                width: parent.width - 48
                spacing: 14

                Card {
                    title: "month"
                    kanji: "月"
                    width: parent.width
                    Column {
                        width: parent.width
                        spacing: 10
                        Item {
                            width: parent.width
                            height: 46
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Text {
                                    text: root.en.standaloneMonthName(root.month.getMonth(), Locale.LongFormat)
                                    color: root.shift === 0 ? Theme.fg : Theme.silver
                                    font { family: Theme.dot; pixelSize: 28; weight: Font.Bold; letterSpacing: 1 }
                                }
                                Row {
                                    spacing: 6
                                    Diamond { anchors.verticalCenter: parent.verticalCenter; size: 5; color: Theme.accent }
                                    Lb { anchors.verticalCenter: parent.verticalCenter; text: root.shift === 0 ? `${root.month.getFullYear()} · this moon` : `${root.month.getFullYear()} · back to today`; px: 10; color: Theme.gold }
                                }
                                TapHandler { onTapped: { root.shift = 0; root.pick = new Date(); } }
                            }
                            Row {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 10
                                Round { icon: "\u{F0141}"; onClicked: root.shift-- }
                                Round { icon: "\u{F0142}"; onClicked: root.shift++ }
                            }
                        }
                        Grid {
                            id: grid
                            width: parent.width
                            columns: 7
                            readonly property real cw: width / 7
                            Repeater {
                                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                                Text {
                                    required property string modelData
                                    required property int index
                                    width: grid.cw
                                    height: 28
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    text: modelData
                                    font { family: Theme.mono; pixelSize: 10; weight: Font.DemiBold; letterSpacing: 1.2; capitalization: Font.AllUppercase }
                                    color: index > 4 ? Theme.fade(Theme.gold, 0.55) : Theme.gold
                                }
                            }
                            Repeater {
                                model: 42
                                Item {
                                    id: day
                                    required property int index
                                    readonly property var d: new Date(root.month.getFullYear(), root.month.getMonth(), index - root.lead + 1)
                                    readonly property bool own: d.getMonth() === root.month.getMonth()
                                    readonly property bool today: d.toDateString() === clock.date.toDateString()
                                    width: grid.cw
                                    height: 44
                                    readonly property bool picked: d.toDateString() === root.pick.toDateString()
                                    readonly property var quests: Quests.on(d)
                                    Rectangle { anchors.centerIn: parent; visible: !day.today && (day.picked || dayHov.hovered); width: 38; height: 38; radius: 19; color: Theme.fade(Theme.gold, 0.08); border { width: 1; color: Theme.fade(Theme.gold, day.picked ? 0.7 : 0.25) } }
                                    HoverHandler { id: dayHov; cursorShape: Qt.PointingHandCursor }
                                    TapHandler { onTapped: root.pick = day.d }
                                    Rectangle { // glow
                                        anchors.centerIn: parent
                                        visible: day.today
                                        width: 46; height: 46; radius: 23
                                        color: "transparent"
                                        border { width: 4; color: Theme.fade(Theme.glow, 0.2) }
                                    }
                                    Rectangle {
                                        anchors.centerIn: parent
                                        visible: day.today
                                        width: 38; height: 38; radius: 19
                                        gradient: Gradient {
                                            GradientStop { position: 0; color: Theme.accent }
                                            GradientStop { position: 1; color: Qt.darker(Theme.accent, 1.3) }
                                        }
                                        border { width: 1; color: Theme.fade(Theme.gold, 0.7) }
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        text: day.d.getDate()
                                        font { family: Theme.dot; pixelSize: 15; weight: day.today ? Font.Bold : Font.Normal }
                                        color: day.today ? Theme.fg : !day.own ? Theme.fade(Theme.mute, 0.7) : day.index % 7 > 4 ? Theme.silver : Theme.fg
                                        opacity: day.today || !day.own || day.index % 7 <= 4 ? 1 : 0.7
                                    }
                                    Diamond { visible: day.quests.length > 0; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 } size: 6; color: day.quests.some(q => Quests.late(q) && q.due <= day.d.getTime() + 86399999 && q.due >= day.d.getTime()) ? Theme.glow : Theme.hilite; opacity: day.own ? 1 : 0.4 }
                                }
                            }
                        }
                    }
                }

                Card {
                    id: dayCard
                    readonly property var quests: Quests.on(root.pick)
                    title: root.pick.toDateString() === clock.date.toDateString() ? "quests today" : `quests · ${root.en.dayName(root.pick.getDay(), Locale.ShortFormat)} ${root.pick.getDate()} ${root.en.standaloneMonthName(root.pick.getMonth(), Locale.ShortFormat)}`
                    kanji: "依頼"
                    width: parent.width
                    Column {
                        width: parent.width
                        spacing: 6
                        Repeater {
                            model: dayCard.quests.slice(0, 3)
                            Item {
                                id: dq
                                required property var modelData
                                width: parent.width
                                height: 22
                                Diamond { x: 2; anchors.verticalCenter: parent.verticalCenter; size: 6; color: Quests.late(dq.modelData) ? Theme.glow : Theme.hilite }
                                Text { anchors { left: parent.left; leftMargin: 18; right: dw.left; rightMargin: 10; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; textFormat: Text.PlainText; text: dq.modelData.text; color: Theme.fg; font { family: Theme.ui; pixelSize: 14; weight: Font.Medium } }
                                Lb { id: dw; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: (dq.modelData.every ? "↻ " : "") + (dq.modelData.timed ? Qt.formatTime(new Date(dq.modelData.due), "hh:mm") : ""); px: 10 }
                            }
                        }
                        Item {
                            width: parent.width
                            height: 22
                            Lb { anchors.verticalCenter: parent.verticalCenter; text: dayCard.quests.length > 3 ? `${dayCard.quests.length - 3} more in the quest log` : dayCard.quests.length ? "" : "nothing posted"; px: 10; color: Theme.mute }
                            Lb {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                visible: root.pick.getTime() > clock.date.getTime() - 86400000
                                text: "+ post a quest"
                                px: 10
                                color: postHov.hovered ? Theme.glow : Theme.gold
                                HoverHandler { id: postHov; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: { const d = new Date(root.pick); d.setHours(0, 0, 0, 0); root.close(); root.questRequested(d.getTime()); } }
                            }
                        }
                    }
                }

                Card {
                    title: "focus hunt"
                    kanji: "刻"
                    width: parent.width
                    Row {
                        spacing: 22
                        Item {
                            width: 160
                            height: 160
                            Rectangle { // brass bezel
                                anchors { fill: parent; margins: -4 }
                                radius: width / 2
                                color: Theme.fade(Theme.bg, 0.5)
                                border { width: 1; color: Theme.fade(Theme.gold, 0.35) }
                            }
                            Rectangle {
                                anchors { fill: parent; margins: 16 }
                                radius: width / 2
                                color: "transparent"
                                border { width: 1; color: Theme.fade(Theme.gold, 0.14) }
                            }
                            Ring {
                                anchors { fill: parent; margins: 4 }
                                dot: 6
                                f: Focus.f
                                on: Focus.running ? Theme.accent : Theme.teal
                                off: Theme.fade(Theme.gold, 0.16)
                            }
                            Column {
                                anchors.centerIn: parent
                                spacing: 6
                                Num { anchors.horizontalCenter: parent.horizontalCenter; text: Focus.mmss(Focus.left); font.pixelSize: 32; font.weight: Font.DemiBold }
                                Lb {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: Focus.running ? "hunting" : Focus.paused ? "paused" : "ready"
                                    color: Focus.running ? Theme.glow : Focus.paused ? Theme.gold : Theme.grey
                                    px: 10
                                }
                            }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 14
                            Lb { text: "minutes"; px: 10; color: Theme.gold }
                            Row {
                                spacing: 7
                                Repeater {
                                    model: [15, 25, 45, 60]
                                    Rectangle {
                                        id: chip
                                        required property int modelData
                                        readonly property bool on: Focus.minutes === modelData
                                        width: 46
                                        height: 46
                                        radius: 23
                                        color: chipHov.hovered ? Theme.s3 : Theme.s2
                                        border { width: 1; color: Theme.fade(Theme.gold, chip.on ? 0.8 : 0.2) }
                                        Rectangle {
                                            anchors { fill: parent; margins: 1 }
                                            radius: width / 2
                                            opacity: chip.on ? 1 : 0
                                            Behavior on opacity { NumberAnimation { duration: Theme.t } }
                                            gradient: Gradient {
                                                GradientStop { position: 0; color: Theme.accent }
                                                GradientStop { position: 1; color: Qt.darker(Theme.accent, 1.3) }
                                            }
                                        }
                                        Text { anchors.centerIn: parent; text: chip.modelData; font { family: Theme.dot; pixelSize: 14; weight: Font.DemiBold } color: chip.on ? Theme.fg : Theme.silver }
                                        HoverHandler { id: chipHov; cursorShape: Qt.PointingHandCursor }
                                        TapHandler { onTapped: Focus.set(chip.modelData) }
                                    }
                                }
                            }
                            Row {
                                spacing: 10
                                Rectangle {
                                    id: go
                                    width: 152
                                    height: 46
                                    radius: Theme.corner(23)
                                    color: Theme.s2
                                    border { width: 1; color: Theme.fade(Theme.gold, Focus.running ? 0.3 : 0.75) }
                                    Rectangle {
                                        anchors { fill: parent; margins: 1 }
                                        radius: parent.radius
                                        opacity: Focus.running ? 0 : 1
                                        Behavior on opacity { NumberAnimation { duration: Theme.t } }
                                        gradient: Gradient { orientation: Gradient.Horizontal
                                            GradientStop { position: 0; color: Qt.darker(Theme.accent, 1.3) }
                                            GradientStop { position: 1; color: Theme.accent } }
                                    }
                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 8
                                        Icon { anchors.verticalCenter: parent.verticalCenter; text: Focus.running ? "\u{F03E4}" : "\u{F040A}"; color: Focus.running ? Theme.gold : Theme.fg }
                                        Lb {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: Focus.running ? "pause" : Focus.paused ? "resume" : "start"
                                            color: Theme.fg
                                        }
                                    }
                                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                                    TapHandler { onTapped: Focus.toggle() }
                                }
                                Round { icon: "\u{F0450}"; opacity: Focus.running || Focus.paused ? 1 : 0.4; onClicked: Focus.reset() }
                            }
                        }
                    }
                }
            }
        }
    }

    // round brass-rimmed button
    component Round: Rectangle {
        property string icon
        signal clicked
        width: 44
        height: 44
        radius: 22
        color: rh.hovered ? Theme.s3 : Theme.s2
        border { width: 1; color: Theme.fade(Theme.gold, 0.4) }
        Icon { anchors.centerIn: parent; text: parent.icon; color: Theme.gold; font.pixelSize: 18 }
        HoverHandler { id: rh; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: parent.clicked() }
    }
}
