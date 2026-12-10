import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// rise · sunbreak — Camp (Super+Esc): five Elgado cards, each with its seal kanji over a brushed ensō (decoration) and
// an English name. ←→ choose, ↵ act. Log out / reboot / shut down ask twice, like "Abandon quest?". Esc — back to the hunt.
PanelWindow {
    id: root

    property int sel: 0
    property bool confirming: false
    readonly property string rice: Quickshell.env("HOME") + "/.config/quickshell/rice/rice"
    readonly property var items: [
        { k: "封", name: "Lock", line: "Seal the gate", ask: false, run: () => Quickshell.execDetached([rice, "lock"]) },
        { k: "眠", name: "Sleep", line: "Rest at camp", ask: false, run: () => Quickshell.execDetached(["systemctl", "suspend"]) },
        { k: "帰", name: "Log out", line: "Return to the outpost", ask: true, run: () => Hyprland.dispatch("hl.dsp.exit()") },
        { k: "巡", name: "Reboot", line: "Begin the hunt anew", ask: true, run: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        { k: "終", name: "Shut down", line: "The hunt is over", ask: true, run: () => Quickshell.execDetached(["systemctl", "poweroff"]) }
    ]

    function open() { sel = 0; confirming = false; SysStats.sample(); visible = true; keys.forceActiveFocus(); }
    function close() { visible = false; }
    function pick(i) {
        if (i !== sel) { sel = i; return; }
        const it = items[i];
        if (it.ask && !confirming) { confirming = true; return; }
        close();
        it.run();
    }
    onSelChanged: confirming = false

    property real t: visible ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    visible: false
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-power"

    Rectangle {
        anchors.fill: parent
        color: Theme.fade(Theme.bg, 0.9)
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            const n = root.items.length;
            if (e.key === Qt.Key_Left || e.key === Qt.Key_H || e.key === Qt.Key_Backtab || e.key === Qt.Key_Up) root.sel = (root.sel + n - 1) % n;
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_L || e.key === Qt.Key_Tab || e.key === Qt.Key_Down) root.sel = (root.sel + 1) % n;
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.pick(root.sel);
            else if (e.key === Qt.Key_Escape) { if (root.confirming) root.confirming = false; else root.close(); }
            else return;
            e.accepted = true;
        }
    }

    Stage {
        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 20 * (1 - root.t)
            opacity: root.t
            spacing: 48

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10
                Crest { anchors.horizontalCenter: parent.horizontalCenter; size: 74 }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Camp"
                    color: Theme.fg
                    font { family: Theme.dot; pixelSize: 54; weight: Font.Bold; letterSpacing: 4 }
                }
                Title {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 420
                    text: `hunt time ${Math.floor(SysStats.uptime / 3600)}:${String(Math.floor(SysStats.uptime / 60) % 60).padStart(2, "0")} · ${Hyprland.toplevels.values.length} windows`
                    px: 11
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 26
                Repeater {
                    model: root.items
                    Item {
                        id: card
                        required property var modelData
                        required property int index
                        readonly property bool on: root.sel === index
                        readonly property bool asking: on && root.confirming
                        width: 200
                        height: 290
                        scale: on ? 1.05 : 1
                        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

                        Panel {
                            anchors.fill: parent
                            padding: 0
                            fill: card.on ? Theme.s2 : Theme.s1
                            ornate: card.on
                            glowing: card.asking ? 1 : 0
                            opacity: card.on ? 1 : 0.8
                        }
                        Brush {
                            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 38 }
                            width: 136; height: 136
                            variant: 1
                            color: card.asking ? Theme.glow : Theme.accent
                            opacity: card.on ? 1 : 0
                            rotation: card.index * 53
                            Behavior on opacity { NumberAnimation { duration: 220 } }
                        }
                        Text {
                            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 46 }
                            text: card.modelData.k
                            color: card.on ? Theme.fg : Theme.mute
                            font { family: Theme.brush; pixelSize: 86 }
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                        Column {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 30 }
                            spacing: 6
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: card.asking ? "Are you sure?" : card.modelData.name
                                color: card.asking ? Theme.glow : card.on ? Theme.gold : Theme.grey
                                font { family: Theme.dot; pixelSize: 20; weight: Font.Bold; letterSpacing: 1 }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: card.asking ? "press ↵ again" : card.modelData.line
                                color: card.on ? Theme.fade(Theme.fg, 0.75) : Theme.mute
                                font { family: Theme.ui; pixelSize: 13 }
                            }
                        }
                        HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered && root.sel !== card.index) root.sel = card.index }
                        TapHandler { onTapped: root.pick(card.index) }
                    }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 34
                Lb { text: "← → choose" }
                Lb { text: "↵ confirm" }
                Lb { text: "esc back to the hunt" }
            }
        }
    }
}
