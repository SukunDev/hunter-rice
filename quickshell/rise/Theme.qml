pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.settings
import "schemes.js" as Schemes

// glyph: чёрный, белые точки, один красный. Палитра, шрифты, движение, состояние (тема, тишина) и вид hypr/kitty — здесь
Singleton {
    id: root

    // состояние переживает перезапуск, его же читает лок (отдельный процесс)
    readonly property alias state: st
    // цвет — откуда (лаунчер → style, настройки → STYLE), как scheme в caelestia: nothing — чёрный, белый и красный; wall —
    // из тона обоев по варианту, как dynamic в caelestia (tonal spot, fruit salad… — schemes.js); scheme — готовая палитра, тема
    // у неё своя. Палитра — { light, c: серые по ролям ниже, accent, red, ansi: 16 цветов kitty }
    readonly property var pal: make({})
    readonly property bool light: pal.light

    // светлая тема — та же раскладка, серые наоборот; красный не меняется
    // rise · sunbreak: Elgado Night — midnight navy, moon silver, parchment. Light theme: parchment and ink
    readonly property var glyphDark: ["#090B12", "#10131D", "#181C2A", "#272C3F", "#4A506B", "#8C91A7", "#E8E4D8"]
    readonly property var glyphLight: ["#E3DED2", "#F2EEE5", "#E9E4D8", "#D1CABA", "#A9A08C", "#5E5A66", "#14161F"]
    readonly property var greys: pal.c
    readonly property color bg: greys[0]   // фон, обои
    readonly property color s1: greys[1]   // бар, панели
    readonly property color s2: greys[2]   // плитки, выкл.
    readonly property color s3: greys[3]   // линии, погасшие точки
    readonly property color mute: greys[4] // неактивное
    readonly property color grey: greys[5] // метки, вторичное
    readonly property color fg: greys[6]   // текст, вкл., фокус
    readonly property color ink: light ? s1 : bg // текст на белой плитке
    readonly property color accent: pal.accent // максимум одна вещь на экране, и только «живое»
    readonly property color red: pal.red       // тревога: батарея, критическое, не тот пароль
    readonly property color nothingRed: "#C72A5C" // Qurio crimson-magenta (Sunbreak's anomaly pink, deepened) — the one live thing
    readonly property color redDeep: Qt.darker(accent, 1.7) // seal shadow, pressed
    readonly property color gold: light ? "#94702F" : "#C9A35B"   // Elgado brass: rims, filigree (decor only, never a state)
    readonly property color goldDim: light ? "#BFA36B" : "#5E4D2E"
    readonly property color silver: light ? "#5E6478" : "#C3C9D6" // moonlight
    readonly property color glow: light ? "#D23A70" : "#FF5C93"   // qurio glow
    readonly property color health: light ? "#4E8F2C" : "#7CC94F" // MH health green
    readonly property color stamina: light ? "#A07A12" : "#E8C547" // MH stamina yellow
    readonly property color hilite: light ? "#8A6A12" : "#EAD37C" // MH yellow: highlighted text and values
    readonly property color teal: light ? "#2F7FA8" : "#7CC3E8"   // Lunagaron ice: gauges
    readonly property color scrim: fade(bg, light ? 0.8 : 0.74)

    readonly property string dot: "Cinzel"                 // numerals, titles: Sunbreak gothic capitals
    readonly property string ui: "Zen Maru Gothic"   // soft, rounded UI text
    readonly property string mono: "Zen Maru Gothic"  // labels — MH menus use a rounded gothic, white, bold
    readonly property string nf: "JetBrainsMono Nerd Font" // icons
    readonly property string brush: "Yuji Syuku"         // kanji accents only — decoration, never function

    // холст макета 1920×1080 → экран. ponytail: по первому экрану; мониторы разного размера — считать от screen окна
    readonly property real s: {
        const sc = Quickshell.screens[0];
        return sc ? Math.min(sc.width / 1920, sc.height / 1080) : 1;
    }

    // glide: ease-out-quart, без перелёта — как bezier glide в hypr
    readonly property var glide: [0.3, 1.12, 0.4, 1, 1, 1] // rise: a soft settle, the faintest overshoot — fluid, not stiff
    readonly property var calm: [0.4, 0, 0.2, 1, 1, 1]     // no overshoot: fades, colours
    readonly property int t: 420

    // обои рисуются из копии под экран (её делает пикер, magick): оригинал бывает png на 40 МБ, грузился бы секунды.
    // ponytail: копии нет (кэш стёрли, путь вписан руками) — пусто, сетка и шар, пока не открыть пикер
    readonly property string wallCache: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/rise/walls"
    function wallSrc(p) { return p ? `${wallCache}/${p.slice(p.lastIndexOf("/") + 1)}.jpg` : ""; }
    function url(p) { return p ? "file://" + p.split("/").map(encodeURIComponent).join("/") : ""; }

    // ---- тона обоев: до четырёх на выбор, как в android. Они в glyph.json: лок (отдельный процесс) берёт готовые и не мигает
    // красным ----
    readonly property var tones: st.wall ? st.tones : []
    function hueName(c) {
        const h = Qt.color(c).hslHue * 360;
        return ["red", "orange", "yellow", "green", "teal", "blue", "violet", "pink", "red"][[15, 40, 65, 160, 195, 250, 290, 335, 361].findIndex(x => h < x)];
    }
    // палитра, какой она была бы при st с заменой o ({ paint, scheme, at, variant, light }): ею живёт шелл (o пустое), её же
    // показывают образцы STYLE. Тонов нет (серые обои, нет картинки) — nothing
    function make(o) {
        const k = Object.assign({ paint: st.paint, scheme: st.scheme, at: st.paintAt, variant: st.variant, light: st.light }, o);
        if (k.paint === "scheme") return Schemes.ALL.find(p => p.id === k.scheme) ?? Schemes.ALL[0];
        // 16 ANSI glyph: в светлой 0↔15 и 7↔8, чтобы белое не терялось на белом
        const base = { light: k.light, c: k.light ? glyphLight : glyphDark, accent: nothingRed, red: nothingRed,
                       ansi: k.light ? [15, 1, 2, 3, 4, 5, 6, 8, 7, 9, 10, 11, 12, 13, 14, 0].map(i => ansi[i]) : ansi };
        const src = tones[Math.min(k.at, tones.length - 1)];
        return k.paint === "wall" && src ? Schemes.dynamic(src, k.variant, base) : base;
    }
    // тема: у палитры — она сама или пара из её группы (mocha → latte, dawn → main); пары нет (nord, dracula…) — темы не
    // меняем, иначе st.light разошёлся бы с экраном и всплыл при смене источника
    function pair(l) { return st.paint !== "scheme" ? null : pal.light === l ? pal : Schemes.ALL.find(x => x.group === pal.group && x.light === l) ?? null; }
    function setLight(l) {
        const p = pair(l);
        if (st.paint === "scheme" && !p) return;
        if (p) st.scheme = p.id;
        st.light = l;
    }
    // выбор для лаунчера (style) и настроек (STYLE): блоки { head, items: [{ name, pal, fill, dot, now, run }] }; pal — палитра,
    // если выбрать, fill — круг-образец, dot — круг поменьше в нём (акцент), now — стоит сейчас. Сначала откуда цвет, под ним —
    // что у этого источника: тона обоев и варианты или палитры по группам; в конце тема
    readonly property var styles: {
        const set = (k, v) => () => st[k] = v, at = Math.min(st.paintAt, tones.length - 1);
        const it = (name, p, now, run, fill) => ({ name, pal: p, fill: fill ?? p.c[1], dot: p.accent, now, run });
        const own = st.paint === "wall" ? [
            { head: "tones", items: tones.map((t, i) => it(hueName(t), make({ at: i }), at === i, set("paintAt", i), t)) },
            // круг — серый mute варианта (видно, в какой цвет ушли серые), в нём акцент; amount — доля цвета, по порядку
            { head: "variant", items: tones.length ? Schemes.VARIANTS.map((v, i) => {
                const p = make({ variant: v.id });
                return Object.assign(it(v.name, p, st.variant === v.id, set("variant", v.id), p.c[4]), { amount: i / (Schemes.VARIANTS.length - 1) });
            }) : [] }
        ] : st.paint === "scheme" ? Schemes.GROUPS.map(g => ({ head: g, items: Schemes.ALL.filter(p => p.group === g).map(p =>
            Object.assign(it(p.name, p, st.scheme === p.id, () => { st.scheme = p.id; st.light = p.light; }), { extra: g })) })) : [];
        return [{ head: "source", items: [
            it("elgado", make({ paint: "" }), !st.paint || st.paint === "wall" && !tones.length, set("paint", ""), nothingRed),
            it("wallpaper", make({ paint: "wall" }), st.paint === "wall" && !!tones.length, set("paint", "wall"), tones[0]),
            it("palette", make({ paint: "scheme" }), st.paint === "scheme", set("paint", "scheme"))
        ] }].concat(own.filter(b => b.items.length), [
            { head: "theme", items: [["dark", false], ["light", true]].map(([n, l]) => it(n, make({ light: l, scheme: pair(l)?.id ?? st.scheme }),
                light === l, () => setLight(l))) }
        ]);
    }
    // как score в material you, только проще: квантайзер режет картинку на 16 равных по площади кусков и отдаёт средний цвет
    // каждого. Голосуют сочные (цветность — max − min каналов — больше 0.12; ниже побеждают большие блёклые заливки, а не цвет
    // картинки): впереди оттенок, которого больше (±15°), среди своих — самый сочный. Дальше — до трёх других, не ближе 30°
    // друг к другу. Сочных нет — тонов нет, остаётся красный. Зовёт квантайзер в shell.qml (не здесь: Theme грузит и лок)
    function pick(cols) {
        const ch = c => c.hsvSaturation * c.hsvValue, d = (a, b) => Math.abs((a.hsvHue - b.hsvHue + 1.5) % 1 - 0.5);
        const all = Array.from(cols), live = all.filter(c => ch(c) > 0.12);
        const score = c => 0.7 * live.filter(o => d(o, c) < 1 / 24).length / all.length + 0.3 * ch(c);
        const out = [];
        for (const c of live.sort((a, b) => score(b) - score(a)))
            if (out.length < 4 && out.every(o => d(o, c) >= 1 / 12)) out.push(c);
        return out.map(c => c.toString());
    }
    // яркость, относительная, как в WCAG
    function lum(c) { c = Qt.lighter(c, 1); const f = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b); }
    // что писать поверх цвета c: чёрное или белое, где контраст больше (порог яркости 0.18 — по WCAG)
    function on(c) { return lum(c) > 0.18 ? "#000000" : "#FFFFFF"; }

    function fade(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    // радиус угла панели, плитки, пилюли — по настройке corners (prefs → WINDOWS → panels): 0 прямые, 100 как задумано
    function corner(px) { return px * st.corners / 100; }
    // часы по настройке 12/24: «09» или «9»
    function hh(d) { const h = d.getHours(); return st.clock24 ? String(h).padStart(2, "0") : String(h % 12 || 12); }
    function hex(c) { return c.toString().slice(1, 7).toUpperCase(); }

    readonly property string riceState: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/rice"
    // как в Rules: apply() на старте должен видеть glyph.json, а не умолчания
    Component.onCompleted: stateFile.waitForJob()

    FileView {
        id: stateFile
        path: root.riceState + "/rise.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        // запись — раз в конце хода: writeAdapter() на каждое поле подряд путает соседние
        onAdapterUpdated: Qt.callLater(stateFile.writeAdapter)
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter(); }

        JsonAdapter {
            id: st
            property bool light: false
            property string paint: ""     // откуда цвет: пусто — nothing, wall — обои, scheme — палитра
            property string scheme: "mocha" // какая палитра, id из schemes.js
            property int paintAt: 0       // какой из тонов обоев
            property var tones: []        // тона обоев, их пишет квантайзер; пусто — серые обои или нет картинки
            property string variant: "tonalspot" // как тон обоев становится палитрой, id из schemes.js (VARIANTS)
            property bool dnd: false  // новые не показываются, критические — всегда
            property int unread: 0    // для лока
            // ---- то, что крутят настройки (prefs) ----
            property var widgets: ["weather", "calendar", "cpu", "player", "buds", "system"] // бенто дома по порядку, см. kinds
            property bool clock24: true
            property bool blink: true      // двоеточие часов мигает
            property string name: ""       // в приветствии; пусто — $USER
            property bool grid: true       // сетка точек на обоях
            property bool orb: true        // полутоновый шар
            // обои (пикер wall/Walls, рисует components/Wall): путь к картинке; пусто — сетка и шар. Папку пикера можно сменить здесь
            property string wall: Quickshell.shellPath("assets/walls/magnamalo-dusk.jpg") // rise: hunters facing Magnamalo at dusk by default (assets/walls has four)
            property string wallDir: ""    // пусто — ~/Pictures/Wallpapers
            property int wallLook: 2       // rise: 0 ink wash, 1 mono, 2 colour (default: keep the painting's own colours)
            property real wallLum: 0.3     // rise: mean luminance of the wallpaper (shell.qml) — bright walls get dimmed / shaded more
            property int wallPitch: 10     // шаг точек, px
            property int wallBright: 85    // %, от фона до картинки
            property string gif: ""        // гифка плитки-кота (services/Gifs), путь; пусто — первая в папке
            property string gifDir: ""     // пусто — ~/Pictures/Gifs
            property int rounding: 20      // окна hypr
            property int corners: 100      // углы панелей шелла, % от своих; круги остаются кругами (Theme.corner)
            property bool edges: true      // Glyph-полосы по краям (громкость/яркость, вспышки, прогресс)
            property int briSteps: 20      // яркость с клавиш: делений на шкалу, 40/20/10 — шаг 2.5/5/10 %
            property bool quickHover: true // быстрые настройки по наведению на правый край
            property bool deckHover: true  // deck — панель снизу по центру, вылезает по наведению на край
            property var deck: ["clock", "weather", "perf", "net", "media"] // её секции по порядку, см. decks
            property var bar: ["layout", "wifi", "bluetooth", "sound", "notes", "battery", "mode", "power"] // трей бара сверху вниз, см. bars
            property bool barTitle: true   // заголовок окна столбиком в баре
            property string barAt: "top" // left или top; за баром едут календарь, карточка батареи, дом, остров и вспышка Glyph
            // запись (quick/Rec, Sys.recArgs)
            property int recArea: 0        // 0 весь монитор, 1 область (slurp)
            property int recAudio: 0       // 0 без звука, 1 система, 2 микрофон, 3 оба одной дорожкой
            property int recFps: 60
            property int recQuality: 2     // medium, high, very_high, ultra
            property bool recCursor: true
        }
    }

    // rise · sunbreak: the bar is always the hanging scroll on the left — keep the state saying so, so popups
    // (calendar, buds…) place themselves beside it
    Binding { target: st; property: "barAt"; value: "left" }

    // kanji numerals and weekdays — decoration on the scroll bar and the home inscription (the arabic value is always shown too)
    // 0 dark … 1 bright wallpaper, by its mean luminance: drives the adaptive dimming (Wall) and the home shade
    readonly property real wallBright: Math.max(0, Math.min(1, (st.wallLum - 0.32) / 0.4))

    // Hyprland layer rules for our namespaces — glyph has the same for glyph-*. Once per config load (shell.qml hypr()):
    // power fades, the rest has no compositor animation (the shell animates itself); panels get a frosted blur behind
    // their opaque parts (ignore_alpha keeps the transparent areas of full-screen layers clear)
    function layerRules() {
        hypr('hl.layer_rule({ match = { namespace = "rise-power" }, animation = "fade" }); '
           + 'hl.layer_rule({ match = { namespace = "rise-(launcher|edge|island|buds|quick|home|bar|caffeine|shot|clip|charms|vpn|deck|prefs|hot|cal|wall|back|overview)" }, no_anim = true }); '
           + 'hl.layer_rule({ match = { namespace = "rise-(bar|island|quick|home|deck|cal|edge|buds|launcher|clip|charms|vpn|overview)" }, blur = true, ignore_alpha = 0.55 })');
    }
    readonly property var kanjiDigits: ["〇", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
    function kn(n) {
        n = Math.floor(n);
        if (n <= 10) return kanjiDigits[n];
        if (n < 20) return "十" + kanjiDigits[n - 10];
        return kanjiDigits[Math.floor(n / 10)] + "十" + (n % 10 ? kanjiDigits[n % 10] : "");
    }
    readonly property var kanjiDays: ["日", "月", "火", "水", "木", "金", "土"]

    // виджеты бенто: id → ширина в ячейках (сетка 3 колонки × 3 ряда по 220). Не влезло — не показывается
    readonly property var kinds: ({ weather: 1, calendar: 1, cpu: 1, ram: 1, gpu: 1, disk: 1, battery: 1, buds: 1, player: 2, system: 3, cat: 1, cava: 1 })
    // секции deck
    readonly property var decks: ["clock", "weather", "perf", "net", "media", "quests"]
    // трей бара
    readonly property var bars: ["layout", "wifi", "bluetooth", "sound", "notes", "battery", "mode", "power", "cat"]

    // ---- вид всего, что вне шелла. Зовёт только shell.qml: на старте, при смене темы и цвета ----
    // hypr наследует demonshot: монитор, ввод, простой, ночник и движение ставит его же Rules (shell.qml), анимации — из
    // конфига hypr. Отсюда — зазоры/рамка/blur/тени из его rules.json, а свои у glyph — цвета рамок, тени, групп, фон и
    // скругление 20 (без них остались бы красные свечение и группы demonshot из hypr/variables.lua).
    // Обратно к demonshot: `rice switch` делает hyprctl reload, его applyAll перекрасит
    function hypr(lua) { Quickshell.execDetached(["hyprctl", "eval", lua]); }

    // kitty подключает этот файл после своих цветов (include в kitty.conf); demonshot пишет туда же свою палитру
    FileView { id: kitty; path: Quickshell.env("HOME") + "/.config/demonshot/kitty.conf"; printErrors: false }
    // 16 ANSI из концепта: пастель только терминалу. Светлая тема их переставляет (make)
    readonly property var ansi: ["#10131D", "#C72A5C", "#7FA77A", "#C9A35B", "#6F94C8", "#9C5B9A", "#6FB8C9", "#C3C9D6",
                                 "#4A506B", "#FF5C93", "#9FC79A", "#E2C27E", "#93B4E0", "#C080BE", "#97D6E4", "#E8E4D8"]

    function apply() {
        // игровой режим (Rules.store.game) — поверх настроек, как ultra: рамка 1, без зазоров и скругления, tearing для
        // окон с immediate (игры, hyprland/rules.lua). Вышли — свои значения вернутся, allow_tearing — false, как в general.lua
        const r = Rules.store, g = r.game;
        const c = x => `"rgb(${hex(x)})"`;
        const ca = (x, aa) => `"rgba(${hex(x)}${aa})"`;
        // тень: в тёмной — еле заметное белое свечение, в светлой — мягкая чёрная
        const shadow = light ? "rgba(1C181433)" : "rgba(000000B0)"; // a soft ink shadow
        hypr(`hl.config({ general = { gaps_in = ${g ? 0 : r.gapsIn}, gaps_out = ${g ? 0 : r.gapsOut}, border_size = ${g ? 1 : r.border}, allow_tearing = ${g}, `
           + `col = { active_border = { colors = { ${c(accent)}, ${c(gold)} }, angle = 135 }, inactive_border = ${c(s3)} } }, `
           + `decoration = { rounding = ${g ? 0 : st.rounding}, blur = { enabled = ${Rules.blurOn} }, shadow = { enabled = ${Rules.shadowOn}, range = 24, render_power = 3, color = "${shadow}" } }, `
           // window groups, like Sunbreak's menu tabs: a grouped window wears brass (a plain one wears crimson→brass), a locked
           // group crimson; the groupbar is a row of soft pills over blur — the chosen tab qurio crimson with cream bold text,
           // the rest midnight navy with silver, a locked group's chosen tab brass with dark text; each tab a vertical sheen.
           // The ornaments on top (corner hooks, diamonds) are drawn by groupdeco/GroupDeco.qml; text_padding keeps a long
           // title clear of the diamonds at each end of a tab (they sit 8–15 px in; Hyprland caps it at 22)
           + `group = { col = { border_active = { colors = { ${c(hilite)}, ${c(gold)} }, angle = 90 }, border_inactive = ${ca(goldDim, "CC")}, `
           + `border_locked_active = { colors = { ${c(accent)}, ${c(redDeep)} }, angle = 90 }, border_locked_inactive = ${ca(redDeep, "CC")} }, `
           + `groupbar = { enabled = true, gradients = true, blur = true, height = 20, rounding = 7, gradient_rounding = 7, `
           + `gaps_in = 4, gaps_out = 4, keep_upper_gap = true, indicator_height = 0, render_titles = true, text_padding = 22, `
           + `font_family = "${ui}", font_size = 11, font_weight_active = "bold", font_weight_inactive = "medium", `
           + `text_color = ${c(fg)}, text_color_inactive = ${c(silver)}, text_color_locked_active = ${c(bg)}, text_color_locked_inactive = ${c(silver)}, `
           + `col = { active = { colors = { ${ca(glow, "F0")}, ${ca(accent, "F0")}, ${ca(redDeep, "F0")} }, angle = 90 }, `
           + `inactive = { colors = { ${ca(s3, "EE")}, ${ca(s2, "EE")} }, angle = 90 }, `
           + `locked_active = { colors = { ${ca(hilite, "F0")}, ${ca(gold, "F0")} }, angle = 90 }, `
           + `locked_inactive = { colors = { ${ca(s3, "EE")}, ${ca(s2, "EE")} }, angle = 90 } } } }, `
           + `misc = { background_color = ${c(bg)} } })`);
        // motion: windows bloom in with a soft settle, workspaces glide with a fade — like ink spreading on wet paper.
        // Only at runtime: `rice switch glyph` reloads hypr and glyph's own curves come back
        hypr('hl.curve("riseFlow", { type = "bezier", points = { { 0.22, 1.1 }, { 0.36, 1 } } }); '
           + 'hl.curve("riseSoft", { type = "bezier", points = { { 0.4, 0 }, { 0.2, 1 } } }); '
           + 'hl.animation({ leaf = "windowsIn", enabled = true, speed = 5, bezier = "riseFlow", style = "popin 85%" }); '
           + 'hl.animation({ leaf = "windowsOut", enabled = true, speed = 3.5, bezier = "riseSoft", style = "popin 92%" }); '
           + 'hl.animation({ leaf = "windowsMove", enabled = true, speed = 5, bezier = "riseFlow" }); '
           + 'hl.animation({ leaf = "workspaces", enabled = true, speed = 6, bezier = "riseFlow", style = "slidefadevert 14%" }); '
           + 'hl.animation({ leaf = "layersIn", enabled = true, speed = 4.5, bezier = "riseFlow", style = "popin 94%" }); '
           + 'hl.animation({ leaf = "layersOut", enabled = true, speed = 3.5, bezier = "riseSoft", style = "fade" }); '
           + 'hl.animation({ leaf = "border", enabled = true, speed = 8, bezier = "riseSoft" })');

        kitty.setText("# rise: пишет Theme.apply(), руками не править\n" + [
            ["font_family", "JetBrainsMono Nerd Font"], ["window_padding_width", "22 26"], ["cursor_trail", "0"],
            ["foreground", fg], ["background", s1], ["cursor", accent], ["cursor_text_color", s1],
            ["selection_foreground", fg], ["selection_background", s3], ["url_color", gold],
            ["active_border_color", gold], ["inactive_border_color", s3],
            ["active_tab_foreground", ink], ["active_tab_background", fg],
            ["inactive_tab_foreground", grey], ["inactive_tab_background", s1], ["tab_bar_background", bg]
        ].concat(pal.ansi.map((c, i) => ["color" + i, c])).map(([k, v]) => `${k} ${typeof v === "string" ? v : v.toString().slice(0, 7).toUpperCase()}`).join("\n") + "\n");
        Quickshell.execDetached(["pkill", "-USR1", "-x", "kitty"]);
    }

    // gtk и qt — только при смене цвета (shell.qml): apply() зовут и на каждый шаг кольца скругления. Шаблоны — свои term/
    // (тёмная палитра glyph): её цвета в них меняются на цвета тех же ролей в палитре (серые, красный, у qt ещё
    // зелёный/жёлтый/синий… из ansi), копии — в riceState/glyph, ссылки ~/.config/… — на копии. Менять нечего — обратно на
    // term/, как ставит rice. Настоящий файл (не ссылку) не трогаем, как rice. Подмена в два прохода через @n@: цвет палитры
    // может совпасть с цветом glyph, что заменяется следом. gtk и qt берут цвета при следующем запуске: свой gtk.css gtk читает
    // один раз, дёрнуть тему не помогает (проверено на gtk 3 и 4).
    // ponytail: светлая тема здесь тёмная — база gtk тёмная (adw-gtk3-dark): у обоев — тот же вариант в тёмной, у палитр —
    // тёмная пара (latte → mocha), у nothing — glyph; светлой — менять ещё gtk-theme и color-scheme. btop не красим — его папка
    // ссылкой целиком в репо, копию некуда деть; понадобится — color_theme путём до копии
    function apps() {
        const from = glyphDark.concat(ansi.slice(1, 7));
        const p = pal.light ? pair(false) ?? make({ light: false }) : pal;
        const to = p.c.concat([p.red], p.ansi.slice(2, 7));
        const pairs = from.map((c, i) => [c, "#" + hex(Qt.lighter(to[i], 1))]).filter(([a, b]) => a !== b);
        const sed = pairs.map(([a], i) => ["-e", `s/${a}/@${i}@/gI`]).concat(pairs.map(([, b], i) => ["-e", `s/@${i}@/${b}/g`])).reduce((x, y) => x.concat(y), []);
        Quickshell.execDetached(["bash", "-c", `t=$1 o=$2; shift 2
for f in gtk-3.0/gtk.css gtk-4.0/gtk.css qtengine.colors; do
    l=$HOME/.config/$f
    [ -L "$l" ] || [ ! -e "$l" ] || continue
    if [ $# -gt 0 ]; then mkdir -p "$(dirname "$o/$f")" && sed "$@" "$t/$f" > "$o/$f" && ln -sfn "$o/$f" "$l"; else ln -sfn "$t/$f" "$l"; fi
done`,
            "bash", Quickshell.shellPath("term"), riceState + "/rise"].concat(sed));
    }
}
