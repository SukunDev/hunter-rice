import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// rise · sunbreak — Quest Paused. The wallpaper sunk in midnight, the crest and the time in great Cinzel capitals, the
// day's tidings beneath; at the bottom the hunter's portrait in a brass ring and a password plate — typed characters are
// brass diamonds, checking makes them pulse, a wrong password turns the plate crimson and shakes it.
WlSessionLockSurface {
    id: root

    required property var auth // { buffer, fail, busy, leaving, submit() } from lock.qml
    property string layout: "en"

    color: Theme.bg

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var en: Qt.locale("en_US")
    readonly property var bat: UPower.displayDevice

    property real t: 0
    Behavior on t { NumberAnimation { duration: root.auth.leaving ? 450 : 1000; easing.type: Easing.OutCubic } }
    Component.onCompleted: t = Qt.binding(() => root.auth.leaving ? 0 : 1)
    property real wave: 0
    NumberAnimation on wave { running: root.auth.busy; from: 0; to: 1; duration: 700; loops: Animation.Infinite }

    Wall { anchors.fill: parent; path: Theme.wallSrc(Theme.state.wall); animate: false; bright: 0.4; opacity: root.t }
    Rectangle {
        anchors.fill: parent
        opacity: root.t
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.fade(Theme.bg, 0.5) }
            GradientStop { position: 0.55; color: Theme.fade(Theme.bg, 0.72) }
            GradientStop { position: 1; color: Theme.fade(Theme.bg, 0.92) }
        }
    }

    Stage {
        id: stage
        focus: true
        Keys.onPressed: e => {
            if (root.auth.leaving) return;
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.auth.submit();
            else if (e.key === Qt.Key_Escape) root.auth.buffer = "";
            else if (e.key === Qt.Key_Backspace) root.auth.buffer = root.auth.buffer.slice(0, -1);
            else if (e.text && e.text.charCodeAt(0) >= 32) { root.auth.buffer += e.text; root.auth.fail = false; }
            e.accepted = true;
        }

        // ---- crest, time, tidings ----
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 150 + 30 * (1 - root.t)
            opacity: root.t
            spacing: 8
            Crest { anchors.horizontalCenter: parent.horizontalCenter; size: 84 }
            Title { anchors.horizontalCenter: parent.horizontalCenter; width: 460; text: "quest paused"; kanji: "一時中断"; px: 14 }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: 10
                Num { text: Theme.hh(clock.date); font.pixelSize: 190 }
                Num { text: ":"; font.pixelSize: 190; color: Theme.accent }
                Num { text: Qt.formatTime(clock.date, "mm"); font.pixelSize: 190 }
            }
            Lb { anchors.horizontalCenter: parent.horizontalCenter; text: root.en.toString(clock.date, "dddd · d MMMM"); px: 16; color: Theme.gold }
            Lb {
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: 6
                text: [Weather.ok ? `${Math.round(Weather.now.temp)}° ${Weather.name(Weather.now.code)}` : "",
                       Media.player?.trackTitle ? `${Media.player.trackTitle} — ${Media.player.trackArtist}` : "",
                       Theme.state.unread > 0 ? `${Theme.state.unread} notifications` : ""].filter(Boolean).join("  ·  ")
                px: 11
                color: Theme.silver
            }
        }

        // ---- the hunter and the password plate ----
        Column {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 110 }
            opacity: root.t
            spacing: 16

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 104; height: 104
                Ring { anchors.fill: parent; dot: 3; f: root.t; on: Theme.gold; off: Theme.s3 }
                Art { anchors { fill: parent; margins: 12 } url: `file://${Quickshell.env("HOME")}/.face`; step: 3 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Theme.state.name || Quickshell.env("USER")
                color: Theme.fg
                font { family: Theme.dot; pixelSize: 24; weight: Font.Bold; letterSpacing: 1 }
            }

            Item {
                id: field
                anchors.horizontalCenter: parent.horizontalCenter
                width: 420
                height: 60
                Rectangle {
                    anchors.fill: parent
                    radius: 30
                    color: Theme.s1
                    border { width: 1; color: root.auth.fail ? Theme.glow : Theme.fade(Theme.gold, 0.55) }
                    Behavior on border.color { ColorAnimation { duration: 200 } }
                }
                Rectangle { anchors { fill: parent; margins: -6 } radius: 36; color: "transparent"; border { width: 5; color: Theme.fade(Theme.glow, root.auth.fail ? 0.2 : 0) } }
                Row {
                    anchors.centerIn: parent
                    spacing: 9
                    Repeater {
                        id: typed
                        model: Math.min(root.auth.buffer.length, 22)
                        Diamond {
                            required property int index
                            anchors.verticalCenter: parent.verticalCenter
                            size: 12
                            color: root.auth.fail ? Theme.glow : Theme.gold
                            opacity: root.auth.busy && Math.abs(root.wave * (typed.count + 2) - 1 - index) > 1.2 ? 0.3 : 1
                        }
                    }
                }
                Text {
                    visible: !root.auth.buffer.length
                    anchors.centerIn: parent
                    text: "enter password to resume the hunt"
                    color: Theme.mute
                    font { family: Theme.ui; pixelSize: 14 }
                }
                SequentialAnimation {
                    id: shake
                    NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: -16; duration: 50 }
                    NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: 13; duration: 70 }
                    NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: -8; duration: 60 }
                    NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: 0; duration: 60 }
                }
                Connections {
                    target: root.auth
                    function onFailChanged() { if (root.auth.fail) shake.restart(); }
                }
            }
            Lb {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.auth.busy ? "checking the seal…" : root.auth.fail ? "wrong password · try again" : "↵ unlock"
                color: root.auth.fail ? Theme.glow : Theme.grey
            }
        }

        // ---- corner: layout, network, battery ----
        Row {
            anchors { right: parent.right; top: parent.top; margins: 40 }
            opacity: root.t
            spacing: 18
            Lb { anchors.verticalCenter: parent.verticalCenter; text: root.layout; color: Theme.silver }
            Icon { anchors.verticalCenter: parent.verticalCenter; text: Networking.wifiEnabled ? "\u{F0928}" : "\u{F092E}"; font.pixelSize: 17; color: Theme.silver }
            Gauge { visible: root.bat.isLaptopBattery; anchors.verticalCenter: parent.verticalCenter; width: 58; height: 10; f: root.bat.percentage; color: root.bat.percentage < 0.15 ? Theme.accent : Theme.gold }
            Lb { visible: root.bat.isLaptopBattery; anchors.verticalCenter: parent.verticalCenter; text: Math.round(root.bat.percentage * 100); color: Theme.fg }
        }
    }
}
