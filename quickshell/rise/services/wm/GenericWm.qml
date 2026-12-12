import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.WindowManager

// Wm anywhere else (labwc, river, MangoWC, Wayfire…), through standard protocols only: windows from foreign-toplevel (focus,
// close), workspaces from ext-workspace if the compositor offers it (which windows sit where, it doesn't say), and with the
// optional tools: the display's mode and scale (wlr-randr), screens off when idle (wlopm), night light (wlsunset).
// No geometry, no look, no input settings. The shell's actions come in over IPC: `rice do <action>` from the compositor's binds.
Scope {
    id: root

    property var actions: []
    property var tools: ({}) // optional binaries that are installed (Wm)
    signal reloaded()
    signal shortcut(string name, bool down)

    readonly property var caps: ({ workspaces: false, workspaceList: sets.length > 0, geometry: false, thumbnails: true, groups: false,
                                   blur: false, animations: false, monitorConfig: !!tools["wlr-randr"], input: false,
                                   nightLight: !!tools.wlsunset, globals: false })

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
    // ext-workspace: the compositor's workspaces in its order; windows: -1, the protocol doesn't say which are where
    readonly property var sets: WindowManager.windowsets.filter(w => w.shouldDisplay)
    readonly property var workspaces: sets.map((w, i) => ({ id: i + 1, windows: -1 }))
    readonly property int focusedWs: sets.findIndex(w => w.active) + 1 || 1
    readonly property int focusedCount: windows.length
    readonly property var activeId: ToplevelManager.activeToplevel
    readonly property var monitor: {
        const s = Quickshell.screens[0];
        return s ? { name: s.name, x: s.x, y: s.y, w: s.width, h: s.height, scale: 1 } : { name: "", x: 0, y: 0, w: 0, h: 0, scale: 1 };
    }
    // the display through wlr-output-management (wlr-randr), if installed: the built-in one, or else the first
    property var outs: []
    readonly property var display: {
        const o = outs.find(x => x.name.startsWith("eDP")) ?? outs[0];
        if (!o) return { name: monitor.name, w: monitor.w, h: monitor.h, scale: 1, rates: [] };
        const modes = (o.modes ?? []).map(m => [m.width, m.height, Math.round(m.refresh)]);
        const [w, h] = modes.reduce((a, b) => b[0] * b[1] > a[0] * a[1] ? b : a, [monitor.w, monitor.h]);
        const rates = [...new Set(modes.filter(m => m[0] === w && m[1] === h).map(m => m[2]))].sort((a, b) => a - b);
        return { name: o.name, w, h, scale: o.scale ?? 1, rates };
    }
    Process {
        id: randr
        running: !!root.tools["wlr-randr"]
        command: ["wlr-randr", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { root.outs = JSON.parse(text); } catch (e) {} } }
    }
    Timer { id: randrT; interval: 500; onTriggered: if (root.tools["wlr-randr"]) randr.running = true }
    readonly property string layout: ""

    function refresh() {}
    function focusWorkspace(n) { sets[n - 1]?.activate(); }
    function focusWindow(id) { id?.activate(); }
    function moveWindow(id, n) {}
    function closeWindow(id) { id?.close(); }
    function exit() { Quickshell.execDetached(["loginctl", "terminate-session", Quickshell.env("XDG_SESSION_ID") ?? ""]); }
    function dpmsCmd(on) { return tools.wlopm ? `wlopm --${on ? "on" : "off"} '*'` : ""; }
    // a fixed temperature all day: day and night both at K
    function nightCmd(k) { return `wlsunset -t ${k} -T ${k + 1} -S 00:00 -s 23:59`; }
    function layerRules() {}
    function applyLook(l) {}
    function motion(on) {}
    function applyInput(o) {}
    function rereadDisplay() { randrT.restart(); }
    function applyMonitor(name, w, h, hz, scale) {
        if (!tools["wlr-randr"]) return;
        // wlr-randr wants the mode's own refresh (59.951…), not the rounded one Options shows
        const o = outs.find(x => x.name === name), m = o?.modes.find(m => m.width === w && m.height === h && Math.round(m.refresh) === hz);
        Quickshell.execDetached(["wlr-randr", "--output", name, "--mode", `${w}x${h}` + (m ? `@${m.refresh}Hz` : ""), "--scale", String(scale || 1)]);
        randrT.restart();
    }
}
