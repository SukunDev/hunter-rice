import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components

// rise · sunbreak — Alt-Tab: hold Alt, Tab (Shift+Tab back) through the windows, most recent first, as a row of cards
// with live thumbnails; let go of Alt to focus the chosen one. Esc while held — cancel.
Scope {
    id: root

    property bool shown: false
    property int sel: 0
    property var list: []

    function build() {
        list = Hyprland.toplevels.values.filter(t => t.lastIpcObject && !t.lastIpcObject.hidden && (t.lastIpcObject.workspace?.id ?? 0) > 0)
            .sort((a, b) => (a.lastIpcObject.focusHistoryID ?? 99) - (b.lastIpcObject.focusHistoryID ?? 99));
    }
    function step(d) {
        if (!shown) {
            Hyprland.refreshToplevels();
            build();
            if (list.length < 1) return;
            sel = list.length > 1 ? (d > 0 ? 1 : list.length - 1) : 0;
            shown = true;
            rebuild.restart(); // the refresh lands a moment later — rebuild once with fresh order
            return;
        }
        if (list.length) sel = (sel + d + list.length) % list.length;
    }
    Timer { id: rebuild; interval: 120; onTriggered: { const a = root.list[root.sel]?.address; root.build(); const i = root.list.findIndex(t => t.address === a); if (i >= 0) root.sel = i; } }
    function commit() {
        if (!shown) return;
        const t = list[sel];
        shown = false;
        if (t) Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${t.address}" })`);
    }
    function cancel() { shown = false; }

    GlobalShortcut { appid: "shell"; name: "switchNext"; description: "alt-tab: next window"; onPressed: root.step(1) }
    GlobalShortcut { appid: "shell"; name: "switchPrev"; description: "alt-tab: previous window"; onPressed: root.step(-1) }
    GlobalShortcut { appid: "shell"; name: "switchCommit"; description: "alt released: focus the chosen window"; onPressed: root.commit() }
    GlobalShortcut { appid: "shell"; name: "switchCancel"; description: "alt-tab: cancel"; onPressed: root.cancel() }

    PanelWindow {
        id: win
        property real t: root.shown ? 1 : 0
        Behavior on t { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        visible: t > 0
        implicitWidth: Math.min((screen?.width ?? 1920) - 80, row.width + 60)
        implicitHeight: 300
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "rise-overview"

        Panel {
            anchors.fill: parent
            opacity: win.t
            scale: 0.96 + 0.04 * win.t
            padding: 0

            Flickable {
                id: flick
                anchors { fill: parent; margins: 30 }
                contentWidth: row.width
                clip: true
                interactive: false
                contentX: Math.max(0, Math.min(contentWidth - width, (root.sel + 0.5) * 236 - width / 2))
                Behavior on contentX { NumberAnimation { duration: 160 } }
                Row {
                    id: row
                    spacing: 16
                    Repeater {
                        model: root.list
                        Item {
                            id: card
                            required property var modelData
                            required property int index
                            readonly property bool on: root.sel === index
                            readonly property var ipc: modelData.lastIpcObject
                            width: 220
                            height: 240
                            Rectangle {
                                id: frame
                                width: parent.width
                                height: 150
                                radius: 6
                                color: Theme.s2
                                border { width: card.on ? 2 : 1; color: card.on ? Theme.accent : Theme.fade(Theme.silver, 0.3) }
                                clip: true
                                ScreencopyView {
                                    id: shot
                                    anchors { fill: parent; margins: 2 }
                                    captureSource: root.shown ? card.modelData.wayland : null
                                    live: false
                                }
                                IconImage {
                                    anchors.centerIn: parent
                                    visible: !shot.hasContent
                                    implicitSize: 56
                                    source: Quickshell.iconPath(DesktopEntries.heuristicLookup(card.ipc?.class ?? "")?.icon ?? card.ipc?.class ?? "", "application-x-executable")
                                }
                            }
                            Rectangle { visible: card.on; anchors { fill: frame; margins: -6 } radius: 10; color: "transparent"; border { width: 5; color: Theme.fade(Theme.glow, 0.18) } }
                            Row {
                                anchors { top: frame.bottom; topMargin: 12; horizontalCenter: parent.horizontalCenter }
                                spacing: 8
                                IconImage { anchors.verticalCenter: parent.verticalCenter; implicitSize: 22; source: Quickshell.iconPath(DesktopEntries.heuristicLookup(card.ipc?.class ?? "")?.icon ?? card.ipc?.class ?? "", "application-x-executable") }
                                Text { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 170); elide: Text.ElideRight; text: DesktopEntries.heuristicLookup(card.ipc?.class ?? "")?.name ?? card.ipc?.class ?? ""; color: card.on ? Theme.fg : Theme.silver; font { family: Theme.ui; pixelSize: 14; weight: Font.Bold } }
                            }
                            Text { anchors { top: frame.bottom; topMargin: 42; left: parent.left; right: parent.right } horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: card.modelData.title; color: Theme.grey; font { family: Theme.ui; pixelSize: 11 } }
                            Row {
                                anchors { top: frame.bottom; topMargin: 64; horizontalCenter: parent.horizontalCenter }
                                spacing: 6
                                Text { anchors.verticalCenter: parent.verticalCenter; text: Theme.kn(card.ipc?.workspace?.id ?? 0); color: card.on ? Theme.hilite : Theme.mute; font { family: Theme.brush; pixelSize: 13 } }
                                Lb { anchors.verticalCenter: parent.verticalCenter; text: `zone ${card.ipc?.workspace?.id ?? "?"}`; px: 9; color: card.on ? Theme.hilite : Theme.mute }
                            }
                        }
                    }
                }
            }
        }
    }
}
