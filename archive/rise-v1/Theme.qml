pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.settings

// RISE — Monster Hunter Rise / Kamura Village. Sumi ink on washi paper, gold trim like the hunter's HUD,
// one vermilion (shu) for whatever is "live" — the monster's eyes in the wallpaper — and wirebug teal for gauges.
// Palette, fonts, motion and the look of everything outside the shell (Hyprland, kitty) live here.
Singleton {
    id: root

    // ---- palette: Kamura Ink ----
    readonly property color bg: "#0E0D0C"      // sumi, behind everything
    readonly property color s1: "#161412"      // panels, bar
    readonly property color s2: "#1F1C19"      // tiles, hover
    readonly property color s3: "#34302A"      // lines, empty things
    readonly property color mute: "#5C554B"    // inactive
    readonly property color grey: "#9C9384"    // labels, secondary (aged paper)
    readonly property color fg: "#ECE4D2"      // washi, text
    readonly property color gold: "#C8A15A"    // kin: frames, ornaments, HUD trim
    readonly property color goldDim: "#6E5A35" // inner frame lines
    readonly property color red: "#C93A26"     // shu: active, focus, the one live thing
    readonly property color redDeep: "#7E2216" // seal shadow, pressed
    readonly property color teal: "#5FD0C2"    // wirebug: gauges (volume, brightness, progress)
    readonly property color ok: "#8FAE73"      // moss: charging, healthy

    // 16 ANSI for kitty, tuned to the same ink: moss, gold, indigo (ai-iro), Magnamalo violet, wirebug
    readonly property var ansi: ["#161412", "#C93A26", "#7E9A6A", "#C8A15A", "#5B7A99", "#9A6A8E", "#5FB4A9", "#CFC6B3",
                                 "#4A443C", "#E0563F", "#9DB887", "#E0C07E", "#7D9BB8", "#B888AC", "#84D6CB", "#ECE4D2"]

    // ---- type ----
    readonly property string brush: "Yuji Syuku"          // big kanji, the clock: calligraphy
    readonly property string serif: "Shippori Mincho B1"  // UI text
    readonly property string title: "Zen Antique"         // headings, numerals
    readonly property string nf: "JetBrainsMono Nerd Font" // icons, mono

    // ---- motion: a short, firm slash — fast out, no bounce; and an expressive one with slight overshoot (end-4) ----
    readonly property var slash: [0.22, 1, 0.36, 1, 1, 1]
    readonly property var expressive: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property int t: 320

    // ---- helpers ----
    readonly property string wall: Quickshell.shellPath("assets/wall.jpg")
    function url(p) { return p ? "file://" + p.split("/").map(encodeURIComponent).join("/") : ""; }
    function fade(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function hex(c) { return c.toString().slice(1, 7).toUpperCase(); }

    // kanji numerals for workspaces and dates
    readonly property var kanji: ["〇", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
    function kn(n) {
        if (n <= 10) return kanji[n];
        if (n < 20) return "十" + kanji[n - 10];
        return kanji[Math.floor(n / 10)] + "十" + (n % 10 ? kanji[n % 10] : "");
    }
    readonly property var weekdays: ["日", "月", "火", "水", "木", "金", "土"]
    function jpDate(d) { return `${kn(d.getMonth() + 1)}月${kn(d.getDate())}日 (${weekdays[d.getDay()]})`; }
    function hhmm(d) { return String(d.getHours()).padStart(2, "0") + ":" + String(d.getMinutes()).padStart(2, "0"); }

    // a hunter's greeting for the hour
    function greet(d) {
        const h = d.getHours();
        if (h < 5) return ["夜狩", "Night hunt — the moon is your lantern"];
        if (h < 11) return ["朝", "Kamura wakes. A fine morning for the hunt"];
        if (h < 15) return ["昼", "The sun is high — sharpen your blade"];
        if (h < 19) return ["夕", "Dusk on the Shrine Ruins"];
        return ["夜", "Rest well, hunter. The Rampage can wait"];
    }

    // ---- outside the shell: Hyprland and kitty. shell.qml calls apply() on start and on every config reload ----
    function hypr(lua) { Quickshell.execDetached(["hyprctl", "eval", lua]); }
    // kitty includes this file after its own colours (kitty.conf from glyph); glyph/demonshot write the same file
    FileView { id: kitty; path: Quickshell.env("HOME") + "/.config/demonshot/kitty.conf"; printErrors: false }

    function apply() {
        const r = Rules.store, g = r.game;
        const c = x => `"rgb(${hex(x)})"`;
        hypr(`hl.config({ general = { gaps_in = ${g ? 0 : r.gapsIn}, gaps_out = ${g ? 0 : r.gapsOut}, border_size = ${g ? 1 : Math.max(2, r.border)}, allow_tearing = ${g}, `
           + `col = { active_border = { colors = { ${c(red)}, ${c(gold)}, ${c(red)} }, angle = 45 }, inactive_border = ${c(s3)} } }, `
           + `decoration = { rounding = ${g ? 0 : 6}, blur = { enabled = ${Rules.blurOn} }, shadow = { enabled = ${Rules.shadowOn}, range = 22, render_power = 3, color = "rgba(000000AA)" } }, `
           + `group = { col = { border_active = ${c(gold)}, border_inactive = ${c(s3)}, border_locked_active = ${c(red)}, border_locked_inactive = ${c(mute)} }, `
           + `groupbar = { font_family = "${serif}", text_color = ${c(fg)}, col = { active = ${c(redDeep)}, inactive = ${c(s1)}, locked_active = ${c(redDeep)}, locked_inactive = ${c(s1)} } } }, `
           + `misc = { background_color = ${c(bg)} } })`);

        kitty.setText("# rise: written by Theme.apply(), do not edit by hand\n" + [
            ["window_padding_width", "22 26"],
            ["foreground", fg], ["background", s1], ["cursor", red], ["cursor_text_color", fg],
            ["selection_foreground", fg], ["selection_background", s3], ["url_color", gold],
            ["active_border_color", gold], ["inactive_border_color", s3],
            ["active_tab_foreground", fg], ["active_tab_background", redDeep],
            ["inactive_tab_foreground", grey], ["inactive_tab_background", s1], ["tab_bar_background", bg]
        ].concat(ansi.map((a, i) => ["color" + i, a])).map(([k, v]) => `${k} ${typeof v === "string" ? v : "#" + hex(v)}`).join("\n") + "\n");
        Quickshell.execDetached(["pkill", "-USR1", "-x", "kitty"]);
    }
}
