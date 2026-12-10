import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs
import qs.components

// Quest paused: the wallpaper sunk in ink and blurred, a brush clock in the middle, the hunter's seal above it.
// Typed characters appear as gold diamonds on an ink line; checking — they pulse; wrong — the line turns red and shakes.
WlSessionLockSurface {
    id: root

    required property var auth // { buffer, fail, busy, leaving, submit() } from lock.qml
    property string layout: "en"

    color: Theme.bg

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var bat: UPower.displayDevice

    // entrance 0→1; on success fade out faster, lock.qml then lifts the lock
    property real t: 0
    Behavior on t { NumberAnimation { duration: root.auth.leaving ? 420 : 900; easing.type: Easing.OutCubic } }
    Component.onCompleted: t = Qt.binding(() => root.auth.leaving ? 0 : 1)
    property real wave: 0
    NumberAnimation on wave { running: root.auth.busy; from: 0; to: 1; duration: 700; loops: Animation.Infinite }

    Image {
        id: wall
        anchors.fill: parent
        source: Theme.url(Theme.wall)
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.width, root.height)
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        blurEnabled: true
        blur: 0.7
        blurMax: 48
        brightness: -0.35
        saturation: -0.2
        opacity: 0.4 + 0.6 * root.t
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.fade(Theme.bg, 0.2) }
            GradientStop { position: 0.55; color: Theme.fade(Theme.bg, 0.45) }
            GradientStop { position: 1; color: Theme.fade(Theme.bg, 0.85) }
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (root.auth.leaving) return;
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.auth.submit();
            else if (e.key === Qt.Key_Escape) root.auth.buffer = "";
            else if (e.key === Qt.Key_Backspace) root.auth.buffer = root.auth.buffer.slice(0, -1);
            else if (e.text && e.text.charCodeAt(0) >= 32) { root.auth.buffer += e.text; root.auth.fail = false; }
            e.accepted = true;
        }
    }

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -40 + (1 - root.t) * 30
        opacity: root.t
        spacing: 6

        Hanko { anchors.horizontalCenter: parent.horizontalCenter; size: 64; glyph: "狩" }
        Item { width: 1; height: 8 }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "QUEST PAUSED · 一時中断"
            color: Theme.gold
            font { family: Theme.title; pixelSize: 16; letterSpacing: 3 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Theme.hhmm(clock.date)
            color: Theme.fg
            font { family: Theme.brush; pixelSize: 168 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Theme.jpDate(clock.date)
            color: Theme.grey
            font { family: Theme.serif; pixelSize: 20; weight: Font.Bold; letterSpacing: 2 }
        }
    }

    // ---- password ----
    Column {
        id: pass
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 150 }
        opacity: root.t
        spacing: 14

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Quickshell.env("USER")
            color: Theme.fg
            font { family: Theme.serif; pixelSize: 18; weight: Font.Bold; letterSpacing: 1 }
        }

        Item {
            id: field
            anchors.horizontalCenter: parent.horizontalCenter
            width: 380
            height: 40
            Row {
                anchors.centerIn: parent
                spacing: 8
                Repeater {
                    id: typed
                    model: Math.min(root.auth.buffer.length, 22)
                    Diamond {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        size: 11
                        color: root.auth.fail ? Theme.red : Theme.gold
                        opacity: root.auth.busy && Math.abs(root.wave * (typed.count + 2) - 1 - index) > 1.2 ? 0.3 : 1
                    }
                }
            }
            Text {
                visible: !root.auth.buffer.length
                anchors.centerIn: parent
                text: "type your password to resume the hunt"
                color: Theme.mute
                font { family: Theme.serif; pixelSize: 13; italic: true }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: root.auth.fail ? Theme.red : Theme.goldDim }
            Diamond { anchors { horizontalCenter: parent.left; verticalCenter: parent.bottom } size: 7; color: Theme.gold }
            Diamond { anchors { horizontalCenter: parent.right; verticalCenter: parent.bottom } size: 7; color: Theme.gold }

            SequentialAnimation {
                id: shake
                NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: -14; duration: 50 }
                NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: 12; duration: 70 }
                NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: -8; duration: 60 }
                NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: 0; duration: 60 }
            }
            Connections {
                target: root.auth
                function onFailChanged() { if (root.auth.fail) shake.restart(); }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.auth.busy ? "checking the seal…" : root.auth.fail ? "wrong password · the gate stays shut" : "↵ to unlock"
            color: root.auth.fail ? Theme.red : Theme.grey
            font { family: Theme.serif; pixelSize: 12; letterSpacing: 1 }
        }
    }

    // ---- corners: keyboard layout, battery ----
    Row {
        anchors { left: parent.left; bottom: parent.bottom; margins: 36 }
        spacing: 8
        opacity: root.t
        Text { text: "󰌌"; color: Theme.gold; font { family: Theme.nf; pixelSize: 15 } }
        Text { text: root.layout.toUpperCase(); color: Theme.grey; font { family: Theme.title; pixelSize: 14 } }
    }
    Row {
        visible: root.bat?.isLaptopBattery ?? false
        anchors { right: parent.right; bottom: parent.bottom; margins: 36 }
        spacing: 8
        opacity: root.t
        Text { text: root.bat?.state === UPowerDeviceState.Charging ? "󱐋" : "󰁹"; color: Theme.gold; font { family: Theme.nf; pixelSize: 15 } }
        Text { text: Math.round((root.bat?.percentage ?? 0) * 100) + "%"; color: Theme.grey; font { family: Theme.title; pixelSize: 14 } }
    }
}
