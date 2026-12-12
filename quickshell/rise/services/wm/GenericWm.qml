import QtQuick
import Quickshell
import Quickshell.Wayland

// Wm anywhere else (river, labwc, MangoWC… and niri/sway until they get their own): the windows the compositor lists over
// foreign-toplevel — focus and close, no workspaces, no geometry, no look. The shell's actions come in over IPC:
// `rice do <action>` from the compositor's own binds.
Scope {
    id: root

    property var actions: []
    signal reloaded()
    signal shortcut(string name, bool down)

    readonly property var caps: ({ workspaces: false, geometry: false, thumbnails: true, groups: false, blur: false, animations: false,
                                   monitorConfig: false, input: false, nightLight: false, globals: false })

    // focus history, newest first: foreign-toplevel only says which window is active now
    property var hist: []
    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() {
            const t = ToplevelManager.activeToplevel;
            if (t) root.hist = [t].concat(root.hist.filter(x => x !== t && ToplevelManager.toplevels.values.includes(x)));
        }
    }
    readonly property var windows: ToplevelManager.toplevels.values.map(t => {
        const r = hist.indexOf(t);
        return { id: t, title: t.title, appId: t.appId, ws: 1, x: 0, y: 0, w: 0, h: 0, floating: false, hidden: false,
                 recent: r < 0 ? 99 : r, toplevel: t };
    })
    readonly property var workspaces: []
    readonly property int focusedWs: 1
    readonly property int focusedCount: windows.length
    readonly property var activeId: ToplevelManager.activeToplevel
    readonly property var monitor: {
        const s = Quickshell.screens[0];
        return s ? { name: s.name, x: s.x, y: s.y, w: s.width, h: s.height, scale: 1 } : { name: "", x: 0, y: 0, w: 0, h: 0, scale: 1 };
    }
    readonly property var display: ({ name: monitor.name, w: monitor.w, h: monitor.h, scale: 1, rates: [] })
    readonly property string layout: ""

    function refresh() {}
    function focusWorkspace(n) {}
    function focusWindow(id) { id?.activate(); }
    function moveWindow(id, n) {}
    function closeWindow(id) { id?.close(); }
    function exit() { Quickshell.execDetached(["loginctl", "terminate-session", Quickshell.env("XDG_SESSION_ID") ?? ""]); }
    function dpmsCmd(on) { return ""; }
    function layerRules() {}
    function applyLook(l) {}
    function motion(on) {}
    function applyInput(o) {}
    function rereadDisplay() {}
    function applyMonitor(name, w, h, hz, scale) {}
}
