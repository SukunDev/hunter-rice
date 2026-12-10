import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.components

// Camp: Super+Esc. Five cards, a big brush kanji each. ←→ choose, ↵ act. Anything that ends the session asks twice —
// like "Abandon quest?" — the second ↵ (or click) confirms. Esc walks back to the hunt.
PanelWindow {
    id: root

    property int sel: 0
    property bool confirming: false
    readonly property string rice: Quickshell.env("HOME") + "/.config/quickshell/rice/rice"
    readonly property var items: [
        { k: "封", name: "Lock", line: "Seal the gate", ask: false, run: () => Quickshell.execDetached([rice, "lock"]) },
        { k: "眠", name: "Sleep", line: "Rest at camp", ask: false, run: () => Quickshell.execDetached(["systemctl", "suspend"]) },
        { k: "帰", name: "Log out", line: "Return to the village", ask: true, run: () => Hyprland.dispatch("hl.dsp.exit()") },
        { k: "巡", name: "Reboot", line: "Begin the hunt anew", ask: true, run: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        { k: "終", name: "Shut down", line: "The hunt is over", ask: true, run: () => Quickshell.execDetached(["systemctl", "poweroff"]) }
    ]

    function open() { sel = 0; confirming = false; visible = true; keys.forceActiveFocus(); }
    function close() { visible = false; }
    function pick(i) {
        if (i !== sel) { sel = i; confirming = false; return; }
        const it = items[i];
        if (it.ask && !confirming) { confirming = true; return; }
        close();
        it.run();
    }
    onSelChanged: confirming = false

    visible: false
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-power"

    Rectangle {
        anchors.fill: parent
        color: Theme.fade(Theme.bg, 0.88)
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            const n = root.items.length;
            if (e.key === Qt.Key_Left || e.key === Qt.Key_H || e.key === Qt.Key_Backtab) root.sel = (root.sel + n - 1) % n;
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_L || e.key === Qt.Key_Tab) root.sel = (root.sel + 1) % n;
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.pick(root.sel);
            else if (e.key === Qt.Key_Escape) { if (root.confirming) root.confirming = false; else root.close(); }
            else return;
            e.accepted = true;
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 46

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "野営地"
                color: Theme.fg
                font { family: Theme.brush; pixelSize: 54 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "C A M P"
                color: Theme.gold
                font { family: Theme.title; pixelSize: 16; letterSpacing: 4 }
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
                    width: 190
                    height: 260
                    scale: on ? 1.04 : 1
                    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.expressive } }

                    Frame {
                        anchors.fill: parent
                        fill: card.on ? Theme.fade(Theme.s2, 0.97) : Theme.fade(Theme.s1, 0.9)
                        line: card.on ? Theme.gold : Theme.goldDim
                        inner: card.on ? Theme.goldDim : Theme.s3
                        crest: card.on
                        corners: card.on
                        padding: 0
                    }
                    Brush {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 44 }
                        width: 130; height: 130
                        variant: 1
                        color: root.confirming && card.on ? Theme.red : Theme.redDeep
                        opacity: card.on ? 1 : 0
                        rotation: card.index * 53
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                    }
                    Text {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 50 }
                        text: card.modelData.k
                        color: card.on ? Theme.fg : Theme.grey
                        font { family: Theme.brush; pixelSize: 84 }
                    }
                    Column {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 26 }
                        spacing: 4
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: card.on && root.confirming ? "Are you sure?" : card.modelData.name
                            color: card.on ? (root.confirming ? Theme.red : Theme.gold) : Theme.grey
                            font { family: Theme.title; pixelSize: 18; letterSpacing: 1 }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: card.on && root.confirming ? "press ↵ again" : card.modelData.line
                            color: card.on ? Theme.fade(Theme.fg, 0.7) : Theme.mute
                            font { family: Theme.serif; pixelSize: 12 }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: if (root.sel !== card.index) root.sel = card.index
                        onClicked: root.pick(card.index)
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "← →  choose    ↵  confirm    esc  back to the hunt"
            color: Theme.mute
            font { family: Theme.serif; pixelSize: 12; letterSpacing: 1 }
        }
    }
}
