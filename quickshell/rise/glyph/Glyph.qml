import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs
import qs.components

// Glyph: края экрана как светодиоды на спинке, вместо OSD и попапов посреди экрана.
// Сверху — вспышка на уведомление (у критических красная) и «остров» с ним, справа — громкость/яркость снизу вверх,
// снизу — прогресс долгих задач (уведомления с hint value) или фокус-таймера (Focus). Гаснут через 3 с
Scope {
    id: root

    // ---- справа: громкость и яркость ----
    property string kind: "vol"
    property real value: 0
    property bool armed: false // первые значения при старте не показываем
    Timer { running: true; interval: 1500; onTriggered: root.armed = true }
    function level(k, v) {
        if (!armed || !Theme.state.edges) return;
        kind = k;
        value = v;
        side.shown = true;
        sideT.restart();
    }
    Connections {
        target: Sys.sink?.audio ?? null
        function onVolumeChanged() { root.level("vol", Sys.muted ? 0 : Sys.vol); }
        function onMutedChanged() { root.level("vol", Sys.muted ? 0 : Sys.vol); }
    }
    Connections {
        target: Sys
        function onBriChanged() { root.level("bri", Sys.bri); }
    }
    Timer { id: sideT; interval: 3000; onTriggered: side.shown = false }

    // ---- сверху: новое уведомление — вспышка полосы и плашка в стопку острова ----
    property var note: null // последнее, для вспышки
    // стопка: снимки полей (уведомление могут закрыть, пока плашка уходит — объекта уже не будет), сам объект — в refs ради действия
    ListModel { id: stack }
    property var refs: ({})
    property int seq: 0
    readonly property int most: 4
    // плашка в стопку: c — { app, summary, body, icon (тема иконок), glyph (nerd font), crit }; ref — уведомление, ради действия
    function push(c, ref) {
        root.note = { urgency: c.crit ? NotificationUrgency.Critical : NotificationUrgency.Normal };
        noteT.restart();
        const key = String(++root.seq);
        if (ref) root.refs[key] = ref;
        stack.insert(0, Object.assign({ key, app: "", summary: "", body: "", icon: "", glyph: "", crit: false, leaving: false }, c));
        // больше most — старейшая из живых уходит
        let live = 0;
        for (let i = 0; i < stack.count; i++) if (!stack.get(i).leaving && ++live > root.most && stack.get(i).key !== island.replyKey) stack.setProperty(i, "leaving", true);
    }
    Connections {
        target: Notes
        function onArrived(n) {
            root.push({ app: n.appName || "app", summary: n.summary ?? "", body: n.body ?? "", icon: n.appIcon ?? "",
                        crit: n.urgency === NotificationUrgency.Critical }, n);
        }
    }

    Connections {
        target: Notes
        function onCaughtUp(n) { root.push({ app: "hunt over", summary: `${n} notification${n === 1 ? "" : "s"} while you played`, body: "in Hunter's Kit", glyph: "\u{F0297}" }); }
    }

    // ---- питание: зарядку включили/выдернули, зарядилась, садится (30% — предупредить, 15% — красным; подняты, т.к. батарея изношена). Плашкой в остров,
    // мимо истории уведомлений. armed — не на старте ----
    readonly property var bat: UPower.displayDevice
    readonly property int pct: Math.round((bat?.percentage ?? 0) * 100)
    property int warned: 100
    function hm(s) { const m = Math.round(s / 60); return m >= 60 ? `${Math.floor(m / 60)} h ${m % 60} m` : `${m} m`; }
    function power(summary, glyph, crit, time) {
        if (root.armed && root.bat?.isLaptopBattery) root.push({ app: "power", summary, body: `${root.pct}%` + (time ? ` · ${time}` : ""), glyph, crit: !!crit });
    }
    Connections {
        target: UPower
        function onOnBatteryChanged() {
            root.warned = 100;
            if (UPower.onBattery) root.power("On battery", "\u{F0079}", false, root.bat.timeToEmpty ? `${root.hm(root.bat.timeToEmpty)} left` : "");
            else root.power("Charging", "\u{F0084}", false, root.bat.timeToFull ? `full in ${root.hm(root.bat.timeToFull)}` : "");
        }
    }
    Connections {
        target: root.bat
        function onStateChanged() { if (root.bat.state === UPowerDeviceState.FullyCharged && !UPower.onBattery) root.power("Fully charged", "\u{F0079}"); }
        function onPercentageChanged() {
            if (!UPower.onBattery) return;
            if (root.pct <= 15 && root.warned > 15) { root.warned = 15; root.power("Battery critical", "\u{F0083}", true, "plug in now"); }
            else if (root.pct <= 30 && root.warned > 30) { root.warned = 30; root.power("Battery low", "\u{F0083}", false, "plug in soon"); }
        }
    }
    function dismiss(key) { for (let i = 0; i < stack.count; i++) if (stack.get(i).key === key) return stack.setProperty(i, "leaving", true); }
    function forget(key) {
        delete refs[key];
        for (let i = 0; i < stack.count; i++) if (stack.get(i).key === key) return stack.remove(i);
    }
    Timer { id: noteT; interval: 3000; onTriggered: root.note = null }
    readonly property bool crit: note?.urgency === NotificationUrgency.Critical


    // ---- rise · sunbreak: Quest Update — toasts top-right under the bar, sliding in from the right ----
    PanelWindow {
        visible: stack.count > 0
        anchors { top: true; right: true }
        margins { top: 8; right: 16 }
        implicitWidth: 440
        implicitHeight: root.most * 150 + 20
        exclusionMode: ExclusionMode.Normal
        color: "transparent"
        mask: Region { item: col }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "rise-island"
        // the keyboard only while a reply is being written
        property string replyKey: ""
        WlrLayershell.keyboardFocus: replyKey ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        id: island

        Column {
            id: col
            width: 440
            spacing: 0
            HoverHandler { id: hov }

            Repeater {
                model: stack
                Item {
                    id: c
                    required property int index
                    required property string key
                    required property string app
                    required property string summary
                    required property string body
                    required property string icon
                    required property string glyph
                    required property bool crit
                    required property bool leaving

                    property real p: 0
                    Component.onCompleted: p = Qt.binding(() => leaving ? 0 : 1)
                    Behavior on p { NumberAnimation { duration: c.leaving ? 380 : 620; easing.type: Easing.BezierSpline; easing.bezierCurve: c.leaving ? Theme.calm : Theme.glide } }
                    onPChanged: if (leaving && p <= 0) Qt.callLater(root.forget, key)
                    readonly property real full: Math.max(96, txt.implicitHeight + 44)

                    width: 440
                    height: (full + 12) * Math.min(1, p * 1.4)
                    clip: false
                    Timer { running: !c.leaving && !hov.hovered && !c.crit && !acts.replying; interval: 5000; onTriggered: root.dismiss(c.key) }

                    Panel {
                        width: 440
                        height: c.full
                        x: 60 * (1 - c.p)
                        opacity: c.p
                        padding: 0
                        glowing: c.crit ? 1 : 0
                        ornate: true

                        Item {
                            id: ic
                            x: 20
                            anchors.verticalCenter: parent.verticalCenter
                            width: 52; height: 52
                            // the icon in a square qurio frame, as in the Sunbreak unlock notices
                            Rectangle { anchors.fill: parent; radius: 4; color: Theme.light ? Theme.s2 : Qt.rgba(0.06, 0.06, 0.08, 0.9); border { width: 2; color: c.crit ? Theme.glow : Theme.accent } }
                            Rectangle { anchors { fill: parent; margins: 4 } radius: 2; color: "transparent"; border { width: 1; color: Theme.fade(Theme.accent, 0.4) } }
                            Icon { anchors.centerIn: parent; visible: !img.visible; text: c.glyph || "\u{F009A}"; font.pixelSize: 22; color: c.crit ? Theme.glow : Theme.gold }
                            Image {
                                id: img
                                anchors.centerIn: parent
                                width: 28; height: 28
                                visible: status === Image.Ready
                                source: c.icon ? Quickshell.iconPath(c.icon, true) : ""
                                sourceSize: Qt.size(28, 28)
                            }
                        }
                        Column {
                            id: txt
                            anchors { left: ic.right; leftMargin: 16; right: arrow.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            spacing: 3
                            Row {
                                spacing: 7
                                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 7; color: Theme.hilite }
                                Lb { text: (c.crit ? "urgent quest · " : "quest update · ") + c.app; px: 10; color: c.crit ? Theme.glow : Theme.hilite }
                            }
                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: c.summary
                                font { family: Theme.ui; pixelSize: 16; weight: Font.Bold }
                                color: Theme.fg
                            }
                            Text {
                                width: parent.width
                                visible: !!c.body
                                elide: Text.ElideRight
                                maximumLineCount: 2
                                wrapMode: Text.Wrap
                                textFormat: Text.PlainText
                                text: c.body
                                font { family: Theme.ui; pixelSize: 13 }
                                color: Theme.grey
                            }
                            NoteActions {
                                id: acts
                                width: parent.width
                                topPadding: 5
                                n: root.refs[c.key] ?? null
                                onReplyingChanged: island.replyKey = replying ? c.key : island.replyKey === c.key ? "" : island.replyKey
                                onUsed: root.dismiss(c.key)
                                Component.onDestruction: if (island.replyKey === c.key) island.replyKey = ""
                            }
                        }
                        Text { // the gold ▷ of the in-game notices
                            id: arrow
                            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                            text: "▶"
                            color: Theme.gold
                            font.pixelSize: 12
                        }
                        TapHandler {
                            onTapped: {
                                root.refs[c.key]?.actions?.find(a => a.identifier === "default")?.invoke();
                                root.dismiss(c.key);
                            }
                        }
                        TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.dismiss(c.key) }
                    }
                }
            }
        }
    }

    // ---- volume / brightness: a small Elgado plate at the bottom centre with an ice (volume) or brass (light) gauge ----
    property bool levelShown: false
    Connections { target: side; function onShownChanged() { root.levelShown = side.shown; } }
    QtObject { id: side; property bool shown: false }
    PanelWindow {
        id: osd
        property real t: root.levelShown ? 1 : 0
        Behavior on t { NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        visible: t > 0
        anchors.bottom: true
        margins.bottom: 60
        implicitWidth: 460
        implicitHeight: 92
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "rise-edge"
        Panel {
            anchors.fill: parent
            anchors.topMargin: 20 * (1 - osd.t)
            opacity: osd.t
            padding: 0
            Row {
                anchors.centerIn: parent
                spacing: 18
                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.kind === "bri" ? "\u{F00E0}" : Sys.muted ? "\u{F075F}" : "\u{F057E}"
                    font.pixelSize: 24
                    color: root.kind === "bri" ? Theme.gold : Theme.teal
                }
                Gauge { anchors.verticalCenter: parent.verticalCenter; width: 280; height: 14; f: root.value; color: root.kind === "bri" ? Theme.gold : Theme.teal }
                Num { anchors.verticalCenter: parent.verticalCenter; width: 50; horizontalAlignment: Text.AlignRight; text: Math.round(root.value * 100); font.pixelSize: 26 }
            }
        }
    }

    // ---- task progress / focus timer: a quest-progress plate at the bottom ----
    readonly property var task: Notes.task
    readonly property real progress: task ? Math.max(0, Math.min(100, task.hints.value ?? 0)) / 100 : Focus.f
    Connections {
        target: Focus
        function onDone() { root.push({ app: "focus", summary: "Focus done", body: `${Focus.minutes} min`, glyph: "\u{F13AB}" }); }
    }
    PanelWindow {
        visible: (!!root.task || Focus.running) && Theme.state.edges && !root.levelShown
        anchors.bottom: true
        margins.bottom: 60
        implicitWidth: 640
        implicitHeight: 92
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "rise-edge"
        Panel {
            anchors.fill: parent
            padding: 0
            Row {
                anchors.centerIn: parent
                spacing: 16
                Icon { anchors.verticalCenter: parent.verticalCenter; text: root.task ? "\u{F01DA}" : "\u{F13AB}"; font.pixelSize: 22; color: Theme.gold }
                Lb { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 160); elide: Text.ElideRight; text: root.task?.summary ?? "focus"; color: Theme.fg }
                Gauge { anchors.verticalCenter: parent.verticalCenter; width: 260; height: 12; f: root.progress; color: Theme.accent }
                Num { anchors.verticalCenter: parent.verticalCenter; text: Math.round(root.progress * 100) + "%"; font.pixelSize: 24 }
            }
        }
    }
}
