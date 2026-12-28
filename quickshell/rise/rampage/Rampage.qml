import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services
import qs.settings

// rise · sunbreak — Rampage alerts: when the machine is in real trouble, a great banner drops at the top centre like the
// Rampage warning in Kamura — qurio frame, 百竜夜行 in brush (decoration), the trouble in plain English, a gong pulse.
// Watches cpu load (sustained), cpu temperature, memory and disk. Each kind rests 5 minutes after it fires.
// Click: open btop. Right-click / 7 s: dismiss. Options → SHELL → rampage alerts turns them off; game mode does too.
Scope {
    id: root

    readonly property bool armed: Theme.state.rampage && !Rules.gaming // a game is meant to load the machine
    // SysStats samples only while home or the deck is visible — keep a slow heartbeat for the alerts
    Timer { interval: 8000; running: root.armed && !SysStats.detailed; repeat: true; onTriggered: SysStats.sample() }

    property var last: ({})          // kind → when it last fired (ms)
    property int hot: 0              // consecutive hot cpu samples
    property var cur: null           // { kind, title, line }
    function fire(kind, title, line) {
        const t = Date.now();
        if (t - (last[kind] ?? 0) < 5 * 60 * 1000) return;
        last = Object.assign({}, last, { [kind]: t });
        cur = { kind, title, line };
        hideT.restart();
    }
    Timer { id: hideT; interval: 7000; onTriggered: root.cur = null }

    // switched off: a banner on screen leaves, and the cpu count starts over
    onArmedChanged: { hot = 0; if (!armed) cur = null; }
    Connections {
        target: SysStats
        enabled: root.armed
        function onCpuChanged() {
            root.hot = SysStats.cpu > 0.92 ? root.hot + 1 : 0;
            if (root.hot >= 3) root.fire("cpu", "Rampage incoming", `CPU under siege · ${Math.round(SysStats.cpu * 100)}% for a while`);
            if (SysStats.cpuTemp >= 90) root.fire("temp", "The forge burns", `CPU at ${Math.round(SysStats.cpuTemp)}°C — let it cool`);
            if (SysStats.mem > 0.93) root.fire("mem", "Pouch overflowing", `Memory ${Math.round(SysStats.mem * 100)}% · ${SysStats.memUsed.toFixed(1)} of ${SysStats.memTotal.toFixed(1)} G`);
            const d = SysStats.disks.find(x => x.used > 0.95);
            if (d) root.fire("disk", "Item box full", `${d.mount} is ${Math.round(d.used * 100)}% full`);
        }
    }

    PanelWindow {
        id: win
        property real t: root.cur ? 1 : 0
        Behavior on t { NumberAnimation { duration: 520; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        visible: t > 0
        anchors.top: true
        margins.top: 18
        implicitWidth: 760
        implicitHeight: 170
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "rise-edge"

        property var shown: null
        Connections { target: root; function onCurChanged() { if (root.cur) win.shown = root.cur; } }

        Item {
            anchors.fill: parent
            opacity: win.t
            transform: Translate { y: -40 * (1 - win.t) }

            // the gong: a qurio ring swelling out behind the banner
            Rectangle {
                id: gong
                anchors.centerIn: banner
                width: banner.width; height: banner.height
                radius: 14
                color: "transparent"
                border { width: 3; color: Theme.glow }
                SequentialAnimation on scale {
                    running: win.visible
                    loops: Animation.Infinite
                    NumberAnimation { from: 1; to: 1.08; duration: 900; easing.type: Easing.OutCubic }
                    PauseAnimation { duration: 500 }
                }
                SequentialAnimation on opacity {
                    running: win.visible
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.8; to: 0; duration: 900; easing.type: Easing.OutCubic }
                    PauseAnimation { duration: 500 }
                }
            }

            Panel {
                id: banner
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 14 }
                width: 720
                height: 130
                padding: 0
                glowing: 1
                fill: Theme.light ? Theme.s1 : Qt.rgba(0.12, 0.04, 0.08, 0.92)

                Text { // 百竜夜行 down the left, brushed
                    id: kanji
                    anchors { left: parent.left; leftMargin: 26; verticalCenter: parent.verticalCenter }
                    text: "百竜\n夜行"
                    lineHeight: 0.9
                    color: Theme.glow
                    font { family: Theme.brush; pixelSize: 34 }
                }
                Rectangle { anchors { left: kanji.right; leftMargin: 22; verticalCenter: parent.verticalCenter } width: 1; height: 80; color: Theme.fade(Theme.gold, 0.5) }
                Column {
                    anchors { left: kanji.right; leftMargin: 46; right: parent.right; rightMargin: 30; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Row {
                        spacing: 8
                        Diamond { anchors.verticalCenter: parent.verticalCenter; size: 9; color: Theme.hilite }
                        Lb { anchors.verticalCenter: parent.verticalCenter; text: "warning"; px: 12; color: Theme.hilite }
                    }
                    Text { width: parent.width; elide: Text.ElideRight; text: win.shown?.title ?? ""; color: Theme.fg; font { family: Theme.dot; pixelSize: 36; weight: Font.Bold; letterSpacing: 2; capitalization: Font.AllUppercase } }
                    Text { width: parent.width; elide: Text.ElideRight; text: win.shown?.line ?? ""; color: Theme.silver; font { family: Theme.ui; pixelSize: 15; weight: Font.Medium } }
                }
                TapHandler { onTapped: { Quickshell.execDetached(["kitty", "--class", "btop", "-T", "btop", "btop"]); root.cur = null; } }
                TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.cur = null }
                HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: hovered ? hideT.stop() : hideT.restart() }
            }
        }
    }

    // test hook, for trying the banner: `rice do rampageTest` (shell.qml acts)
    function test() { root.last = ({}); root.fire("test", "Rampage incoming", "This is a test — CPU under siege · 97% for a while"); }
}
