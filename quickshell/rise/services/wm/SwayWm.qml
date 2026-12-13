import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io
import Quickshell.Wayland

// Wm on sway / SwayFX: workspaces and monitors from Quickshell.I3, windows from `swaymsg -t get_tree` (re-read on every
// window/workspace event), actions and the look through sway commands at runtime (I3.dispatch). SwayFX (version 0.x)
// also gets rounded corners, shadows and blur behind the glass panels; plain sway draws flat borders. Sway has no
// gradients and no animations; window groups are tabbed containers.
Scope {
    id: root

    property var actions: []
    property var tools: ({}) // optional binaries that are installed (Wm)
    signal reloaded()
    signal shortcut(string name, bool down)

    property bool fx: false // SwayFX: get_version says 0.x, sway itself 1.x
    readonly property var caps: ({ workspaces: true, geometry: true, thumbnails: false, groups: true, blur: fx, animations: false,
                                   monitorConfig: true, input: true, nightLight: !!tools.wlsunset, globals: false })

    function cmd(c) { I3.dispatch(c); }
    function json(args, cb) {
        const p = proc.createObject(root, { command: ["swaymsg", "-r"].concat(args) });
        p.done.connect(t => { try { cb(JSON.parse(t)); } catch (e) {} p.destroy(); });
        p.running = true;
    }
    Component {
        id: proc
        Process {
            id: p
            signal done(string text)
            stdout: StdioCollector { onStreamFinished: p.done(text) }
        }
    }

    // ---- windows: the tree's leaves ----
    property var winList: []
    property var order: []
    function walk(n, ws, out) {
        if (n.type === "workspace") ws = n;
        if (n.pid && n.type !== "workspace")
            out.push({ id: n.id, title: n.name ?? "", appId: n.app_id ?? n.window_properties?.class ?? "",
                       ws: ws && ws.name !== "__i3_scratch" ? (ws.num > 0 ? ws.num : 0) : 0,
                       x: n.rect.x, y: n.rect.y, w: n.rect.width, h: n.rect.height,
                       floating: n.type === "floating_con", hidden: !ws || ws.name === "__i3_scratch", focused: !!n.focused });
        for (const c of (n.nodes ?? []).concat(n.floating_nodes ?? [])) walk(c, ws, out);
    }
    function readTree() {
        json(["-t", "get_tree"], t => {
            const out = [];
            walk(t, null, out);
            root.winList = out;
            const f = out.find(w => w.focused);
            if (f) root.touch(f.id);
        });
    }
    Timer { id: treeT; interval: 50; onTriggered: root.readTree() }
    function touch(id) { order = [id].concat(order.filter(x => x !== id)); }

    I3IpcListener {
        subscriptions: ["window", "workspace", "input"]
        onIpcEvent: e => {
            if (e.type === "input") { root.readLayout(); return; }
            if (e.type === "workspace" && e.data?.change === "reload") { root.reloaded(); return; }
            if (e.type === "window" && e.data?.change === "focus" && e.data?.container) root.touch(e.data.container.id);
            treeT.restart();
            if (e.type === "workspace") I3.refreshWorkspaces();
        }
    }

    readonly property var focusedMon: I3.focusedMonitor
    readonly property var workspaces: I3.workspaces.values.filter(w => w.number > 0 && (!focusedMon || w.monitor === focusedMon))
        .map(w => ({ id: w.number, windows: winList.filter(x => x.ws === w.number).length }))
    readonly property int focusedWs: I3.focusedWorkspace?.number ?? 0
    readonly property int focusedCount: winList.filter(x => x.ws === focusedWs && !x.hidden).length
    readonly property var activeId: winList.find(w => w.focused)?.id ?? null
    readonly property var windows: winList.map(w => Object.assign({}, w, { recent: order.indexOf(w.id) < 0 ? 99 : order.indexOf(w.id), toplevel: toplevelOf(w) }))
    function toplevelOf(w) {
        const all = ToplevelManager.toplevels.values;
        return all.find(t => t.appId === w.appId && t.title === w.title) ?? all.find(t => t.appId === w.appId) ?? null;
    }
    readonly property var monitor: focusedMon ? { name: focusedMon.name, x: focusedMon.x, y: focusedMon.y, w: focusedMon.width, h: focusedMon.height, scale: focusedMon.scale }
                                              : { name: "", x: 0, y: 0, w: 0, h: 0, scale: 1 }

    // ---- outputs, keyboard layout ----
    property var display: ({ name: "", w: 0, h: 0, scale: 1, rates: [] })
    function readOutputs() {
        json(["-t", "get_outputs"], all => {
            const o = all.find(x => x.name.startsWith("eDP")) ?? all[0];
            if (!o) return;
            const modes = (o.modes ?? []).map(m => [m.width, m.height, Math.round(m.refresh / 1000)]);
            const cur = [o.current_mode?.width ?? o.rect.width, o.current_mode?.height ?? o.rect.height];
            const [w, h] = modes.reduce((a, b) => b[0] * b[1] > a[0] * a[1] ? b : a, cur);
            const rates = [...new Set(modes.filter(m => m[0] === w && m[1] === h).map(m => m[2]))].sort((a, b) => a - b);
            root.display = { name: o.name, w, h, scale: o.scale ?? 1, rates: rates.length ? rates : [Math.round((o.current_mode?.refresh ?? 60000) / 1000)] };
        });
    }
    Timer { id: outT; interval: 500; onTriggered: root.readOutputs() }
    function rereadDisplay() { outT.restart(); }
    property string layout: ""
    function readLayout() {
        json(["-t", "get_inputs"], all => { root.layout = all.find(i => i.type === "keyboard")?.xkb_active_layout_name ?? ""; });
    }
    Component.onCompleted: {
        json(["-t", "get_version"], v => { root.fx = /^0\./.test(v.human_readable ?? ""); });
        readTree();
        readOutputs();
        readLayout();
    }

    // ---- actions ----
    function refresh() { treeT.restart(); }
    function focusWorkspace(n) { cmd(`workspace number ${n}`); }
    function focusWindow(id) { cmd(`[con_id=${id}] focus`); }
    function moveWindow(id, n) { cmd(`[con_id=${id}] move container to workspace number ${n}`); }
    function closeWindow(id) { cmd(`[con_id=${id}] kill`); }
    function exit() { cmd("exit"); }
    function nightCmd(k) { return `wlsunset -t ${k} -T ${k + 1} -S 00:00 -s 23:59`; }
    function dpmsCmd(on) { return `swaymsg output '*' power ${on ? "on" : "off"}`; }

    // ---- the look, at runtime (a `swaymsg reload` brings the config's defaults back: Wm.reloaded re-applies) ----
    function layerRules() {
        if (!fx) return;
        for (const ns of ["rise-bar", "rise-island", "rise-quick", "rise-deck", "rise-cal", "rise-edge", "rise-buds",
                          "rise-launcher", "rise-clip", "rise-charms", "rise-mixer", "rise-vpn", "rise-overview"])
            for (const e of ["blur enable", "blur_ignore_transparent enable", "shadows disable", "corner_radius 0"])
                cmd(`layer_effects "${ns}" "${e}"`); // over IPC one effect per call
    }
    // get_version answers after the first applyLook: once SwayFX is known, its panels and the last look again
    property var lastLook: null
    onFxChanged: if (fx) { layerRules(); if (lastLook) applyLook(lastLook); }
    function applyLook(l) {
        lastLook = l;
        const c = h => "#" + h, g = l.group;
        // border, background, text, indicator, child_border
        const cs = [`client.focused ${c(l.active[0])} ${c(l.active[0])} ${c(g.bar.text)} ${c(l.active[1])} ${c(l.active[0])}`,
                    `client.focused_inactive ${c(g.bar.inactive.slice(0, 6))} ${c(g.bar.inactive.slice(0, 6))} ${c(g.bar.textInactive)} ${c(l.inactive)} ${c(l.inactive)}`,
                    `client.unfocused ${c(l.inactive)} ${c(l.bg)} ${c(g.bar.textInactive)} ${c(l.inactive)} ${c(l.inactive)}`,
                    `client.urgent ${c(l.active[1])} ${c(l.active[1])} ${c(l.bg)} ${c(l.active[1])} ${c(l.active[1])}`];
        cmd([`gaps inner all set ${l.gapsIn}`, `gaps outer all set ${Math.max(0, l.gapsOut - l.gapsIn)}`,
             `default_border pixel ${l.border}`, `default_floating_border pixel ${l.border}`, `[all] border pixel ${l.border}`,
             `font pango:${l.font} 11`, "titlebar_padding 8 4"].concat(cs).join("; "));
        // corner_radius alone only reaches windows opened later: [all] rounds the open ones too
        if (fx) cmd([`corner_radius ${l.rounding}`, `[all] corner_radius ${l.rounding}`, `shadows ${l.shadow ? "enable" : "disable"}`, `shadow_color ${c(l.shadowColor)}`,
                     "shadow_blur_radius 24", `blur ${l.blur ? "enable" : "disable"}`, "blur_radius 8", "blur_passes 2"].join("; "));
    }
    function motion(on) {}
    function applyInput(o) {
        const a = Math.max(-1, Math.min(1, o.sens));
        cmd([`input type:keyboard xkb_options "${o.kbOptions}"`, `input type:keyboard repeat_delay ${o.repeatDelay}`,
             `input type:keyboard repeat_rate ${o.repeatRate}`,
             `input type:touchpad tap ${o.tap ? "enabled" : "disabled"}`, `input type:touchpad natural_scroll ${o.natural ? "enabled" : "disabled"}`,
             `input type:touchpad dwt ${o.typingOff ? "enabled" : "disabled"}`, `input type:touchpad scroll_factor ${o.scroll}`,
             `input type:pointer pointer_accel ${a}`, `input type:pointer accel_profile ${o.flat ? "flat" : "adaptive"}`].join("; "));
    }
    function applyMonitor(name, w, h, hz, scale) {
        cmd(`output ${name} mode ${w}x${h}@${hz}Hz` + (scale ? ` scale ${scale}` : ""));
        outT.restart();
    }
}
