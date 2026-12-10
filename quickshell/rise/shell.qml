import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "bar"
import "buds"
import "cal"
import "charms"
import "clip"
import "deck"
import "glyph"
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

    Launcher { id: launcher }
    Quick { id: quick; onPowerRequested: power.open(); onSettingsRequested: prefs.open(); onQuestsRequested: questLog.open() }
    Power { id: power }
    Prefs { id: prefs; onWallRequested: walls.open() }
    Glyph {}
    Rampage {}
    Overview { id: overview }
    Switcher {}
    QuestLog { id: questLog }
    Buds {}
    Cal { id: cal }
    Clip { id: clip }
    Charms { id: charms }
    Deck { id: deck }
    Shot { id: shot }
    Vpn { id: vpn }
    Walls { id: walls }

    Variants {
        model: Quickshell.screens
        Scope {
            id: s
            required property var modelData
            Back { screen: s.modelData }
            Home { screen: s.modelData }
            Hot { screen: s.modelData; onTriggered: quick.peek() }
            Bar {
                screen: s.modelData
                onMarkClicked: launcher.toggle()
                onTrayClicked: quick.toggle()
                onPowerClicked: power.visible ? power.close() : power.open()
                onClockClicked: cal.toggle()
            }
        }
    }

    // hypr как у demonshot: его Rules (settings/Rules.qml, тот же ~/.config/demonshot/rules.json) ставит монитор, ввод,
    // движение, ночник и hypridle; сверху Theme.apply — свои цвета рамок, скругление и kitty. Его же зовём при смене темы
    Component.onCompleted: {
        // rise: the default wallpaper moved from assets/wall.jpg to assets/walls/kamura-ink.jpg
        if (Theme.state.wall.endsWith("/assets/wall.jpg")) Theme.state.wall = Quickshell.shellPath("assets/walls/kamura-ink.jpg");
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
    // rise: the wallpaper is drawn from a screen-sized copy the picker makes; the default (assets/walls/kamura-ink.jpg) or a cleared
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
            overview.commit(); // rise: Super let go after Super+Tab — jump to the zone cycled to, or let the map take the keyboard
            if (!shell.interrupted) launcher.toggle();
            shell.interrupted = false;
        }
    }
    Shortcut { name: "launcherArm"; description: "нажатие Super — сброс interrupt"; onPressed: shell.interrupted = false }
    Shortcut { name: "launcherInterrupt"; description: "Super+<key> — не открывать лаунчер"; onPressed: shell.interrupted = true }
    // Super+Space (алтарь у demonshot) — deck, дашборд снизу: лаунчер и так на тапе Super
    Shortcut { name: "altar"; description: "deck: дашборд снизу"; onPressed: deck.toggle() }
    Shortcut { name: "quick"; description: "быстрые настройки"; onPressed: quick.toggle() }
    Shortcut { name: "ward"; description: "быстрые настройки"; onPressed: quick.toggle() } // Super+N у demonshot — те же тумблеры
    Shortcut { name: "settings"; description: "настройки"; onPressed: prefs.toggle() }
    Shortcut { name: "power"; description: "меню питания"; onPressed: power.visible ? power.close() : power.open() }
    Shortcut { name: "shot"; description: "скриншот"; onPressed: shot.open() }
    Shortcut { name: "pact"; description: "vpn: clash verge"; onPressed: vpn.toggle() }
    Shortcut { name: "clip"; description: "буфер обмена"; onPressed: clip.toggle() }
    Shortcut { name: "charms"; description: "эмодзи, каомодзи, символы"; onPressed: charms.toggle() }
    Shortcut { name: "wall"; description: "обои"; onPressed: walls.toggle() }
    Shortcut { name: "quests"; description: "quest log"; onPressed: questLog.toggle() }
    Shortcut { name: "overview"; description: "hunting map: all workspaces"; onPressed: overview.toggle() }
    Shortcut { name: "game"; description: "игровой режим"; onPressed: Rules.store.game = !Rules.store.game }

    component Shortcut: GlobalShortcut { appid: "shell" }
}
