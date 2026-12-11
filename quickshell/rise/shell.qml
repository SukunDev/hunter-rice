import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.components
import "bar"
import "buds"
import "cal"
import "charms"
import "clip"
import "deck"
import "glyph"
import "groupdeco"
import "home"
import "launcher"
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
    Rampage {}
    GroupDeco {}
    Lazy { id: overview; component: Overview {} }
    Switcher {}
    Lazy { id: questLog; component: QuestLog {} }
    Buds {}
    Lazy { id: cal; component: Cal {} }
    Lazy { id: clip; component: Clip {} }
    Lazy { id: charms; component: Charms {} }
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

    // hypr как у demonshot: его Rules (settings/Rules.qml, тот же ~/.config/demonshot/rules.json) ставит монитор, ввод,
    // движение, ночник и hypridle; сверху Theme.apply — свои цвета рамок, скругление и kitty. Его же зовём при смене темы
    Component.onCompleted: {
        // rise: the default wallpaper moved from assets/wall.jpg to assets/walls/magnamalo-dusk.jpg
        if (Theme.state.wall.endsWith("/assets/wall.jpg")) Theme.state.wall = Quickshell.shellPath("assets/walls/magnamalo-dusk.jpg");
        hypr();
        if (Theme.state.paint) Theme.apps(); // rice start ставит ссылки на term/ — цвет надо вернуть
        wallCache.running = true;
        Rules.night();
        Rules.idle();
    }
    // то, что живёт в конфиге hypr. Он перечитывает его сам: сохранили любой файл hypr (ссылки живые — и git pull, и смена
    // ветки), hyprctl reload — и возвращает умолчания variables.lua: рамки demonshot, монитор, ввод, анимации. Накладываем
    // своё заново. hyprctl eval configreloaded не шлёт — петли нет. Ночник и hypridle — свои процессы, reload их не трогает
    function hypr() {
        Theme.layerRules();
        Rules.monitor();
        Rules.input();
        Rules.motion();
        Theme.apply();
    }
    Connections {
        target: Hyprland
        function onRawEvent(e) { if (e.name === "configreloaded") shell.hypr(); }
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
        function onGameChanged() { Rules.motion(); Theme.apply(); }
    }

    // тап Super — лаунчер на отпускании; любой Super+<key> по пути шлёт interrupt, и лаунчер не открывается
    property bool interrupted: false
    Shortcut {
        name: "launcher"
        description: "лаунчер (тап Super)"
        onReleased: {
            if (!shell.interrupted) launcher.call("toggle");
            shell.interrupted = false;
        }
    }
    Shortcut { name: "launcherArm"; description: "нажатие Super — сброс interrupt"; onPressed: shell.interrupted = false }
    Shortcut { name: "launcherInterrupt"; description: "Super+<key> — не открывать лаунчер"; onPressed: shell.interrupted = true }
    // Super+Space (алтарь у demonshot) — deck, дашборд снизу: лаунчер и так на тапе Super
    Shortcut { name: "altar"; description: "deck: дашборд снизу"; onPressed: deck.toggle() }
    Shortcut { name: "quick"; description: "быстрые настройки"; onPressed: quick.call("toggle") }
    Shortcut { name: "ward"; description: "быстрые настройки"; onPressed: quick.call("toggle") } // Super+N у demonshot — те же тумблеры
    Shortcut { name: "settings"; description: "настройки"; onPressed: prefs.call("toggle") }
    Shortcut { name: "power"; description: "меню питания"; onPressed: power.item?.visible ? power.call("close") : power.call("open") }
    Shortcut { name: "shot"; description: "скриншот"; onPressed: shot.call("open") }
    Shortcut { name: "pact"; description: "vpn: clash verge"; onPressed: vpn.toggle() }
    Shortcut { name: "clip"; description: "буфер обмена"; onPressed: clip.call("toggle") }
    Shortcut { name: "charms"; description: "эмодзи, каомодзи, символы"; onPressed: charms.call("toggle") }
    Shortcut { name: "wall"; description: "обои"; onPressed: walls.call("toggle") }
    Shortcut { name: "quests"; description: "quest log"; onPressed: questLog.call("toggle") }
    Shortcut { name: "overview"; description: "hunting map: all workspaces"; onPressed: overview.call("toggle") }
    Shortcut { name: "game"; description: "игровой режим"; onPressed: Rules.store.game = !Rules.store.game }

    component Shortcut: GlobalShortcut { appid: "shell" }
}
