pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.services

// house rules: ~/.config/rise/rules.json (copied once from glyph's ~/.config/demonshot by `rice start`) — единственный источник правды для настроек.
// Правка из Settings пишет файл (writeAdapter) и сама зовёт нужный apply. applyAll зовёт только shell.qml на старте:
// лок (lock.qml) тоже читает Theme → Rules, но ничего не применяет
Singleton {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/.config/rise"
    readonly property alias store: adapter

    // восемь цветов в порядке Theme: void crypt wine plum rose crimson ash bone
    readonly property var palettes: [
        { name: "Demon's Shot", what: "blood & bone", c: ["#0D0B0E", "#151116", "#2B1820", "#4A2236", "#B8487A", "#C7303D", "#7A6870", "#E9DFDD"] },
        { name: "Absinthe", what: "green fairy", c: ["#0B0D0B", "#121612", "#1E2A1F", "#2F4630", "#A9B85A", "#7CC24A", "#6E7A6C", "#E3E6D8"] },
        { name: "Nightshade", what: "poison bloom", c: ["#0C0B10", "#131119", "#221A30", "#3A2852", "#8E6BD8", "#B04BD6", "#706A80", "#E4DFEA"] },
        { name: "Holy Water", what: "cold blessing", c: ["#0A0C10", "#11151B", "#1A2433", "#263C57", "#5E9BD1", "#3F7FE0", "#687687", "#DDE4EA"] },
        { name: "Rust", what: "old iron", c: ["#0E0B09", "#17120F", "#2E1D14", "#4D2E1C", "#D08A3E", "#D1532A", "#7E6E62", "#EADFD3"] },
        { name: "Gilded", what: "altar gold", c: ["#0D0C0A", "#16140F", "#2E2716", "#4A3D1E", "#B88A4A", "#D9A43A", "#7A7262", "#EDE5D3"] },
        { name: "Ghost", what: "no color left", c: ["#0C0C0D", "#141416", "#26262A", "#3A3A40", "#9A9AA6", "#E9E9EE", "#6E6E76", "#E2E2E6"] }
    ]
    readonly property var pal: palettes[adapter.palette] ?? palettes[0]

    // ждём файл при создании синглтона: иначе первый, кто прочтёт store (glyph на старте), получит умолчания, а не rules.json
    Component.onCompleted: file.waitForJob()

    FileView {
        id: file
        path: root.dir + "/rules.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: this.reload()
        // запись — раз в конце хода: writeAdapter() на каждое поле подряд путает соседние (пресет меняет четыре разом)
        onAdapterUpdated: Qt.callLater(file.writeAdapter)
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) this.writeAdapter(); } // первый запуск: файл с умолчаниями

        // умолчания — как в hypr-конфиге сейчас, чтобы первый запуск ничего не сдвинул
        JsonAdapter {
            id: adapter
            // Display
            property real monScale: 0      // 0 — auto, решает hypr
            property int refresh: 120
            property int brightness: 62
            property bool night: false
            property int warmth: 4300
            property int gapsIn: 6
            property int gapsOut: 14
            property int border: 2
            property int rounding: 0
            property bool blur: true
            property bool shadow: true
            property bool motion: true
            property bool ultra: false   // режим ultra (setMode 0): 60 Гц и без украшений поверх настроек
            property bool game: false    // игровой, как в caelestia: без анимаций, blur, теней, зазоров и скруглений, tearing (Theme.apply)
            property bool autoGame: true // the same by itself while a game is fullscreen (services/Game)
            // Colors
            property int palette: 0
            property bool paintHypr: true
            property bool paintKitty: true
            // Input — как в hyprland/input.lua
            property int repeatDelay: 250
            property int repeatRate: 35
            property bool natural: true
            property bool tap: true
            property bool typingOff: false
            property int scroll: 30       // % — scroll_factor 0.3
            property int sens: 0          // -100…100 → sensitivity -1…1
            property bool flat: false
            // Idle: минуты, 0 — никогда
            property int lockAfter: 3
            property int dpmsAfter: 5
            property int sleepAfter: 10
            property bool hibernate: true // suspend-then-hibernate
            // rise: other minutes on battery (the three above are then for the charger)
            property bool idleSplit: false
            property int lockAfterBat: 3
            property int dpmsAfterBat: 5
            property int sleepAfterBat: 10
            // System
            property bool roman: true
            // Notices. Тишина (её же ставят обереги): обычные уведомления не показываются, критические — всегда
            property bool dnd: false
            property int noteTime: 6      // с, если приложение не задало своё; 0 — ждут, пока не смахнут
            property int noteDeck: 5      // сколько видно в колоде
        }
    }

    // kitty: include-файл с цветами палитры (kitty.conf подключает его), SIGUSR1 — перечитать конфиг
    FileView { id: kitty; path: root.dir + "/kitty.conf"; printErrors: false }

    // главный экран и его режимы — у Wm (на Hyprland: встроенный eDP, а нет его — первый; родной режим — самый большой).
    // ponytail: настройки на один экран, остальные — по строке в user.lua
    readonly property var mon: Wm.display
    property bool monWanted: false // monitor() позвали раньше, чем экран стал известен
    Connections {
        target: Wm
        function onDisplayChanged() { if (root.monWanted) root.monitor(); }
    }
    function monitor() {
        if (!mon.name) { monWanted = true; return; }
        monWanted = false;
        Wm.applyMonitor(mon.name, mon.w, mon.h, hz, store.monScale);
    }
    readonly property var rates: mon.rates.length ? mon.rates : [60, 120]
    readonly property int refreshHz: rates.reduce((a, b) => Math.abs(b - store.refresh) < Math.abs(a - store.refresh) ? b : a)
    readonly property real scale: store.monScale || mon.scale || 1 // что стоит на деле, и при auto
    readonly property var scales: ["auto", "1", "1.25", "1.5", "2"]
    readonly property int scaleIdx: store.monScale ? scales.indexOf(String(store.monScale)) : 0
    function setScale(i) { store.monScale = i ? +scales[i] : 0; monitor(); }
    // ponytail: только вкл/выкл; slam/snap — переопределять кривые из animations.lua
    function motion() { Wm.motion(moving); }
    function input() {
        const s = store;
        Wm.applyInput({ repeatDelay: s.repeatDelay, repeatRate: s.repeatRate,
                        sens: s.sens / 100, flat: s.flat, natural: s.natural, tap: s.tap, typingOff: s.typingOff, scroll: s.scroll / 100 });
    }
    // гибернация есть не везде (нужен swap под resume, zram не годится) — спрашиваем logind. Нет — обычный сон, пункты
    // гибернации прячутся. Ответ пришёл после idle() — переписать конфиг (лок idle() не зовёт, его это не касается)
    property bool canHibernate: false
    property bool idleDone: false
    readonly property bool hibernateOn: store.hibernate && canHibernate
    onCanHibernateChanged: if (idleDone) idle()
    Process {
        running: true
        command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanSuspendThenHibernate"]
        stdout: StdioCollector { onStreamFinished: root.canHibernate = text.includes('"yes"') }
    }
    // hypridle конфиг на лету не перечитывает: пишем свой и перезапускаем. Тот же текст и hypridle жив — не трогаем,
    // чтобы перезагрузка шелла не сбрасывала счётчик простоя. inhibit_sleep = 3 — сон ждёт, пока лок встанет (сам hypridle
    // так ждёт только hyprlock): иначе лок засыпает недоподнятым, а на пробуждении мониторы моргают — монитор, пропавший
    // в первые ~0.5 с жизни лока, роняет qs (#5)
    // RISE_NESTED: a test instance inside another session (niri in a window) — leave that session's hypridle and night light be
    readonly property bool nested: !!Quickshell.env("RISE_NESTED")
    // the minutes in force: with idleSplit, those of the power source; plugging in or out writes the config again
    function idleNow() {
        const s = store, b = s.idleSplit && UPower.onBattery;
        return { lockAfter: b ? s.lockAfterBat : s.lockAfter, dpmsAfter: b ? s.dpmsAfterBat : s.dpmsAfter, sleepAfter: b ? s.sleepAfterBat : s.sleepAfter };
    }
    // turned on: battery starts from what is set now, nothing jumps
    function splitIdle(on) {
        if (on) { store.lockAfterBat = store.lockAfter; store.dpmsAfterBat = store.dpmsAfter; store.sleepAfterBat = store.sleepAfter; }
        store.idleSplit = on;
        idle();
    }
    Connections {
        target: UPower
        function onOnBatteryChanged() { if (root.idleDone && root.store.idleSplit) root.idle(); }
    }
    function idle() {
        if (nested) return;
        idleDone = true;
        const s = idleNow(), dpms = a => Wm.dpmsCmd(a === "on"); // "" — компоновщик без dpms: экран не гасим
        const at = (min, on, back) => min ? `\nlistener {\n    timeout = ${min * 60}\n    on-timeout = ${on}${back ? `\n    on-resume = ${back}` : ""}\n}\n` : "";
        const conf = "# rise: пишет Rules.idle() из rules.json, руками не править\n"
            + "general {\n    lock_cmd = ~/.config/quickshell/rice/rice lock\n    inhibit_sleep = 3\n"
            + `    before_sleep_cmd = loginctl lock-session\n${dpms("on") ? `    after_sleep_cmd = ${dpms("on")}\n` : ""}}\n`
            + at(s.lockAfter, "loginctl lock-session") + (dpms("off") ? at(s.dpmsAfter, dpms("off"), dpms("on")) : "")
            + at(s.sleepAfter, hibernateOn ? "systemctl suspend-then-hibernate" : "systemctl suspend");
        Quickshell.execDetached(["sh", "-c", 'f="$1/hypridle.conf"; printf %s "$2" | cmp -s - "$f" && pgrep -x hypridle >/dev/null && exit; '
                                       + 'printf %s "$2" > "$f"; pkill -x hypridle; exec hypridle -c "$f"', "sh", dir, conf]);
    }
    function brightness() { Quickshell.execDetached(["brightnessctl", "-q", "set", store.brightness + "%"]); }
    // ночник: hyprsunset на Hyprland, wlsunset в остальных (Wm.nightCmd); нет ни того, ни другого — caps.nightLight false
    // the helper is looked up at start (Wm.tools): a night() before the answer runs once it is known
    readonly property bool nightReady: !!Wm.caps.nightLight
    property bool nightWanted: false
    onNightReadyChanged: if (nightReady && nightWanted) night()
    function night() {
        if (!nightReady) { nightWanted = true; return; }
        nightWanted = false;
        if (nested) return;
        Quickshell.execDetached(["sh", "-c", "pkill -x hyprsunset; pkill -x wlsunset; " + (store.night ? "exec " + Wm.nightCmd(store.warmth) : "")]);
    }

    // палитра: Theme перекрашивается сам (биндинги на pal), здесь — то, что живёт вне шелла
    function paint() {
        const c = pal.c;
        if (store.paintKitty) {
            kitty.setText([
                ["foreground", c[7]], ["background", c[1]], ["cursor", c[7]], ["cursor_text_color", c[1]],
                ["selection_foreground", c[7]], ["selection_background", c[3]], ["url_color", c[4]],
                ["active_border_color", c[5]], ["inactive_border_color", c[2]],
                ["active_tab_foreground", c[7]], ["active_tab_background", c[5]],
                ["inactive_tab_foreground", c[6]], ["inactive_tab_background", c[1]], ["tab_bar_background", c[0]]
            ].map(([k, v]) => `${k} ${v}`).join("\n") + "\n");
            Quickshell.execDetached(["pkill", "-USR1", "-x", "kitty"]);
        }
    }

    // режимы питания, как в caelestia: профиль power-profiles-daemon. ultra сверху — 60 Гц, без анимаций, blur и теней,
    // поверх своих настроек, не трогая их: вышел — вернулись. 0 ultra · 1 saver · 2 balanced · 3 performance.
    // Окна (blur, тени) применяет вызвавший: Theme.apply()
    readonly property var modes: [
        { name: "ultra", short: "ULT", what: `power saver · ${rates[0]} hz · still` },
        { name: "saver", short: "ECO", what: "power saver" },
        { name: "balanced", short: "BAL", what: "balanced" },
        { name: "performance", short: "MAX", what: "performance" }
    ]
    readonly property int mode: store.ultra ? 0 : PowerProfiles.profile + 1
    readonly property int modeCount: PowerProfiles.hasPerformanceProfile ? 4 : 3
    function setMode(i) {
        i = Math.max(0, Math.min(modeCount - 1, i));
        const hz0 = hz, moving0 = moving;
        store.ultra = i === 0;
        PowerProfiles.profile = i === 0 ? PowerProfile.PowerSaver : i - 1;
        // монитор — только если герцы правда другие: перенастройка вывода мигает экраном и сбрасывает наведение (панели гаснут)
        if (hz !== hz0) monitor();
        if (moving !== moving0) motion();
    }
    // что стоит на деле: ultra перекрывает настройки — самые низкие герцы экрана, иначе ближайшие к выбранным
    readonly property int hz: store.ultra ? rates[0] : refreshHz
    // game mode in force: switched on by hand, or a game is fullscreen. Also quiets toasts (Notes) and Rampage
    readonly property bool gaming: store.game || store.autoGame && Game.on
    readonly property bool moving: store.motion && !store.ultra && !gaming
    readonly property bool blurOn: store.blur && !store.ultra && !gaming
    readonly property bool shadowOn: store.shadow && !store.ultra && !gaming

    // старт шелла: всё, кроме яркости (её крутят клавиши и OSD, перетирать на каждом запуске нельзя)
    function applyAll() {
        monitor(); windows(); motion(); night(); paint(); input(); idle();
    }
}
