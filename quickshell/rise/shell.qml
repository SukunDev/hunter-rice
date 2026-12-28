import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.services
import "auth"
import "bar"
import "buds"
import "cal"
import "charms"
import "clip"
import "deck"
import "glyph"
import "home"
import "keys"
import "launcher"
import "mixer"
import "overview"
import "power"
import "prefs"
import "quest"
import "quick"
import "rampage"
import "settings"
import "shot"
import "switcher"
import "vpn"
import "wall"

// glyph: rice в духе nothing os. Дом на обоях, бар, лаунчер, быстрые настройки,
// Glyph-полосы по краям вместо OSD, остров уведомлений, меню питания, настройки, deck (дашборд снизу), буфер обмена, чары (эмодзи и символы), скриншоты, vpn, обои. Блокировка — отдельный процесс (lock.qml).
// Переключается с demonshot через `rice switch` / приложение Rice — бинды hypr общие (shell:*), каждый шелл берёт свои
ShellRoot {
    id: shell

    // rise: popups are built when first opened and dropped a minute after closing (components/Lazy). Always alive: what
    // watches in the background or owns shortcuts and hot edges — Glyph, Rampage, Switcher, Buds, Deck, Vpn (captive portal)
    Lazy { id: launcher; component: Launcher {} }
    Lazy { id: quick; component: Quick {} }
    Connections {
        target: quick.item
        ignoreUnknownSignals: true
        function onPowerRequested() { power.call("open"); }
        function onSettingsRequested() { prefs.call("open"); }
        function onQuestsRequested() { questLog.call("open"); }
    }
    Lazy { id: power; component: Power {} }
    Lazy { id: prefs; component: Prefs {} }
    Connections {
        target: prefs.item
        ignoreUnknownSignals: true
        function onWallRequested() { walls.call("open"); }
    }
    Glyph {}
    Auth {}
    Rampage { id: rampage }
    Lazy { id: overview; component: Overview {} }
    Switcher { id: switcher }
    Lazy { id: questLog; component: QuestLog {} }
    Buds {}
    Lazy { id: cal; component: Cal {} }
    Connections {
        target: cal.item
        ignoreUnknownSignals: true
        function onQuestRequested(due) { questLog.call("open"); questLog.item.due = due; }
    }
    Lazy { id: clip; component: Clip {} }
    Lazy { id: charms; component: Charms {} }
    Lazy { id: mixer; component: Mixer {} }
    Lazy { id: keys; component: KeyList {} }
    Deck { id: deck }
    Lazy { id: shot; component: Shot {} }
    Vpn { id: vpn }
    Lazy { id: walls; component: Walls {} }

    Variants {
        model: Quickshell.screens
        Scope {
            id: s
            required property var modelData
            Back { screen: s.modelData }
            Home { screen: s.modelData }
            Hot { screen: s.modelData; onTriggered: quick.call("peek") }
            Bar {
                screen: s.modelData
                onMarkClicked: launcher.call("toggle")
                onTrayClicked: quick.call("toggle")
                onPowerClicked: power.item?.visible ? power.call("close") : power.call("open")
                onClockClicked: cal.call("toggle")
            }
        }
    }

    // на старте: действия (Wm регистрирует их у компоновщика), вид окон, монитор, ввод, движение (hypr()), ночник и hypridle
    Component.onCompleted: {
        Wm.actions = ["launcher", "launcherArm", "launcherInterrupt"].concat(Object.keys(acts));
        // rise: the default wallpaper moved from assets/wall.jpg to assets/walls/magnamalo-dusk.jpg
        if (Theme.state.wall.endsWith("/assets/wall.jpg")) Theme.state.wall = Quickshell.shellPath("assets/walls/magnamalo-dusk.jpg");
        // rise: tray parts that no longer exist drop out of the saved bar
        if (Theme.state.bar.some(p => !Theme.bars.includes(p))) Theme.state.bar = Theme.state.bar.filter(p => Theme.bars.includes(p));
        hypr();
        if (Theme.state.paint) Theme.apps(); // rice start ставит ссылки на term/ — цвет надо вернуть
        wallCache.running = true;
        Rules.night();
        Rules.idle();
        Quests.remind = true;
    }
    // то, что живёт в конфиге компоновщика. Перечитал его (сохранили файл hypr/, hyprctl reload) — вернулись его умолчания:
    // накладываем своё заново (Wm.reloaded). hyprctl eval configreloaded не шлёт — петли нет
    function hypr() {
        Theme.layerRules();
        Rules.monitor();
        Rules.input();
        Rules.motion();
        Theme.apply();
    }
    Connections {
        target: Wm
        function onReloaded() { shell.hypr(); }
        function onShortcut(name, down) { shell.run(name, down); }
    }
    Connections {
        target: Theme
        function onGreysChanged() { paint.restart(); }
    }
    // сменились тема или цвет (style, новые обои) — окна, kitty, gtk и qt. Через 300 мс: тона новых обоев приходят не сразу,
    // а gtk не стоит дёргать дважды
    Timer { id: paint; interval: 300; onTriggered: { Theme.apply(); Theme.apps(); } }
    // тона обоев (Theme.pick) — здесь, не в Theme: его грузит и лок, ему хватает готовых из glyph.json. Пусто — копия обоев не
    // загрузилась (серые дают 16 цветов): старые тона остаются. Новые обои — с первого тона
    ColorQuantizer {
        source: Theme.url(Theme.wallSrc(Theme.state.wall))
        depth: 4
        rescaleSize: 64
        onColorsChanged: {
            if (!colors.length) return;
            // rise: how bright the wallpaper is, for the adaptive dimming
            const lum = Array.from(colors).reduce((a, c) => a + 0.299 * c.r + 0.587 * c.g + 0.114 * c.b, 0) / colors.length; // perceived
            if (Math.abs(lum - Theme.state.wallLum) > 0.01) Theme.state.wallLum = lum;
            const t = Theme.pick(colors);
            if (t.join() === Theme.state.tones.join()) return;
            Theme.state.tones = t;
            Theme.state.paintAt = 0;
        }
    }
    Connections {
        target: Theme.state
        function onRoundingChanged() { Theme.apply(); }
    }
    // rise: the wallpaper is drawn from a screen-sized copy the picker makes; the default (assets/walls/magnamalo-dusk.jpg) or a cleared
    // cache would have none — make it once on start
    Process {
        id: wallCache
        command: ["sh", "-c", '[ -n "$1" ] && [ -f "$1" ] || exit 0; d=$(dirname "$2"); mkdir -p "$d"; [ -s "$2" ] || { magick "$1[0]" -resize "$3" -quality 90 "$2" && echo made; }',
                  "sh", Theme.state.wall, Theme.wallSrc(Theme.state.wall), (Quickshell.screens[0]?.width ?? 1920) + "x" + (Quickshell.screens[0]?.height ?? 1080) + "^"]
        stdout: StdioCollector {
            onStreamFinished: if (text.includes("made")) { const w = Theme.state.wall; Theme.state.wall = ""; Theme.state.wall = w; } // load the fresh copy
        }
    }
    // режим ultra включает/снимает blur и тени поверх настроек — окна перекрасить (герцы и движение ставит сам Rules.setMode).
    // Игровой — то же и ещё анимации
    Connections {
        target: Rules.store
        function onUltraChanged() { Theme.apply(); }
    }
    Connections {
        target: Rules
        function onGamingChanged() { Rules.motion(); Theme.apply(); }
    }

    // ---- the shell's actions: one table for every way in. On Hyprland they are globals, shell:<name>, bound in
    // hypr/hyprland/keybinds.lua (Wm registers them); anywhere else the compositor's binds run `rice do <name>` (IPC below)
    readonly property var acts: ({
        altar: () => deck.toggle(),                        // Super+Space: Hunter Status
        quick: () => quick.call("toggle"),                 // Super+A: Hunter's Kit
        ward: () => quick.call("toggle"),                  // Super+N: the same
        settings: () => prefs.call("toggle"),
        power: () => power.item?.visible ? power.call("close") : power.call("open"),
        shot: () => shot.call("open"),
        pact: () => vpn.toggle(),
        clip: () => clip.call("toggle"),
        charms: () => charms.call("toggle"),
        mixer: () => mixer.call("toggle"),                 // Ctrl+Alt+V: Hunting Horn
        keys: () => keys.call("toggle"),                   // Super+/: Hunter's Notes
        wall: () => walls.call("toggle"),
        quests: () => questLog.call("toggle"),
        overview: () => overview.call("toggle"),
        cal: () => cal.call("toggle"),                     // the Hunt Calendar (also a click on the clock)
        game: () => Rules.store.game = !Rules.store.game,
        switchNext: () => switcher.step(1),
        switchPrev: () => switcher.step(-1),
        switchCommit: () => switcher.commit(),
        switchCancel: () => switcher.cancel(),
        briUp: () => Backlight.step(1),
        briDown: () => Backlight.step(-1),
        rampageTest: () => rampage.test()
    })
    // a tap on Super opens the launcher on release; any Super+<key> on the way sends launcherInterrupt and it stays shut
    property bool interrupted: false
    function run(name, down) {
        if (name === "launcher") { if (!down) { if (!interrupted) launcher.call("toggle"); interrupted = false; } return; }
        if (name === "launcherArm") { if (down) interrupted = false; return; }
        if (name === "launcherInterrupt") { if (down) interrupted = true; return; }
        const f = acts[name];
        if (down && f) f();
    }
    Timer { id: again; interval: 200; onTriggered: Quickshell.reload(false) }
    // `qs -p ~/.config/quickshell/rise ipc call rise run overview` — what `rice do overview` sends
    IpcHandler {
        target: "rise"
        function run(name: string): void { name === "launcher" ? launcher.call("toggle") : shell.run(name, true); }
        // `rice update` asks for it once every file is in place; a moment later, so the call gets its answer
        function reload(): void { again.start(); }
        function actions(): string { return ["launcher"].concat(Object.keys(shell.acts)).join(" "); }
    }
}
