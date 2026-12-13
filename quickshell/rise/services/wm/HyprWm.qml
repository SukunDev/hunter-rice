import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Wm on Hyprland: the only file in the shell that talks to Hyprland (Quickshell.Hyprland, hyprctl, hl.* Lua)
Scope {
    id: root

    property var actions: []
    property var tools: ({}) // optional binaries that are installed (Wm)
    signal reloaded()
    signal shortcut(string name, bool down)

    readonly property var caps: ({ workspaces: true, geometry: true, thumbnails: true, groups: true, blur: true, animations: true,
                                   monitorConfig: true, input: true, nightLight: !!tools.hyprsunset, globals: true })

    // lastIpcObject comes with refresh(): geometry, workspace, focus history
    readonly property var windows: Hyprland.toplevels.values.filter(t => t.lastIpcObject && t.lastIpcObject.at).map(t => {
        const i = t.lastIpcObject;
        return { id: t.address, title: t.title, appId: i.class ?? "", ws: i.workspace?.id ?? 0,
                 x: i.at[0], y: i.at[1], w: i.size?.[0] ?? 0, h: i.size?.[1] ?? 0, floating: !!i.floating, hidden: !!i.hidden,
                 recent: i.focusHistoryID ?? 99, toplevel: t.wayland };
    })
    readonly property var workspaces: Hyprland.workspaces.values.map(w => ({ id: w.id, windows: w.toplevels.values.length }))
    readonly property int focusedWs: Hyprland.focusedWorkspace?.id ?? 0
    readonly property int focusedCount: Hyprland.focusedWorkspace?.toplevels.values.length ?? 0
    readonly property var activeId: Hyprland.activeToplevel?.address ?? null
    readonly property var monitor: {
        const m = Hyprland.focusedMonitor;
        return m ? { name: m.name, x: m.x, y: m.y, w: m.width, h: m.height, scale: m.scale } : { name: "", x: 0, y: 0, w: 0, h: 0, scale: 1 };
    }

    function lua(s) { Quickshell.execDetached(["hyprctl", "eval", s]); }
    function at(id) { return `address:0x${id}`; } // Quickshell gives the address without 0x

    function refresh() { Hyprland.refreshToplevels(); Hyprland.refreshWorkspaces(); }
    function focusWorkspace(n) { Hyprland.dispatch(`hl.dsp.focus({ workspace = "${n}" })`); }
    function focusWindow(id) { Hyprland.dispatch(`hl.dsp.focus({ window = "${at(id)}" })`); }
    function moveWindow(id, n) { Hyprland.dispatch(`hl.dsp.window.move({ workspace = "${n}", window = "${at(id)}", follow = false })`); Qt.callLater(Hyprland.refreshToplevels); }
    function closeWindow(id) { Hyprland.dispatch(`hl.dsp.window.close({ window = "${at(id)}" })`); Qt.callLater(Hyprland.refreshToplevels); }
    function exit() { Hyprland.dispatch("hl.dsp.exit()"); }
    function nightCmd(k) { return `hyprsunset -t ${k}`; }
    function dpmsCmd(on) { return `hyprctl dispatch 'hl.dsp.dpms({action = "${on ? "on" : "off"}"})'`; }

    // layer rules for our namespaces, once per config load: power fades, the rest has no compositor animation (the shell
    // animates itself); panels get a frosted blur behind their opaque parts (ignore_alpha keeps transparent areas clear)
    function layerRules() {
        lua('hl.layer_rule({ match = { namespace = "rise-power" }, animation = "fade" }); '
           + 'hl.layer_rule({ match = { namespace = "rise-(launcher|edge|island|buds|quick|home|bar|caffeine|shot|clip|charms|mixer|vpn|deck|prefs|hot|cal|wall|back|overview)" }, no_anim = true }); '
           + 'hl.layer_rule({ match = { namespace = "rise-(bar|island|quick|deck|cal|edge|buds|launcher|clip|charms|mixer|vpn|overview)" }, blur = true, ignore_alpha = 0.55 })');
    }

    // the look from Theme.apply(): colours are hex without '#', 6 digits or 8 with alpha
    function applyLook(l) {
        const c = h => `"rgb(${h})"`, ca = h => `"rgba(${h})"`, grad = (a, angle) => `{ colors = { ${c(a[0])}, ${c(a[1])} }, angle = ${angle} }`;
        const g = l.group, gb = g.bar;
        lua(`hl.config({ general = { gaps_in = ${l.gapsIn}, gaps_out = ${l.gapsOut}, border_size = ${l.border}, allow_tearing = ${l.tearing}, `
           + `col = { active_border = ${grad(l.active, 135)}, inactive_border = ${c(l.inactive)} } }, `
           + `decoration = { rounding = ${l.rounding}, blur = { enabled = ${l.blur} }, shadow = { enabled = ${l.shadow}, range = 24, render_power = 3, color = ${ca(l.shadowColor)} } }, `
           // window groups, like Sunbreak's menu tabs: a grouped window wears brass (a plain one crimson→brass), a locked
           // group crimson; the groupbar is a row of soft pills over blur (text_padding: Hyprland caps it at 22)
           + `group = { col = { border_active = ${grad(g.active, 90)}, border_inactive = ${ca(g.inactive)}, `
           + `border_locked_active = ${grad(g.lockedActive, 90)}, border_locked_inactive = ${ca(g.lockedInactive)} }, `
           + `groupbar = { enabled = true, gradients = true, blur = true, height = 20, rounding = 7, gradient_rounding = 7, `
           + `gaps_in = 4, gaps_out = 4, keep_upper_gap = true, indicator_height = 0, render_titles = true, text_padding = 12, `
           + `font_family = "${l.font}", font_size = 11, font_weight_active = "bold", font_weight_inactive = "medium", `
           + `text_color = ${c(gb.text)}, text_color_inactive = ${c(gb.textInactive)}, text_color_locked_active = ${c(gb.textLockedActive)}, text_color_locked_inactive = ${c(gb.textInactive)}, `
           + `col = { active = ${ca(gb.active)}, inactive = ${ca(gb.inactive)}, locked_active = ${ca(gb.lockedActive)}, locked_inactive = ${ca(gb.inactive)} } } }, `
           + `misc = { background_color = ${c(l.bg)} } })`);
        // motion: windows bloom in with a soft settle, workspaces glide with a fade — like ink spreading on wet paper
        lua('hl.curve("riseFlow", { type = "bezier", points = { { 0.22, 1.1 }, { 0.36, 1 } } }); '
           + 'hl.curve("riseSoft", { type = "bezier", points = { { 0.4, 0 }, { 0.2, 1 } } }); '
           + 'hl.animation({ leaf = "windowsIn", enabled = true, speed = 5, bezier = "riseFlow", style = "popin 85%" }); '
           + 'hl.animation({ leaf = "windowsOut", enabled = true, speed = 3.5, bezier = "riseSoft", style = "popin 92%" }); '
           + 'hl.animation({ leaf = "windowsMove", enabled = true, speed = 5, bezier = "riseFlow" }); '
           + 'hl.animation({ leaf = "workspaces", enabled = true, speed = 6, bezier = "riseFlow", style = "slidefadevert 14%" }); '
           + 'hl.animation({ leaf = "layersIn", enabled = true, speed = 4.5, bezier = "riseFlow", style = "popin 94%" }); '
           + 'hl.animation({ leaf = "layersOut", enabled = true, speed = 3.5, bezier = "riseSoft", style = "fade" }); '
           + 'hl.animation({ leaf = "border", enabled = true, speed = 8, bezier = "riseSoft" })');
    }
    function motion(on) { lua(`hl.config({ animations = { enabled = ${on} } })`); }
    function applyInput(o) {
        lua(`hl.config({ input = { kb_options = "${o.kbOptions}", repeat_delay = ${o.repeatDelay}, repeat_rate = ${o.repeatRate}, `
           + `sensitivity = ${o.sens}, accel_profile = "${o.flat ? "flat" : "adaptive"}", touchpad = { natural_scroll = ${o.natural}, `
           + `tap_to_click = ${o.tap}, disable_while_typing = ${o.typingOff}, scroll_factor = ${o.scroll} } } })`);
    }

    // the main display isn't hard-coded, as in caelestia: the built-in one (eDP), or else the first; its native mode is the
    // largest it offers, the rates those of that mode. Re-read after a change (auto scale: see what Hyprland picked)
    property var display: ({ name: "", w: 0, h: 0, scale: 1, rates: [] })
    Process {
        id: monProc
        running: true
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = JSON.parse(text), m = all.find(x => x.name.startsWith("eDP")) ?? all[0];
                if (!m) return;
                const modes = m.availableModes.map(s => /(\d+)x(\d+)@([\d.]+)/.exec(s)).filter(Boolean).map(r => [+r[1], +r[2], Math.round(+r[3])]);
                const [w, h] = modes.reduce((a, b) => b[0] * b[1] > a[0] * a[1] ? b : a, [m.width, m.height]);
                const rates = [...new Set(modes.filter(r => r[0] === w && r[1] === h).map(r => r[2]))].sort((a, b) => a - b);
                root.display = { name: m.name, w, h, scale: m.scale, rates: rates.length ? rates : [Math.round(m.refreshRate)] };
            }
        }
    }
    Timer { id: monReread; interval: 500; onTriggered: monProc.running = true }
    function rereadDisplay() { monReread.restart(); }
    function applyMonitor(name, w, h, hz, scale) {
        lua(`hl.monitor({ output = "${name}", mode = "${w}x${h}@${hz}", position = "auto", scale = ${scale || '"auto"'} })`);
        monReread.restart();
    }

    // keyboard layout: the main keyboard's at start, then the activelayout event
    property string layout: ""
    Process {
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector { onStreamFinished: root.layout = JSON.parse(this.text).keyboards.find(k => k.main)?.active_keymap ?? "" }
    }
    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (e.name === "activelayout") root.layout = e.data.slice(e.data.lastIndexOf(",") + 1);
            // saving any hypr file or `hyprctl reload` brings back the config's defaults: apply ours again.
            // hyprctl eval sends no configreloaded, so there is no loop
            else if (e.name === "configreloaded") root.reloaded();
        }
    }

    // the shell's actions as Hyprland globals, shell:<name> (hypr/hyprland/keybinds.lua binds them)
    Instantiator {
        model: root.actions
        delegate: GlobalShortcut {
            required property string modelData
            appid: "shell"
            name: modelData
            onPressed: root.shortcut(modelData, true)
            onReleased: root.shortcut(modelData, false)
        }
    }
}
