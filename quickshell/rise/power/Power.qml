import QtQuick
import Quickshell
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
        { k: "帰", name: "Log out", line: "Return to the outpost", ask: true, run: () => Wm.exit() },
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
            spacing: 30

            Panel {
                id: camp
                anchors.horizontalCenter: parent.horizontalCenter
                width: tiles.width + 48
                height: 30 + hunt.height + 14 + tiles.height + 24
                tab: "Camp"
                tabKanji: "野営"
                padding: 0

                // hunt time: Anomaly-Research rows — "◆ Hunt time · uptime ........ 3:21"
                Card {
                    id: hunt
                    x: 24; y: 30
                    width: tiles.width
                    height: 84
                    title: "expedition"
                    kanji: "狩猟"
                    Row {
                        width: parent.width
                        spacing: 28
                        Repeater {
                            model: [
                                ["hunt time", "uptime", `${Math.floor(SysStats.uptime / 3600)}:${String(Math.floor(SysStats.uptime / 60) % 60).padStart(2, "0")}`],
                                ["open hunts", "windows", String(Wm.windows.length)],
                                ["hunter", "name", Theme.state.name || Quickshell.env("USER") || "hunter"]
                            ]
                            Item {
                                required property var modelData
                                width: (parent.width - 2 * 28) / 3
                                height: 18
                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 6
                                    Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: Theme.fg }
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.modelData[0]; color: Theme.fg; font { family: Theme.ui; pixelSize: 13; weight: Font.Bold; capitalization: Font.Capitalize } }
                                    Lb { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.modelData[1]; px: 8 }
                                }
                                Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: parent.modelData[2]; color: Theme.hilite; font { family: Theme.ui; pixelSize: 13; weight: Font.Bold } }
                            }
                        }
                    }
                }

                Row {
                    id: tiles
                    x: 24
                    y: hunt.y + hunt.height + 14
                    spacing: 14
                    Repeater {
                        model: root.items
                        Item {
                            id: card
                            // text on the lit card: cream over the crimson in the light theme (dark ink would sink into it)
                            readonly property color ink: Theme.light ? Theme.accentText : Theme.fg
                            required property var modelData
                            required property int index
                            readonly property bool on: root.sel === index
                            readonly property bool asking: on && root.confirming
                            width: 196
                            height: 280
                            scale: on ? 1.03 : 1
                            Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

                            // a section card; the chosen one crimson with a brass rim
                            Rectangle {
                                anchors.fill: parent
                                radius: 6
                                color: Theme.light ? Theme.fade(Theme.s2, 0.7) : Qt.rgba(1, 1, 1, 0.025)
                                border { width: 1; color: card.on ? Theme.fade(Theme.gold, 0.85) : Theme.fade(Theme.silver, 0.14) }
                                Rectangle {
                                    anchors { fill: parent; margins: 1 }
                                    radius: 5
                                    opacity: card.on ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: 180 } }
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: Theme.fade(card.asking ? Theme.glow : Theme.accent, Theme.light ? 0.94 : 0.55) }
                                        GradientStop { position: 1; color: Theme.fade(Qt.darker(card.asking ? Theme.glow : Theme.accent, 1.6), Theme.light ? 0.94 : 0.55) }
                                    }
                                }
                            }
                            Rectangle { // aura while it asks twice
                                visible: card.asking
                                anchors { fill: parent; margins: -6 }
                                radius: 10
                                color: "transparent"
                                border { width: 5; color: Theme.fade(Theme.glow, 0.18) }
                            }
                            Title {
                                x: 14; y: 12
                                width: parent.width - 28
                                text: card.modelData.name
                                px: 10
                                color: card.on ? card.ink : Theme.grey
                            }
                            Brush {
                                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 50 }
                                width: 128; height: 128
                                variant: 1
                                color: card.asking ? Theme.glow : Theme.accent
                                opacity: card.on ? 1 : 0
                                rotation: card.index * 53
                                Behavior on opacity { NumberAnimation { duration: 220 } }
                            }
                            Text {
                                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 56 }
                                text: card.modelData.k
                                color: card.on ? card.ink : Theme.mute
                                font { family: Theme.brush; pixelSize: 80 }
                                Behavior on color { ColorAnimation { duration: 200 } }
                            }
                            Dash { anchors { left: parent.left; right: parent.right; leftMargin: 14; rightMargin: 14; bottom: words.top; bottomMargin: 12 } }
                            Column {
                                id: words
                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 22 }
                                spacing: 6
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: card.asking ? "Are you sure?" : card.modelData.line
                                    color: Theme.light && card.on ? card.ink : card.asking ? Theme.glow : card.on ? Theme.hilite : Theme.grey
                                    font { family: Theme.ui; pixelSize: 14; weight: Font.Bold }
                                }
                                Lb {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: card.asking ? "press ↵ again" : card.on ? (card.modelData.ask ? "↵ · asks twice" : "↵ · act") : " "
                                    px: 9
                                    color: card.on ? Theme.fade(card.ink, 0.8) : Theme.mute
                                }
                            }
                            HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered && root.sel !== card.index) root.sel = card.index }
                            TapHandler { onTapped: root.pick(card.index) }
                        }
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
