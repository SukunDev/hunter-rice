import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components
import qs.services

// rise · sunbreak — the Hunting Map (Super+Tab): every workspace is a zone on the map, its windows drawn where they sit,
// with live thumbnails. Click a zone — go there; click a window — focus it; drag a window onto another zone — move it
// there; middle-click a window — close it. ←→↑↓ choose a zone, ↵ enter, 1–9 jump, Esc close.
PanelWindow {
    id: root

    property bool shown: false
    property int sel: 1
    property real t: shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    function toggle() { shown ? close() : open(); }
    function open() {
        Wm.refresh();
        sel = Math.max(1, Wm.focusedWs);
        shown = true;
        keys.forceActiveFocus();
    }
    function close() { shown = false; dragging = null; }
    function go(n) { if (Wm.caps.workspaces) Wm.focusWorkspace(n); close(); }
    function focusWin(id) { Wm.focusWindow(id); close(); }
    function moveWin(id, n) { Wm.moveWindow(id, n); }
    function closeWin(id) { Wm.closeWindow(id); }

    // zones: 1…N, N = the last occupied or active workspace, at least 5, at most 10. No workspaces (generic Wm): one zone
    // with every window, laid out as a grid (no geometry either)
    readonly property int zones: !Wm.caps.workspaces ? 1 : Math.min(10, Math.max(5, Wm.focusedWs, ...Wm.workspaces.filter(w => w.id > 0 && w.windows).map(w => w.id)))
    readonly property int cols: zones <= 3 ? zones : zones <= 6 ? 3 : 4
    readonly property int rows: Math.ceil(zones / cols)
    readonly property var mon: Wm.monitor
    readonly property real monW: screen?.width ?? 1920
    readonly property real monH: screen?.height ?? 1080
    readonly property var wins: shown ? Wm.windows.filter(w => !w.hidden && w.ws > 0) : []

    property var dragging: null // address being dragged
    property int dragFrom: -1    // its zone, lifted above the others while dragging
    property int hoverZone: -1

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-overview"

    Rectangle {
        anchors.fill: parent
        color: Theme.fade(Theme.bg, 0.86 * root.t)
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }
    Seigaiha { anchors.fill: parent; opacity: 0.5 * root.t; line: Theme.s2; bg: Theme.bg; visible: root.t > 0 }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            const n = root.zones;
            if (e.key === Qt.Key_Escape || (e.key === Qt.Key_Tab && (e.modifiers & Qt.MetaModifier))) root.close();
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_L || e.key === Qt.Key_Tab) root.sel = root.sel % n + 1;
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_H || e.key === Qt.Key_Backtab) root.sel = (root.sel + n - 2) % n + 1;
            else if (e.key === Qt.Key_Down || e.key === Qt.Key_J) root.sel = Math.min(n, root.sel + root.cols);
            else if (e.key === Qt.Key_Up || e.key === Qt.Key_K) root.sel = Math.max(1, root.sel - root.cols);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.go(root.sel);
            else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) root.go(e.key - Qt.Key_0);
            else return;
            e.accepted = true;
        }
    }

    Stage {
        id: stage
        opacity: root.t

        // ---- the map: a translucent plate behind the zones, the title tab on its top edge ----
        Panel {
            id: map
            x: grid.x - 36
            y: grid.y - 66 + 20 * (1 - root.t)
            width: grid.width + 72
            height: grid.height + 66 + 26
            padding: 0
            fill: Theme.light ? Theme.fade(Theme.s1, 0.8) : Qt.rgba(0.07, 0.07, 0.085, 0.55)
            tab: "Hunting Map"
            tabKanji: "狩場"
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 28
                spacing: 8
                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: Theme.hilite }
                Lb { anchors.verticalCenter: parent.verticalCenter; text: `${root.zones} zones · ${root.wins.length} windows`; px: 10; color: Theme.hilite }
                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: Theme.hilite }
            }
        }

        // ---- the zones ----
        Grid {
            id: grid
            readonly property real gap: 26
            readonly property real zw: Math.min((stage.width - 220 - (root.cols - 1) * gap) / root.cols, (stage.height - 360 - (root.rows - 1) * gap) / root.rows * root.monW / root.monH)
            readonly property real zh: zw * root.monH / root.monW
            anchors.horizontalCenter: parent.horizontalCenter
            y: 210 + (stage.height - 300 - height) / 2
            columns: root.cols
            spacing: gap

            Repeater {
                model: root.zones
                Item {
                    id: zone
                    required property int index
                    readonly property int n: index + 1
                    readonly property bool active: Wm.focusedWs === n
                    readonly property bool picked: root.sel === n
                    readonly property bool target: root.dragging && root.hoverZone === n
                    readonly property real sc: grid.zw / root.monW
                    z: root.dragFrom === n ? 10 : 0
                    width: grid.zw
                    height: grid.zh + 30

                    // the zone's heading, as on a section card: "◆ ZONE 1 一" over a dashed rule
                    Title {
                        width: parent.width
                        height: 20
                        text: `zone ${zone.n}` + (zone.active ? " · here" : "")
                        kanji: Theme.kn(zone.n)
                        px: 11
                        color: zone.picked ? Theme.hilite : zone.active ? Theme.fg : Theme.silver
                    }

                    Panel {
                        id: plate
                        y: 30
                        width: parent.width
                        height: grid.zh
                        padding: 0
                        glowing: zone.target ? 1 : zone.picked ? 0.7 : 0
                        fill: zone.active ? Qt.rgba(0.14, 0.06, 0.1, 0.92) : Theme.light ? Theme.s1 : Qt.rgba(0.07, 0.07, 0.085, 0.9)
                        scale: zone.picked ? 1.03 : 1
                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

                        Text { // the zone's kanji, faint, behind the windows
                            anchors.centerIn: parent
                            text: Theme.kn(zone.n)
                            color: Theme.fade(Theme.fg, 0.07)
                            font { family: Theme.brush; pixelSize: grid.zh * 0.6 }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.go(zone.n); onEntered: root.sel = zone.n; hoverEnabled: true }

                        Item {
                            id: canvas
                            anchors { fill: parent; margins: 6 }
                            clip: root.dragFrom !== zone.n
                            Repeater {
                                id: winsRep
                                model: root.wins.filter(w => w.ws === zone.n)
                                Item {
                                    id: win
                                    required property var modelData
                                    required property int index
                                    readonly property var ipc: modelData
                                    readonly property var addr: modelData.id
                                    readonly property real s: (canvas.width) / root.monW
                                    // no geometry (generic Wm): a grid of equal cards
                                    readonly property int gcols: Math.ceil(Math.sqrt(winsRep.count || 1))
                                    readonly property real gw: canvas.width / gcols
                                    readonly property real gh: canvas.height / Math.ceil((winsRep.count || 1) / gcols)
                                    function gx() { return Wm.caps.geometry ? (ipc.x - (root.mon?.x ?? 0)) * s : (index % gcols) * gw + 3; }
                                    function gy() { return Wm.caps.geometry ? (ipc.y - (root.mon?.y ?? 0)) * s : Math.floor(index / gcols) * gh + 3; }
                                    x: gx()
                                    y: gy()
                                    width: Wm.caps.geometry ? Math.max(24, ipc.w * s) : gw - 6
                                    height: Wm.caps.geometry ? Math.max(18, ipc.h * s) : gh - 6
                                    z: drag.active ? 10 : (ipc.floating ? 2 : 1)

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 4
                                        color: Theme.s2
                                        border { width: 1; color: winHov.hovered ? Theme.gold : Theme.fade(Theme.silver, 0.35) }
                                        clip: true
                                        ScreencopyView {
                                            id: shot
                                            anchors { fill: parent; margins: 1 }
                                            captureSource: root.shown ? win.modelData.toplevel : null
                                            live: false
                                        }
                                        IconImage {
                                            anchors.centerIn: parent
                                            visible: !shot.hasContent
                                            implicitSize: Math.min(parent.width, parent.height) * 0.45
                                            source: Quickshell.iconPath(DesktopEntries.heuristicLookup(win.ipc.appId)?.icon ?? win.ipc.appId, "application-x-executable")
                                        }
                                        Rectangle { // title strip
                                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                            height: 18
                                            visible: win.height > 50
                                            color: Theme.fade(Theme.bg, 0.8)
                                            Text { anchors { fill: parent; leftMargin: 6; rightMargin: 6 } verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: win.modelData.title; color: Theme.fg; font { family: Theme.ui; pixelSize: 10 } }
                                        }
                                    }
                                    HoverHandler { id: winHov; cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor }
                                    TapHandler { onTapped: root.focusWin(win.addr) }
                                    TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: root.closeWin(win.addr) }
                                    DragHandler {
                                        id: drag
                                        target: Wm.caps.workspaces ? win : null
                                        onActiveChanged: {
                                            if (active) { root.dragging = win.addr; root.dragFrom = zone.n; return; }
                                            const n = root.hoverZone;
                                            root.dragging = null;
                                            root.dragFrom = -1;
                                            root.hoverZone = -1;
                                            if (n > 0 && n !== zone.n) root.moveWin(win.addr, n);
                                            else { win.x = Qt.binding(() => win.gx()); win.y = Qt.binding(() => win.gy()); }
                                        }
                                        onCentroidChanged: {
                                            if (!active) return;
                                            const p = win.mapToItem(grid, centroid.position.x, centroid.position.y);
                                            const cw = grid.zw + grid.gap, ch = grid.zh + 30 + grid.gap;
                                            const c = Math.floor(p.x / cw), r = Math.floor(p.y / ch);
                                            const n = r * root.cols + c + 1;
                                            root.hoverZone = c >= 0 && c < root.cols && r >= 0 && n <= root.zones ? n : -1;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 30 }
            spacing: 30
            Lb { text: "click zone · go" }
            Lb { text: "click window · focus" }
            Lb { text: "drag window · move" }
            Lb { text: "middle-click · close" }
            Lb { text: "1–9 · jump" }
            Lb { text: "esc · close" }
        }
    }
}
