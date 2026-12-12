pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// rise: the window manager, whichever it is. The shell asks Wm, never the compositor: windows, workspaces, the focused
// monitor, focus/move/close, the look of borders and groups, monitor and input settings, the keyboard layout, and the
// shell's shortcuts. One backend does the talking (services/wm/): HyprWm on Hyprland, GenericWm anywhere else (windows
// from foreign-toplevel, nothing more). RISE_WM=generic forces the generic one, for testing on Hyprland.
// `caps` says what the backend can do; panels hide what it can't.
Singleton {
    id: root

    readonly property string kind: {
        const forced = Quickshell.env("RISE_WM");
        if (forced) return forced;
        if (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")) return "hyprland";
        if (Quickshell.env("NIRI_SOCKET")) return "niri";
        if (Quickshell.env("SWAYSOCK")) return "sway";
        return "generic";
    }

    // the shell's actions (shell.qml registers them once): on Hyprland each one is also a global, shell:<name>.
    // The lock process registers none, so it never steals them
    property var actions: []

    // optional helpers some backends use, if installed: night light, display modes, screens off
    property var tools: ({})
    Process {
        running: true
        command: ["sh", "-c", "for b in hyprsunset wlsunset wlr-randr wlopm; do command -v $b >/dev/null && echo $b; done"]
        stdout: StdioCollector { onStreamFinished: { const t = {}; for (const b of text.split("\n").filter(Boolean)) t[b] = true; root.tools = t; } }
    }

    property QtObject b: null
    Component.onCompleted: {
        const file = ({ hyprland: "wm/HyprWm.qml", niri: "wm/NiriWm.qml", sway: "wm/SwayWm.qml" })[kind] ?? "wm/GenericWm.qml";
        const c = Qt.createComponent(Qt.resolvedUrl(file));
        if (c.status !== Component.Ready) { console.warn("Wm:", c.errorString()); return; }
        const o = c.createObject(root);
        o.actions = Qt.binding(() => root.actions);
        o.tools = Qt.binding(() => root.tools);
        o.reloaded.connect(root.reloaded);
        o.shortcut.connect(root.shortcut);
        b = o;
    }

    // { workspaces (windows know theirs), workspaceList (only the list: ext-workspace), geometry, thumbnails, groups, blur, animations, monitorConfig, input, nightLight, globals }
    readonly property var caps: b?.caps ?? ({})
    // [{ id, title, appId, ws, x, y, w, h, floating, hidden, recent, toplevel }] — id is opaque; recent: 0 = focused last
    readonly property var windows: b?.windows ?? []
    readonly property var workspaces: b?.workspaces ?? [] // [{ id, windows }]
    readonly property int focusedWs: b?.focusedWs ?? 0
    readonly property int focusedCount: b?.focusedCount ?? 0 // windows on the focused workspace
    readonly property var activeId: b?.activeId ?? null
    readonly property var monitor: b?.monitor ?? ({ name: "", x: 0, y: 0, w: 0, h: 0, scale: 1 }) // the focused one
    // the main display for Options: { name, w, h, scale, rates } (native mode, refresh rates it offers)
    readonly property var display: b?.display ?? ({ name: "", w: 0, h: 0, scale: 1, rates: [] })
    readonly property string layout: b?.layout ?? "" // keyboard layout, full name ("English (US)")

    signal reloaded()                          // the compositor reloaded its config: apply our look again
    signal shortcut(string name, bool down)    // a shell action fired from the compositor

    function refresh() { b?.refresh(); }
    function focusWorkspace(n) { b?.focusWorkspace(n); }
    function focusWindow(id) { b?.focusWindow(id); }
    function moveWindow(id, n) { b?.moveWindow(id, n); }
    function closeWindow(id) { b?.closeWindow(id); }
    function exit() { b?.exit(); }
    function dpmsCmd(on) { return b?.dpmsCmd(on) ?? ""; } // a shell command for hypridle; "" — no dpms here
    function nightCmd(k) { return b?.nightCmd(k) ?? ""; } // a shell command keeping the screen at k kelvin
    function layerRules() { b?.layerRules(); }
    function applyLook(look) { b?.applyLook(look); }
    function applyMonitor(name, w, h, hz, scale) { b?.applyMonitor(name, w, h, hz, scale); } // scale 0 — auto
    function rereadDisplay() { b?.rereadDisplay(); }
    function applyInput(o) { b?.applyInput(o); }
    function motion(on) { b?.motion(on); }
}
