import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// rise · sunbreak — Hunter's Notes (狩猟帳, Super+/): every key you can press, read from the running compositor, so it is
// never out of date. Hyprland: the binds with a `description = "Group: what"` (hypr/hyprland/keybinds.lua, your user.lua);
// yours without one are listed under "yours". niri and sway: their config files. Type to filter, Esc closes.
PanelWindow {
    id: root

    property bool shown: false
    property real t: shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
    function toggle() { shown ? close() : open(); }
    function open() { shown = true; input.text = ""; input.forceActiveFocus(); read.running = true; }
    function close() { shown = false; }

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-launcher"

    // ---- the binds: [{ group, what, mods: [..], key }] ----
    property var binds: []
    Process {
        id: read
        command: ({ hyprland: ["hyprctl", "binds", "-j"], sway: ["swaymsg", "-r", "-t", "get_config"],
                    niri: ["sh", "-c", "cat ~/.config/niri/config.kdl ~/.config/rise/niri-user.kdl 2>/dev/null"] })[Wm.kind] ?? ["true"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.binds = Wm.kind === "hyprland" ? root.hypr(JSON.parse(text)) : Wm.kind === "sway" ? root.sway(JSON.parse(text).config) : Wm.kind === "niri" ? root.niri(text) : []; }
                catch (e) { console.warn("Hunter's Notes:", e); }
            }
        }
    }
    function hypr(all) {
        // user.lua is loaded after our binds: whatever comes after the last described one of ours is yours
        const last = all.map(b => b.description).lastIndexOf("Tools: Test notification");
        const out = [];
        all.forEach((b, i) => {
            const mods = [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]].filter(m => b.modmask & m[0]).map(m => m[1]);
            const mine = last >= 0 && i > last, d = b.description;
            if (!d && (!mine || b.non_consuming)) return;
            const at = d.indexOf(": ");
            out.push({ group: at > 0 ? d.slice(0, at) : "Yours", what: at > 0 ? d.slice(at + 2) : d || "no description yet", mods: /^SUPER_/.test(b.key) ? [] : mods, key: b.key });
        });
        return out;
    }
    // niri, sway: no descriptions — the shell's actions by name, the rest as the command says it
    readonly property var names: ({ launcher: "Quest Board", altar: "Hunter Status", quick: "Hunter's Kit", ward: "Hunter's Kit", settings: "Options", pact: "Wyverian Gateway (VPN)",
        quests: "Quest Log", overview: "Hunting Map", clip: "Item Box (clipboard)", charms: "Charm Pouch (emoji)", wall: "Scenery (wallpapers)", power: "Camp (power menu)",
        shot: "Snapshot", mixer: "Hunting Horn (mixer)", keys: "Hunter's Notes (this list)", switchNext: "Switch window", switchPrev: "Switch window, backwards", switchCancel: "Cancel the switch", briUp: "Brightness", briDown: "Brightness" })
    function named(combo, cmd) {
        const p = combo.split("+"), key = p.pop(), act = /rice"? do (\w+)/.exec(cmd)?.[1];
        const mods = p.map(m => ({ mod: "Super", "$mod": "Super", mod4: "Super", mod1: "Alt" })[m.toLowerCase()] ?? m);
        if (act) return { group: "Panels", what: names[act] ?? act, mods, key };
        const run = /^(exec|spawn|spawn-sh)\b/.test(cmd), what = cmd.replace(/^(exec|spawn-sh|spawn)\s+/, "").replace(/"/g, "").replace(/\$rice|\S*\/rice\b/g, "rice").replace(/^(.*workspace.*?)\s*\d+$/, "$1").replace(/([a-z])-(?=[a-z])/g, run ? "$1-" : "$1 ");
        return { group: run ? "Commands" : /workspace/.test(cmd) ? "Workspaces" : "Windows", what, mods, key };
    }
    function sway(t) { return t.split("\n").map(l => /^\s*bindsym\s+((?:--\S+\s+)*)(\S+)\s+(.+)$/.exec(l)).filter(Boolean).map(m => named(m[2], m[3])); }
    function niri(t) { return t.split("\n").map(l => /^\s*([A-Z][\w+]*)\s[^{/]*\{\s*(.+?);?\s*\}\s*$/.exec(l)).filter(Boolean).map(m => named(m[1], m[2].replace(/;$/, ""))); }

    readonly property var pretty: ({ left: "←", right: "→", up: "↑", down: "↓", return: "Enter", escape: "Esc", slash: "/", comma: ",", period: ".", minus: "−", equal: "=", backslash: "\\",
        space: "Space", super_l: "Super", page_up: "PgUp", page_down: "PgDn", prior: "PgUp", next: "PgDn", "mouse:272": "left drag", "mouse:273": "right drag",
        xf86audioraisevolume: "Vol +", xf86audiolowervolume: "Vol −", xf86audiomute: "Mute", xf86audiomicmute: "Mic", xf86audioplay: "Play", xf86audiopause: "Pause", xf86audionext: "Next", xf86audioprev: "Prev",
        xf86monbrightnessup: "Bright +", xf86monbrightnessdown: "Bright −", xf86touchpadtoggle: "Touchpad", print: "PrtSc", delete: "Del" })
    function cap(k) { return pretty[k.toLowerCase()] ?? (k.length === 1 ? k.toUpperCase() : k); }

    // one row per thing to do: its combinations with the same modifiers join (← → ↑ ↓; 1 … 0)
    readonly property var groups: {
        const q = input.text.trim().toLowerCase(), g = {};
        for (const b of binds) {
            const m = b.mods.join("+"), c = cap(b.key);
            const rows = g[b.group] = g[b.group] ?? {}, sets = rows[b.what] = rows[b.what] ?? {}; // (QML has no ??=)
            const keys = sets[m] = sets[m] ?? { mods: b.mods, keys: [] };
            if (!keys.keys.includes(c)) keys.keys.push(c);
        }
        const order = ["Yours", "Panels", "Windows", "Workspaces", "Window groups", "Apps", "Tools", "Media", "Commands"];
        const at = n => { const i = order.indexOf(n); return i < 0 ? 0.5 : i; };
        return Object.keys(g).sort((a, b) => at(a) - at(b)).map(n => ({ name: n, rows: Object.keys(g[n]).map(w => ({ what: w,
            combos: Object.values(g[n][w]).map(s => s.mods.concat(s.keys.length > 4 ? [s.keys[0] + " … " + s.keys[s.keys.length - 1]] : s.keys.length > 1 ? [s.keys.join(s.keys.every(k => /[←→↑↓]/.test(k)) ? " " : " / ")] : s.keys)) }))
            .filter(r => !q || `${n} ${r.what} ${r.combos.map(c => c.join(" ")).join(" ")}`.toLowerCase().includes(q)) })).filter(x => x.rows.length);
    }
    // three columns, each group whole, into the shortest one
    readonly property var columns: {
        const c = [[], [], []], h = [0, 0, 0];
        for (const g of groups) {
            const i = h.indexOf(Math.min(...h));
            c[i].push(g);
            h[i] += g.rows.length * 30 + 76;
        }
        return c;
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.fade(Theme.bg, 0.6 * root.t)
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Stage {
        id: stage
        Panel {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 70 + 24 * (1 - root.t)
            width: 1560
            height: Math.min(stage.height - 140, 130 + Math.max(200, flow.implicitHeight))
            opacity: root.t
            padding: 24
            tab: "Hunter's Notes"
            tabKanji: "狩猟帳"
            MouseArea { anchors.fill: parent }

            Item {
                id: head
                y: 8
                width: parent.width
                height: 46
                Rectangle { anchors.fill: parent; radius: 10; color: Theme.s2; border { width: 1; color: Theme.fade(Theme.gold, 0.4) } }
                Icon { id: lens; x: 16; anchors.verticalCenter: parent.verticalCenter; text: "\u{F0349}"; font.pixelSize: 19; color: Theme.gold }
                TextInput {
                    id: input
                    anchors { left: lens.right; leftMargin: 12; right: hint.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    color: Theme.fg
                    selectionColor: Theme.s3
                    clip: true
                    font { family: Theme.ui; pixelSize: 17 }
                    cursorDelegate: Rectangle { width: 2; color: Theme.accent }
                    Keys.onEscapePressed: root.close()
                    Keys.onUpPressed: flick.contentY = Math.max(0, flick.contentY - 90)
                    Keys.onDownPressed: flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, flick.contentY + 90))
                    Text { visible: !input.text; text: "Search a key or what it does…"; color: Theme.mute; font: input.font }
                }
                Lb { id: hint; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: "esc close"; px: 9 }
            }
            Text {
                visible: !root.groups.length
                anchors.centerIn: parent
                text: input.text ? "Nothing in the notes about that." : Wm.kind === "generic" ? "This compositor doesn't tell its keys: look in its own config." : ""
                color: Theme.mute
                font { family: Theme.ui; pixelSize: 16 }
            }
            Flickable {
                id: flick
                anchors { top: head.bottom; topMargin: 16; left: parent.left; right: parent.right; bottom: parent.bottom }
                contentHeight: flow.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Row {
                    id: flow
                    spacing: 16
                    Repeater {
                        model: root.columns
                        Column {
                            id: col
                            required property var modelData
                            width: (flick.width - 32) / 3
                            spacing: 14
                            Repeater {
                                model: col.modelData
                                Card {
                                    id: card
                                    required property var modelData
                                    width: col.width
                                    title: modelData.name
                                    kanji: ({ Yours: "我流", Panels: "画面", Windows: "窓", Workspaces: "狩場", "Window groups": "組", Apps: "道具", Tools: "技", Media: "音", Commands: "命令" })[modelData.name] ?? ""
                                    Column {
                                        width: parent.width
                                        Repeater {
                                            model: card.modelData.rows
                                            Item {
                                                id: row
                                                required property var modelData
                                                width: parent.width
                                                height: 30
                                                Text {
                                                    anchors { left: parent.left; right: combos.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                                    elide: Text.ElideRight
                                                    text: row.modelData.what
                                                    color: Theme.fg
                                                    font { family: Theme.ui; pixelSize: 14; weight: Font.Medium }
                                                }
                                                Row {
                                                    id: combos
                                                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                                    spacing: 10
                                                    Repeater {
                                                        model: row.modelData.combos.slice(0, 2)
                                                        Row {
                                                            id: combo
                                                            required property var modelData
                                                            spacing: 4
                                                            Repeater {
                                                                model: combo.modelData
                                                                Rectangle { // a key cap
                                                                    required property string modelData
                                                                    width: Math.max(24, k.implicitWidth + 14)
                                                                    height: 22
                                                                    radius: 5
                                                                    color: Theme.s2
                                                                    border { width: 1; color: Theme.fade(Theme.gold, 0.35) }
                                                                    Text { id: k; anchors.centerIn: parent; text: parent.modelData; color: Theme.hilite; font { family: Theme.ui; pixelSize: 12; weight: Font.Bold } }
                                                                }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
