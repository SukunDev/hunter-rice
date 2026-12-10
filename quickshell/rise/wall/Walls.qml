import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components
import "../prefs"

// обои: Super+Shift+W или настройки → look. Не сетка картинок — экран целиком и есть превью: выбранная собирается точками
// волной от ленты внизу. Лента — круги-миниатюры точками, выбранная по центру в кольце (оно горит долей пути по коллекции),
// под живой сейчас — красная точка. Первый круг — NOTHING: без картинки, только сетка и шар.
// ←→ / колесо — листать, tab — вид (точки / серое фото / цвет), ↑↓ — шаг точек, shift ↑↓ — яркость, ↵ или клик по
// выбранной — поставить, esc — как было. Картинки — из Theme.state.wallDir, копии под экран — в Theme.wallCache (один раз)
PanelWindow {
    id: root

    readonly property string dir: Theme.state.wallDir || Quickshell.env("HOME") + "/Pictures/Wallpapers"
    readonly property var looks: ["ink", "mono", "color"]
    // копии — в физических пикселях экрана, с запасом под обрезку
    readonly property string res: {
        const s = Quickshell.screens[0];
        return s ? `${Math.round(s.width * s.devicePixelRatio)}x${Math.round(s.height * s.devicePixelRatio)}^` : "2880x1800^";
    }

    property var files: [] // оригиналы, у которых уже есть копия, по имени
    property var fresh: [] // что нашёл текущий проход
    readonly property var list: [""].concat(files)
    // выбранное — путём, номер — от него: пока кэш дописывается, новые встают в середину и лента не съезжает
    property string pick: ""
    readonly property int sel: Math.max(0, list.indexOf(pick))
    property int look: 0
    property int pitch: 10
    property int bright: 85

    function name(p) { return p ? p.slice(p.lastIndexOf("/") + 1).replace(/\.[^.]+$/, "") : "none"; }
    function go(d) { pick = list[Math.max(0, Math.min(list.length - 1, sel + d))]; }

    // превью — когда перестали листать: каждая картинка — декод и 20 МБ в видеопамять, на быстрой прокрутке это рывки.
    // Лента едет сразу
    property string view: ""
    onPickChanged: settle.restart()
    Timer { id: settle; interval: 160; onTriggered: root.view = root.pick }

    // лента едет одной анимацией: pos догоняет sel, круги считают место от дробного расстояния до него
    property real pos: sel
    Behavior on pos { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
    // круг на расстоянии d: выбранный 190, соседи 128, дальше на 12 меньше, не меньше 64; между целыми — по прямой
    function size(d) { d = Math.abs(d); return d < 1 ? 190 - 62 * d : Math.max(64, 128 - (d - 1) * 12); }
    // центры кругов на целых d, дальше 9 не нужно — там уже не видно
    readonly property var at: {
        const a = [0];
        for (let k = 1; k <= 10; k++) a.push(a[k - 1] + (size(k - 1) + size(k)) / 2 + (k === 1 ? 44 : 22));
        return a;
    }
    function off(d) {
        const a = Math.min(Math.abs(d), 9), k = Math.floor(a), x = at[k] + (at[k + 1] - at[k]) * (a - k);
        return d < 0 ? -x : x;
    }

    property bool shown: false
    property real t: shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
    Binding { target: Sys; property: "wallOpen"; value: root.visible }

    function open() {
        const s = Theme.state;
        pick = s.wall;
        view = s.wall;
        look = s.wallLook;
        pitch = s.wallPitch;
        bright = s.wallBright;
        if (!scan.running) {
            fresh = [];
            scan.running = true;
        }
        shown = true;
        stage.forceActiveFocus();
    }
    function close() { shown = false; }
    function toggle() { shown ? close() : open(); }
    function apply() {
        const s = Theme.state;
        s.wall = pick;
        s.wallLook = look;
        s.wallPitch = pitch;
        s.wallBright = bright;
        close();
    }

    // копии под экран. Свежие проверяет один bash без единого процесса на файл; нет или старше оригинала — magick, по три
    // сразу (png 8k съедает сотни МБ). Готовая — строкой в stdout. Пишем во временный и переносим: оборванный magick
    // не оставит битую копию новее оригинала
    Process {
        id: scan
        command: ["bash", "-c", `shopt -s nullglob nocaseglob; mkdir -p "$2"; todo=()
declare -A seen; all=()
for f in "$1"/*.{jpg,jpeg,png,webp}; do seen[\${f##*/}]=1; all+=("$f"); done
# rise: the bundled wallpapers are always there too (unless the folder already has a file of that name)
for f in "$4"/*.jpg; do [ -n "\${seen[\${f##*/}]}" ] || all+=("$f"); done
for f in "\${all[@]}"; do
    if [ "$2/\${f##*/}.jpg" -nt "$f" ]; then printf '%s\\n' "$f"; else todo+=("$f"); fi
done
[ \${#todo[@]} -eq 0 ] || printf '%s\\0' "\${todo[@]}" | xargs -0 -P 3 -I{} sh -c 'b=$(basename "$1")
magick "$1[0]" -resize "$3" -quality 90 "$2/.$b.jpg" 2>/dev/null && mv "$2/.$b.jpg" "$2/$b.jpg" && printf "%s\\n" "$1"' _ {} "$2" "$3"`,
            "bash", root.dir, Theme.wallCache, root.res, Quickshell.shellPath("assets/walls")]
        stdout: SplitParser {
            onRead: f => {
                root.fresh.push(f);
                if (!root.files.includes(f)) root.files = root.files.concat([f]).sort();
            }
        }
        // удалённые из папки — вон; без изменений не трогаем: новый массив пересоздал бы всю ленту
        onExited: {
            const f = root.fresh.slice().sort();
            if (f.join("\n") !== root.files.join("\n")) root.files = f;
        }
    }

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-wall"

    Stage {
        id: stage
        opacity: root.t
        focus: true
        Keys.onPressed: e => {
            const up = e.key === Qt.Key_Up, down = e.key === Qt.Key_Down;
            if (e.key === Qt.Key_Left || e.key === Qt.Key_H) root.go(-1);
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) root.go(1);
            else if (e.key === Qt.Key_Home) root.pick = "";
            else if (e.key === Qt.Key_Tab) root.look = (root.look + 1) % 3;
            else if (e.key === Qt.Key_Backtab) root.look = (root.look + 2) % 3;
            else if ((up || down) && e.modifiers & Qt.ShiftModifier) root.bright = Math.max(10, Math.min(100, root.bright + (up ? 5 : -5)));
            else if (up || down) root.pitch = Math.max(4, Math.min(32, root.pitch + (up ? 1 : -1)));
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.apply();
            else if (e.key === Qt.Key_Escape) root.close();
            else return;
            e.accepted = true;
        }

        // то же, что под обоями дома: сетка и шар — их видно у NOTHING и в волне к нему; картинка закрыла — не рисуем
        Rectangle { anchors.fill: parent; color: Theme.bg }
        Seigaiha {
            visible: Theme.state.grid && !prev.item?.opaque
            anchors.fill: parent
        }
        Orb { visible: Theme.state.orb && !prev.item?.opaque; x: stage.width - 720; y: stage.height - 580 }
        // превью живёт, пока пикер виден: закрыли — две картинки под экран выгружены
        Loader {
            id: prev
            anchors.fill: parent
            active: root.visible
            sourceComponent: Wall {
                path: root.files.includes(root.view) ? Theme.wallSrc(root.view) : ""
                look: root.look
                pitch: root.pitch
                bright: root.bright / 100
                origin: Qt.point(width / 2, 850)
            }
        }

        // колесо — листать; клик мимо — снять фокус с ручек
        MouseArea {
            anchors.fill: parent
            property real acc: 0
            onClicked: stage.forceActiveFocus()
            onWheel: w => {
                acc += w.angleDelta.y || w.angleDelta.x;
                while (Math.abs(acc) >= 120) {
                    root.go(acc > 0 ? -1 : 1);
                    acc -= Math.sign(acc) * 120;
                }
            }
        }

        // поверх картинки метки должны читаться: сверху и снизу фон сходит на нет
        Rectangle {
            width: parent.width
            height: 380
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.fade(Theme.bg, 0.85) }
                GradientStop { position: 1; color: Theme.fade(Theme.bg, 0) }
            }
        }
        Rectangle {
            y: parent.height - height
            width: parent.width
            height: 460
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.fade(Theme.bg, 0) }
                GradientStop { position: 1; color: Theme.fade(Theme.bg, 0.9) }
            }
        }

        // rise · sunbreak: the number and the name of the chosen one, over the preview (the Scenery title is the tab on the
        // look panel)
        Column {
            x: 150 - 30 * (1 - root.t)
            y: 104
            Row {
                spacing: 10
                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 7; color: Theme.hilite }
                Lb { anchors.verticalCenter: parent.verticalCenter; text: `wallpaper · ${root.files.length} in ${root.dir.replace(Quickshell.env("HOME"), "~")}`; px: 11; color: Theme.gold }
            }
            Row {
                topPadding: 18
                spacing: 12
                Num { id: idx; text: String(root.sel).padStart(2, "0"); font.pixelSize: 132 }
                Num { anchors.baseline: idx.baseline; text: "/" + String(root.list.length - 1).padStart(2, "0"); font.pixelSize: 48; color: Theme.fade(Theme.gold, 0.7) }
            }
            Row {
                topPadding: 22
                spacing: 12
                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 8; color: Theme.accent; border: Theme.gold }
                Lb { width: 680; elide: Text.ElideRight; text: root.name(root.pick); px: 14; color: Theme.fg }
            }
        }

        // вид и ручки — on an Elgado panel with the "Scenery" tab, in a "look" card as in Hunter Status
        Panel {
            anchors { right: parent.right; rightMargin: 120 - 30 * (1 - root.t) }
            y: 96
            width: lookCard.width + 48
            height: lookCard.height + 30 + 24
            padding: 24
            fill: Theme.fade(Theme.s1, 0.9)
            tab: "Scenery"
            tabKanji: "景色"
            Card {
                id: lookCard
                y: 6
                title: "look"
                kanji: "趣"
                width: ctl.width + 2 * padding
                Column {
                    id: ctl
                    spacing: 22
                    Look { anchors.right: parent.right; opts: root.looks; cur: root.look; onPicked: i => root.look = i }
                    Row {
                        anchors.right: parent.right
                        spacing: 36
                        Dial { size: 120; label: "grain · px"; from: 4; to: 32; live: true; value: root.pitch; onMoved: v => root.pitch = v }
                        Dial { size: 120; label: "light · %"; from: 10; to: 100; step: 5; live: true; value: root.bright; onMoved: v => root.bright = v }
                    }
                }
            }
        }

        // the strip sits in a "vista" card, as in Hunter Status — a faint slab behind the circles, its heading above the ring
        Card {
            x: 100
            y: 850 - root.size(0) / 2 - 30 - 58 + 14 * (1 - root.t)
            width: stage.width - 200
            height: 850 + 95 + 64 - y
            title: "vista"
            kanji: "景色"
            px: 12
        }

        // лента. Выбранная всегда в центре — кольцо стоит, круги едут под ним. Круги одного размера 190 и сжаты scale:
        // слой с точками (Art) отрисован один раз, а меняй width — перерисовывался бы на каждом кадре у всех пятнадцати
        // rise · sunbreak: the chosen one sits in a crimson ring with a soft glow, over a faint brass track
        Rectangle {
            x: stage.width / 2 - width / 2
            y: 850 - height / 2
            width: root.size(0) + 60
            height: width
            radius: width / 2
            color: "transparent"
            border { width: 12; color: Theme.fade(Theme.glow, 0.1) }
        }
        Ring {
            x: stage.width / 2 - width / 2
            y: 850 - height / 2
            width: root.size(0) + 36
            height: width
            n: 60
            dot: 4
            on: Theme.accent
            off: Theme.fade(Theme.gold, 0.35)
            f: root.list.length > 1 ? root.sel / (root.list.length - 1) : 0
        }
        Repeater {
            model: root.list
            Item {
                id: th
                required property string modelData
                required property int index
                readonly property real d: index - root.pos
                visible: Math.abs(d) < 7.5
                x: stage.width / 2 + root.off(d) - 95
                y: 850 - 95
                width: 190
                height: 190
                scale: root.size(d) / 190
                opacity: 1 - Math.abs(d) * 0.12

                Loader {
                    anchors.fill: parent
                    active: th.visible && !!th.modelData
                    sourceComponent: Art { url: "file://" + Theme.wallSrc(th.modelData).split("/").map(encodeURIComponent).join("/"); step: 6 }
                }
                Rectangle {
                    visible: !th.modelData
                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.bg
                    Crest { anchors.centerIn: parent; anchors.verticalCenterOffset: -14; size: 72; opacity: 0.55 }
                    Lb { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 34 } text: "none"; color: Theme.gold }
                }
                // brass rim on every frame
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border { width: 2; color: Theme.fade(Theme.gold, th.index === root.sel ? 0.8 : 0.45) }
                }
                // живые сейчас — a crimson diamond in brass
                Diamond {
                    visible: th.modelData === Theme.state.wall
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: th.index === root.sel ? 34 : 20 }
                    size: 14
                    color: Theme.accent
                    border: Theme.gold
                }
                TapHandler {
                    onTapped: {
                        if (th.index === root.sel) root.apply();
                        else root.pick = th.modelData;
                    }
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }

        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 28 }
            spacing: 30
            Lb { text: "←→ browse" }
            Lb { text: "tab look" }
            Lb { text: "↑↓ grain" }
            Lb { text: "shift ↑↓ light" }
            Lb { text: "↵ set" }
            Lb { text: "esc back"; TapHandler { onTapped: root.close() } }
        }
    }

    // rise · sunbreak: the look switch — a rounded plate, brass caption, a crimson capsule glides to the chosen look.
    // Same contract as prefs/Pick (opts, cur, picked), restyled here
    component Look: Rectangle {
        id: lk
        property var opts: []
        property int cur: -1
        signal picked(int i)

        readonly property real seg: 100
        width: cap.width + opts.length * seg + 8
        height: 60
        radius: height / 2
        color: Theme.s2
        border { width: 1; color: Theme.fade(Theme.gold, 0.35) }

        Lb {
            id: cap
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 26
            rightPadding: 12
            text: "look"
            color: Theme.gold
        }
        Rectangle {
            visible: lk.cur >= 0
            x: cap.width + 4 + lk.cur * lk.seg
            y: 6
            width: lk.seg
            height: lk.height - 12
            radius: height / 2
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(Theme.accent, 1.12) }
                GradientStop { position: 1; color: Qt.darker(Theme.accent, 1.18) }
            }
            border { width: 1; color: Theme.fade(Theme.gold, 0.55) }
            Behavior on x { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        }
        Repeater {
            model: lk.opts
            Lb {
                required property string modelData
                required property int index
                x: cap.width + 4 + index * lk.seg
                width: lk.seg
                height: lk.height
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: modelData
                color: index === lk.cur ? Theme.fg : Theme.grey
                Behavior on color { ColorAnimation { duration: Theme.t } }
                TapHandler { onTapped: lk.picked(parent.index) }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
    }
}
