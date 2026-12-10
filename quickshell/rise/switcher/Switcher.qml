import QtQuick
import Quickshell
import Quickshell.Io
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
        // focus history can lag a refresh behind: the window that has focus right now always leads
        const act = Hyprland.activeToplevel, i = act ? list.findIndex(t => t.address === act.address) : -1;
        if (i > 0) list = [list[i]].concat(list.slice(0, i), list.slice(i + 1));
    }
    property bool stepped: false // Tab pressed again since opening: keep that choice through the rebuild
    function step(d) {
        if (!shown) {
            Hyprland.refreshToplevels();
            build();
            if (list.length < 1) return;
            sel = list.length > 1 ? (d > 0 ? 1 : list.length - 1) : 0;
            first = d;
            stepped = false;
            shown = true;
            rebuild.restart(); // the refresh lands a moment later — rebuild once with fresh order
            return;
        }
        stepped = true;
        if (list.length) sel = (sel + d + list.length) % list.length;
    }
    property int first: 1
    Timer { id: rebuild; interval: 120; onTriggered: {
        const a = root.list[root.sel]?.address;
        root.build();
        const n = root.list.length;
        if (!root.stepped) root.sel = n > 1 ? (root.first > 0 ? 1 : n - 1) : 0; // the fresh order decides "previous window"
        else { const i = root.list.findIndex(t => t.address === a); if (i >= 0) root.sel = i; }
    } }
    function commit() {
        if (!shown) return;
        const t = list[sel];
        shown = false;
        if (t) Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${t.address}" })`);
    }
    function cancel() { shown = false; }
    // Alt let go → focus the chosen window. Hyprland sends no Alt release bind once Tab was pressed, so bin/modup.py
    // watches the key (only while the switcher is open, only Alt's key codes); a quick tap is answered at once
    Process {
        running: root.shown
        command: ["python3", Quickshell.shellPath("bin/modup.py"), "56", "100"]
        stdout: SplitParser { onRead: l => { if (l === "up") root.commit(); } }
    }

    GlobalShortcut { appid: "shell"; name: "switchNext"; description: "alt-tab: next window"; onPressed: root.step(1) }
    GlobalShortcut { appid: "shell"; name: "switchPrev"; description: "alt-tab: previous window"; onPressed: root.step(-1) }
    GlobalShortcut { appid: "shell"; name: "switchCommit"; description: "alt released: focus the chosen window"; onPressed: root.commit() }
    GlobalShortcut { appid: "shell"; name: "switchCancel"; description: "alt-tab: cancel"; onPressed: root.cancel() }

    PanelWindow {
        id: win
        property real t: root.shown ? 1 : 0
        Behavior on t { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        visible: t > 0
        implicitWidth: Math.min((screen?.width ?? 1920) - 80, row.width + 48)
        implicitHeight: 22 + 30 + 258 + 24 // room above for the title tab
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "rise-overview"

        Panel {
            anchors { fill: parent; topMargin: 22 }
            opacity: win.t
            scale: 0.96 + 0.04 * win.t
            padding: 0
            tab: "Switch"
            tabKanji: "切替"

            Flickable {
                id: flick
                anchors { fill: parent; leftMargin: 24; rightMargin: 24; topMargin: 30; bottomMargin: 24 }
                contentWidth: row.width
                clip: true
                interactive: false
                contentX: Math.max(0, Math.min(contentWidth - width, (root.sel + 0.5) * 246 - width / 2))
                Behavior on contentX { NumberAnimation { duration: 160 } }
                Row {
                    id: row
                    spacing: 14
                    Repeater {
                        model: root.list
                        Item {
                            id: card
                            required property var modelData
                            required property int index
                            readonly property bool on: root.sel === index
                            readonly property var ipc: modelData.lastIpcObject
                            width: 232
                            height: 258
                            // a section card; the chosen one crimson with a brass rim
                            Rectangle {
                                anchors.fill: parent
                                radius: 6
                                color: Theme.light ? Theme.fade(Theme.s2, 0.7) : Qt.rgba(1, 1, 1, 0.025)
                                border { width: 1; color: card.on ? Theme.fade(Theme.gold, 0.85) : Theme.fade(Theme.silver, 0.14) }
                                Rectangle {
                                    anchors { fill: parent; margins: 1 }
                                    radius: 5
                                    visible: card.on
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: Theme.fade(Theme.accent, 0.5) }
                                        GradientStop { position: 1; color: Theme.fade(Qt.darker(Theme.accent, 1.6), 0.5) }
                                    }
                                }
                            }
                            Title {
                                x: 12; y: 8
                                width: parent.width - 24
                                text: `zone ${card.ipc?.workspace?.id ?? "?"}`
                                kanji: Theme.kn(card.ipc?.workspace?.id ?? 0)
                                px: 10
                                color: card.on ? Theme.fg : Theme.grey
                            }
                            Rectangle {
                                id: frame
                                x: 12; y: 36
                                width: parent.width - 24
                                height: 136
                                radius: 4
                                color: Theme.s2
                                border { width: 1; color: card.on ? Theme.fade(Theme.gold, 0.6) : Theme.fade(Theme.silver, 0.3) }
                                clip: true
                                ScreencopyView {
                                    id: shot
                                    anchors { fill: parent; margins: 1 }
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
                            Row {
                                anchors { top: frame.bottom; topMargin: 12; left: frame.left }
                                spacing: 8
                                IconImage { anchors.verticalCenter: parent.verticalCenter; implicitSize: 20; source: Quickshell.iconPath(DesktopEntries.heuristicLookup(card.ipc?.class ?? "")?.icon ?? card.ipc?.class ?? "", "application-x-executable") }
                                Text { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 176); elide: Text.ElideRight; text: DesktopEntries.heuristicLookup(card.ipc?.class ?? "")?.name ?? card.ipc?.class ?? ""; color: card.on ? Theme.fg : Theme.silver; font { family: Theme.ui; pixelSize: 14; weight: Font.Bold } }
                            }
                            Dash { anchors { left: frame.left; right: frame.right; top: frame.bottom; topMargin: 42 } }
                            Text { anchors { top: frame.bottom; topMargin: 52; left: frame.left; right: frame.right } elide: Text.ElideRight; text: card.modelData.title; color: card.on ? Theme.hilite : Theme.grey; font { family: Theme.ui; pixelSize: 11; weight: card.on ? Font.Bold : Font.Normal } }
                        }
                    }
                }
            }
        }
    }
}
