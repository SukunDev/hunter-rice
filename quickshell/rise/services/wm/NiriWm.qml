import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Wm on niri: state from `niri msg --json event-stream` (the full state first, then changes), actions through
// `niri msg action`, and the look as a KDL file niri includes and reloads by itself (~/.config/rise/niri-look.kdl,
// see niri/config.kdl). Workspaces are niri's on the focused output, by index (1…N) — what the bar calls zones.
// Window groups are niri's tabbed columns; no geometry (scrolling layout), so the Hunting Map lays windows out as a grid.
Scope {
    id: root

    property var actions: []
    property var tools: ({}) // optional binaries that are installed (Wm)
    signal reloaded()
    signal shortcut(string name, bool down)

    readonly property var caps: ({ workspaces: true, geometry: false, thumbnails: false, groups: true, blur: false, animations: true,
                                   monitorConfig: true, input: true, nightLight: !!tools.wlsunset, globals: false })

    // ---- state from the event stream ----
    property var wsList: []   // niri workspaces as sent
    property var winList: []  // niri windows as sent
    property var order: []    // window ids, focused last first
    property var kbNames: []
    property int kbIdx: 0

    function touch(id) { if (id !== null && id !== undefined) order = [id].concat(order.filter(x => x !== id)); }
    function handle(e) {
        if (e.WorkspacesChanged) wsList = e.WorkspacesChanged.workspaces;
        else if (e.WorkspaceActivated) {
            const a = e.WorkspaceActivated, out = wsList.find(w => w.id === a.id)?.output;
            wsList = wsList.map(w => Object.assign({}, w, {
                is_active: w.output === out ? w.id === a.id : w.is_active,
                is_focused: a.focused ? w.id === a.id : w.is_focused }));
        } else if (e.WindowsChanged) {
            winList = e.WindowsChanged.windows;
            // the first order: niri's own focus timestamps
            order = winList.slice().sort((a, b) => stamp(b) - stamp(a)).map(w => w.id);
        } else if (e.WindowOpenedOrChanged) {
            const w = e.WindowOpenedOrChanged.window;
            winList = winList.filter(x => x.id !== w.id).concat([w]).map(x => w.is_focused && x.id !== w.id ? Object.assign({}, x, { is_focused: false }) : x);
            if (w.is_focused) touch(w.id);
        } else if (e.WindowClosed) {
            const id = e.WindowClosed.id;
            winList = winList.filter(x => x.id !== id);
            order = order.filter(x => x !== id);
        } else if (e.WindowFocusChanged) {
            const id = e.WindowFocusChanged.id;
            winList = winList.map(x => x.is_focused !== (x.id === id) ? Object.assign({}, x, { is_focused: x.id === id }) : x);
            touch(id);
        } else if (e.KeyboardLayoutsChanged) {
            kbNames = e.KeyboardLayoutsChanged.keyboard_layouts.names;
            kbIdx = e.KeyboardLayoutsChanged.keyboard_layouts.current_idx;
        } else if (e.KeyboardLayoutSwitched) kbIdx = e.KeyboardLayoutSwitched.idx;
    }
    function stamp(w) { return w.focus_timestamp ? w.focus_timestamp.secs * 1e3 + w.focus_timestamp.nanos / 1e6 : 0; }
    Process {
        id: stream
        running: true
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser { onRead: l => { try { root.handle(JSON.parse(l)); } catch (err) {} } }
        onRunningChanged: if (!running) restart.start() // niri restarted or the socket hiccuped: listen again
    }
    Timer { id: restart; interval: 1000; onTriggered: stream.running = true }

    // ---- what Wm hands out ----
    readonly property var focusedWsObj: wsList.find(w => w.is_focused) ?? null
    readonly property string focusedOutput: focusedWsObj?.output ?? ""
    readonly property var workspaces: wsList.filter(w => w.output === focusedOutput).sort((a, b) => a.idx - b.idx)
        .map(w => ({ id: w.idx, windows: winList.filter(x => x.workspace_id === w.id).length }))
    readonly property int focusedWs: focusedWsObj?.idx ?? 0
    readonly property int focusedCount: focusedWsObj ? winList.filter(x => x.workspace_id === focusedWsObj.id).length : 0
    readonly property var activeId: winList.find(w => w.is_focused)?.id ?? null
    readonly property var windows: winList.map(w => {
        const ws = wsList.find(x => x.id === w.workspace_id), r = order.indexOf(w.id);
        return { id: w.id, title: w.title ?? "", appId: w.app_id ?? "", ws: ws && ws.output === focusedOutput ? ws.idx : 0,
                 x: 0, y: 0, w: 0, h: 0, floating: !!w.is_floating, hidden: false, recent: r < 0 ? 99 : r, toplevel: toplevelOf(w) };
    })
    // the foreign-toplevel handle of a niri window, for live thumbnails: same app and title
    function toplevelOf(w) {
        const all = ToplevelManager.toplevels.values;
        return all.find(t => t.appId === w.app_id && t.title === w.title) ?? all.find(t => t.appId === w.app_id) ?? null;
    }
    readonly property string layout: kbNames[kbIdx] ?? ""

    // ---- outputs: the focused one for panels, the main one (eDP, or the first) for Options ----
    property var outs: ({})
    Process {
        id: outProc
        running: true
        command: ["niri", "msg", "--json", "outputs"]
        stdout: StdioCollector { onStreamFinished: { try { root.outs = JSON.parse(text); } catch (e) {} } }
    }
    Timer { id: outReread; interval: 500; onTriggered: outProc.running = true }
    readonly property var monitor: {
        const o = outs[focusedOutput] ?? Object.values(outs)[0], l = o?.logical;
        return l ? { name: o.name, x: l.x, y: l.y, w: l.width, h: l.height, scale: l.scale } : { name: "", x: 0, y: 0, w: 0, h: 0, scale: 1 };
    }
    readonly property var display: {
        const all = Object.values(outs), o = all.find(x => x.name.startsWith("eDP")) ?? all[0];
        if (!o) return { name: "", w: 0, h: 0, scale: 1, rates: [] };
        const modes = o.modes.map(m => [m.width, m.height, Math.round(m.refresh_rate / 1000)]);
        const [w, h] = modes.reduce((a, b) => b[0] * b[1] > a[0] * a[1] ? b : a, [0, 0]);
        const rates = [...new Set(modes.filter(m => m[0] === w && m[1] === h).map(m => m[2]))].sort((a, b) => a - b);
        return { name: o.name, w, h, scale: o.logical?.scale ?? 1, rates };
    }
    function rereadDisplay() { outReread.restart(); }
    function applyMonitor(name, w, h, hz, scale) {
        Quickshell.execDetached(["sh", "-c", 'niri msg output "$1" mode "$2"; niri msg output "$1" scale "$3"', "sh", name, `${w}x${h}@${hz}`, scale ? String(scale) : "auto"]);
        outReread.restart();
    }

    // ---- actions ----
    function act(...a) { Quickshell.execDetached(["niri", "msg", "action"].concat(a.map(String))); }
    function refresh() { outReread.restart(); }
    function focusWorkspace(n) { act("focus-workspace", n); }
    function focusWindow(id) { act("focus-window", "--id", id); }
    function moveWindow(id, n) { act("move-window-to-workspace", "--window-id", id, "--focus", "false", n); }
    function closeWindow(id) { act("close-window", "--id", id); }
    function exit() { act("quit", "--skip-confirmation"); }
    function nightCmd(k) { return `wlsunset -t ${k} -T ${k + 1} -S 00:00 -s 23:59`; }
    function dpmsCmd(on) { return `niri msg action power-${on ? "on" : "off"}-monitors`; }

    // ---- the look: one KDL file, three parts (look, input, motion), rewritten whole; niri reloads it by itself ----
    property string lookKdl: ""
    property string inputKdl: ""
    property bool moving: true
    FileView { id: kdl; path: Quickshell.env("HOME") + "/.config/rise/niri-look.kdl"; printErrors: false }
    function write() {
        kdl.setText("// rise: written by the shell (Theme.apply, Options) — don't edit. Your own settings: niri-user.kdl\n\n"
                    + lookKdl + inputKdl + (moving ? "" : "animations {\n    off\n}\n"));
    }
    Timer { id: writeT; interval: 60; onTriggered: root.write() } // a burst of changes (a dial being turned) → one write
    function layerRules() {} // static, in niri/config.kdl
    function applyLook(l) {
        const c = h => `"#${h}"`;
        lookKdl = `layout {
    gaps ${l.gapsOut}
    background-color ${c(l.bg)}
    focus-ring {
        off
    }
    border {
        width ${l.border}
        active-gradient from=${c(l.active[0])} to=${c(l.active[1])} angle=135
        inactive-color ${c(l.inactive)}
    }
    shadow {
        ${l.shadow ? "on" : "off"}
        color ${c(l.shadowColor)}
        softness 24
    }
    tab-indicator {
        active-color ${c(l.group.bar.active)}
        inactive-color ${c(l.group.bar.inactive)}
        width 4
        gap 4
        corner-radius 2
    }
}
window-rule {
    geometry-corner-radius ${l.rounding}
    clip-to-geometry true
}
`;
        writeT.restart();
    }
    function applyInput(o) {
        inputKdl = `input {
    keyboard {
        xkb {
            options "${o.kbOptions}"
        }
        repeat-delay ${o.repeatDelay}
        repeat-rate ${o.repeatRate}
    }
    touchpad {
${o.tap ? "        tap\n" : ""}${o.natural ? "        natural-scroll\n" : ""}${o.typingOff ? "        dwt\n" : ""}        accel-speed ${Math.max(-1, Math.min(1, o.sens))}
        scroll-factor ${o.scroll}
    }
    mouse {
        accel-speed ${Math.max(-1, Math.min(1, o.sens))}
        accel-profile "${o.flat ? "flat" : "adaptive"}"
    }
}
`;
        writeT.restart();
    }
    function motion(on) { moving = on; writeT.restart(); }
}
