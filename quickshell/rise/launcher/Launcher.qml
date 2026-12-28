import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// лаунчер: тап Super или Super+Space. Панель 860 по центру, экран гаснет до 74%. Поиск-пилюля с красной кареткой,
// режимы чипами (Tab): apps / style / windows / calc. Без запроса — «recent» и все приложения сеткой по 6, справа алфавит.
// style — цвет, как scheme в caelestia: откуда (nothing, обои, палитра), под ним — тона обоев и варианты (tonal spot…) или палитры
// (catppuccin, rosé pine…), тема (Theme.styles, те же, что STYLE в настройках). Кружки — образцы, точка — что стоит,
// ↵ ставит и лаунчер не закрывает. При палитрах поиск — и по группе: «catppuccin».
// Появляется как Charms и Clip: подъём на 24 и fade. Иконки — монохромные глифы в кругах, неизвестные — сама иконка точками; выбранная — белый круг
PanelWindow {
    id: root

    property int mode: 0
    property int sel: 0
    readonly property var modes: ["apps", "style", "windows", "calc", "files"]
    readonly property string query: input.text
    property var uses: ({}) // id приложения → сколько раз открыли

    // глифы для известных приложений; ключ — кусок id/имени в нижнем регистре
    readonly property var glyphs: [
        ["zen", "\u{F0239}"], ["firefox", "\u{F0239}"], ["chrom", "\u{F059F}"], ["kitty", "\u{F018D}"], ["foot", "\u{F018D}"],
        ["spotify", "\u{F04C7}"], ["telegram", "\u{F2C6}"], ["codium", "\u{F0A1E}"], ["code", "\u{F0A1E}"], ["steam", "\u{F04D3}"],
        ["discord", "\u{F066F}"], ["vesktop", "\u{F066F}"], ["equibop", "\u{F066F}"], ["calculator", "\u{F00EC}"], ["calendar", "\u{F00ED}"],
        ["camera", "\u{F0100}"], ["thunar", "\u{F024B}"], ["nautilus", "\u{F024B}"], ["files", "\u{F024B}"], ["gimp", "\u{F02E9}"],
        ["mail", "\u{F01EE}"], ["btop", "\u{F035B}"], ["monitor", "\u{F035B}"], ["obsidian", "\u{F082E}"], ["settings", "\u{F0493}"],
        ["pavucontrol", "\u{F057E}"], ["mpv", "\u{F040A}"], ["vlc", "\u{F040A}"], ["clash", "\u{F0483}"], ["torrent", "\u{F01DA}"]
    ]
    function glyph(key) { return glyphs.find(g => key.toLowerCase().includes(g[0]))?.[1] ?? ""; }

    // на старте DesktopEntries добавляет записи по одной (~160 valuesChanged): биндинг пересобирал бы сетку на каждую —
    // секунды фриза. Собираем раз, когда список затих
    // rise: the launcher is built on first open (shell.qml's Lazy) — collect right away, not 300 ms into an empty grid
    property var apps: []
    function collect() {
        apps = DesktopEntries.applications.values.filter(e => !e.noDisplay).map(e => ({
            id: e.id, name: e.name, src: e.icon ? Quickshell.iconPath(e.icon, true) : "", glyph: root.glyph(`${e.id} ${e.name}`),
            extra: `${e.id} ${e.genericName} ${(e.keywords ?? []).join(" ")}`.toLowerCase(), run: () => e.execute()
        })).sort((a, b) => a.name.localeCompare(b.name));
    }
    Component.onCompleted: collect()
    Timer {
        id: appsT
        interval: 300
        onTriggered: root.collect()
    }
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { appsT.restart(); }
    }
    // окна — только пока открыт режим windows: иначе любая смена заголовка пересобирала бы список
    readonly property var wins: !visible || mode !== 2 ? [] : Wm.windows.map(t => {
        const cls = t.appId;
        const icon = DesktopEntries.heuristicLookup(cls)?.icon;
        return { name: t.title, src: icon ? Quickshell.iconPath(icon, true) : "", glyph: glyph(cls), extra: cls.toLowerCase(),
                 run: () => { focusT.wid = t.id; focusT.restart(); } };
    })
    // пока лаунчер держит клавиатуру (Exclusive), компоновщик переключит воркспейс, но фокус окну не даст — а отпустив
    // клавиатуру, вернёт прежнее окно с его воркспейсом. Поэтому фокус — когда отпустили (уходит со следующим кадром).
    // ponytail: 100 мс — запас на кадр; не хватит — фокусировать по onVisibleChanged, после fade
    Timer {
        id: focusT
        property var wid
        interval: 100
        onTriggered: Wm.focusWindow(wid)
    }

    // подпоследовательность: начало слова и подряд — выше. hl — индексы совпавших букв
    function match(s, q) {
        if (!q) return { score: 1, hl: [] };
        const l = s.toLowerCase(), hl = [], at = l.indexOf(q);
        if (at >= 0) { for (let k = 0; k < q.length; k++) hl.push(at + k); return { score: (at === 0 ? 100 : 50) - at, hl }; }
        let i = 0;
        for (const c of q) {
            i = l.indexOf(c, i);
            if (i < 0) return null;
            hl.push(i++);
        }
        return { score: 10, hl };
    }
    function filter(src, q) {
        const out = [];
        for (const it of src) {
            const m = match(it.name, q);
            if (m) out.push(Object.assign({}, it, { hl: m.hl, score: m.score }));
            else if (it.extra.includes(q)) out.push(Object.assign({}, it, { hl: [], score: 1 }));
        }
        return out.sort((a, b) => b.score - a.score || (uses[b.id] ?? 0) - (uses[a.id] ?? 0));
    }

    // блоки: { head, sub, items }; каждой ячейке — row/col, по ним ходят стрелки
    readonly property var blocks: {
        const q = query.trim().toLowerCase();
        let b;
        if (mode === 1) b = Theme.styles.map(x => ({ head: x.head, items: filter(x.items.map(it => Object.assign({ extra: "", keep: true }, it)), q) })).filter(x => x.items.length);
        else if (mode >= 3) b = []; // calc and files draw their own
        else if (mode === 2) b = [{ head: "windows", sub: String(wins.length), items: filter(wins, q) }];
        else if (q) {
            const r = filter(apps, q);
            b = [{ head: "results", sub: String(r.length), items: r }];
        } else {
            const recent = apps.filter(a => uses[a.id]).sort((a, b) => uses[b.id] - uses[a.id]).slice(0, 6);
            b = (recent.length ? [{ head: "recent", items: recent }] : []).concat([{ head: "all apps", sub: String(apps.length), all: true, items: apps }]);
        }
        let row = 0, k = 0;
        for (const x of b) {
            x.items = x.items.map((it, i) => Object.assign({}, it, { row: row + Math.floor(i / 6), col: i % 6, k: k++ }));
            row += Math.ceil(x.items.length / 6);
        }
        return b;
    }
    readonly property var flat: mode === 4 ? files : blocks.reduce((a, x) => a.concat(x.items), [])

    // ---- files: fd over your home by name, every word must match; a / in the query matches the whole path. Hidden and
    // git-ignored files stay out, as fd does by itself. No query: what programs opened last (GTK's recently-used list) ----
    property var files: []      // [{ name, dir, path, folder, when, row, col, k, run }]
    property bool noFd: false
    function find() {
        if (mode !== 4 || !shown) return;
        const words = query.trim().split(/\s+/).filter(Boolean);
        const stat = 'tr "\\n" "\\0" | xargs -0r stat --printf "%Y\\t%F\\t%n\\n" 2>/dev/null';
        if (!words.length) finder.exec(["sh", "-c", 'f=${XDG_DATA_HOME:-$HOME/.local/share}/recently-used.xbel; [ -f "$f" ] || exit 0; '
            + 'python3 -c "import sys, xml.etree.ElementTree as E, urllib.parse as U\nb = [(x.get(\'modified\') or \'\', x.get(\'href\')) for x in E.parse(sys.argv[1]).iter(\'bookmark\')]\nfor m, h in sorted(b, reverse=True)[:60]:\n    if h.startswith(\'file://\'): print(U.unquote(h[7:]))" "$f" | ' + stat]);
        else finder.exec(["sh", "-c", 'command -v fd >/dev/null || { echo nofd; exit; }; fd -a -i -F --max-results 600 -E node_modules -E __pycache__ "$@" . "$HOME" | sed "s|/$||" | ' + stat, "sh"]
            .concat(words.some(w => w.includes("/")) ? ["-p"] : [], words.slice(1).reduce((a, w) => a.concat(["--and", w]), []), ["--", words[0]]));
    }
    Timer { id: findT; interval: 120; onTriggered: root.find() }
    Process {
        id: finder
        stdout: StdioCollector {
            onStreamFinished: {
                root.noFd = text.trim() === "nofd";
                const home = Quickshell.env("HOME"), q = root.query.trim().toLowerCase(), w = q.split(/\s+/)[0].split("/").pop();
                const out = text.split("\n").map(l => l.split("\t")).filter(l => l.length === 3).map(([t, kind, path]) => {
                    const at = path.lastIndexOf("/"), name = path.slice(at + 1), low = name.toLowerCase(), dir = path.slice(0, at) || "/";
                    // best first: the name itself, then its start, then anywhere; shallow over deep, fresh over old
                    const age = (Date.now() / 1000 - t) / 86400;
                    const score = (low === q || low.replace(/\.[^.]+$/, "") === q ? 60 : low.startsWith(w) ? 30 : 0) - 3 * path.split("/").length - Math.min(20, Math.log2(1 + Math.max(0, age)) * 2);
                    return { name, path, dir: dir.startsWith(home) ? "~" + dir.slice(home.length) : dir, folder: kind === "directory", when: +t * 1000, score };
                });
                if (q) out.sort((a, b) => b.score - a.score);
                else out.sort((a, b) => b.when - a.when);
                root.files = out.slice(0, 40).map((f, i) => Object.assign(f, { row: i, col: 0, k: i, run: () => Quickshell.execDetached(["xdg-open", f.path]) }));
            }
        }
    }
    readonly property var kinds: [[/\.(png|jpe?g|webp|gif|svg|bmp|avif|heic)$/i, "\u{F02E9}"], [/\.(mp4|mkv|webm|mov|avi)$/i, "\u{F040A}"], [/\.(mp3|flac|ogg|opus|wav|m4a)$/i, "\u{F075A}"],
        [/\.pdf$/i, "\u{F0226}"], [/\.(zip|tar|gz|xz|zst|7z|rar)$/i, "\u{F05C4}"], [/\.(docx?|odt|md|txt|rtf)$/i, "\u{F09A8}"], [/\.(xlsx?|ods|csv)$/i, "\u{F021B}"],
        [/\.(js|ts|tsx|jsx|py|rs|go|c|cpp|h|lua|qml|sh|php|html|css|json|ya?ml|toml|kdl)$/i, "\u{F0169}"]]
    function fileIcon(f) { return f.folder ? "\u{F024B}" : kinds.find(k => k[0].test(f.name))?.[1] ?? "\u{F0214}"; }
    function ago(ms) {
        const d = Math.floor((Date.now() - ms) / 86400000);
        return d < 1 ? "today" : d < 2 ? "yesterday" : d < 30 ? `${d} days` : Qt.formatDate(new Date(ms), "d MMM yyyy");
    }
    readonly property var cur: flat[sel] ?? null

    property bool shown: false
    property real t: shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    function open() {
        focusT.stop(); // окно из прошлого открытия не перехватит фокус у лаунчера
        input.text = "";
        mode = 0;
        sel = 0;
        flick.contentY = 0;
        shown = true;
        input.forceActiveFocus();
    }
    function close() { shown = false; }
    function toggle() { shown ? close() : open(); }
    function move(dr, dc) {
        if (!flat.length) return;
        if (dc) return sel = (sel + dc + flat.length) % flat.length;
        const c = cur, row = flat.filter(x => x.row === c.row + dr);
        if (row.length) sel = row.reduce((a, x) => Math.abs(x.col - c.col) < Math.abs(a.col - c.col) ? x : a).k;
    }
    function reveal() {
        const f = cur;
        if (!shown || !f?.path) return;
        close();
        Quickshell.execDetached(["xdg-open", f.folder ? f.path : f.path.slice(0, f.path.lastIndexOf("/")) || "/"]);
    }
    function launch() {
        if (!shown) return; // гаснет Theme.t и ещё ловит клики: второй клик двойного — второе окно
        if (mode === 3) {
            if (calcOut) Quickshell.execDetached(["wl-copy", calcOut]);
            return close();
        }
        const it = cur;
        if (!it) return;
        if (it.keep) return it.run();
        close();
        if (it.id) {
            uses = Object.assign({}, uses, { [it.id]: (uses[it.id] ?? 0) + 1 });
            usesFile.setText(JSON.stringify(uses));
        }
        it.run();
    }

    FileView {
        id: usesFile
        path: Quickshell.statePath("launcher-uses.json")
        printErrors: false
        onLoaded: try { root.uses = JSON.parse(text()); } catch (e) {}
    }

    property string calcOut: ""
    Process { id: calc; stdout: StdioCollector { onStreamFinished: root.calcOut = text.trim() } }
    onQueryChanged: {
        sel = 0;
        if (mode === 3 && query.trim()) calc.exec(["qalc", "-t", query]); // exec гасит прошлый расчёт
        else calcOut = "";
        if (mode === 4) findT.restart();
    }
    onModeChanged: { sel = 0; flick.contentY = 0; if (mode >= 3) queryChanged(); if (mode !== 4) files = []; }
    // список сжался без нового запроса (закрылось окно в windows) — курсор за концом, cur пустой
    onFlatChanged: sel = Math.max(0, Math.min(sel, flat.length - 1))

    onVisibleChanged: if (visible) input.forceActiveFocus()

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-launcher"

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        opacity: root.t
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Stage {
        id: stage

        Panel {
            id: panel
            x: (stage.width - width) / 2
            y: 150 + 24 * (1 - root.t)
            width: 880
            height: Math.min(stage.height - 260, 34 + 66 + 10 + 14 + 14 + body.height + 26)
            opacity: root.t
            padding: 0
            tab: "Quest Board"
            tabKanji: "依頼"
            MouseArea { anchors.fill: parent }

            // поиск: пилюля, красная каретка, чипы режимов
            Rectangle {
                id: search
                x: 28
                y: 34 // clear of the title tab
                width: parent.width - 56
                height: 66
                radius: 10
                color: Theme.s2
                border { width: 1; color: Theme.fade(Theme.gold, input.activeFocus ? 0.55 : 0.25) }

                Icon { id: lens; x: 24; anchors.verticalCenter: parent.verticalCenter; text: "\u{F0349}"; color: Theme.grey; font.pixelSize: 22 }
                TextInput {
                    id: input
                    anchors { left: lens.right; leftMargin: 16; right: chips.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    font { family: Theme.ui; pixelSize: 22 }
                    color: Theme.fg
                    selectionColor: Theme.s3
                    clip: true
                    cursorDelegate: Rectangle {
                        width: 2
                        color: Theme.accent
                        Timer { running: input.activeFocus; interval: 500; repeat: true; onTriggered: parent.opacity = 1 - parent.opacity }
                    }
                    Text {
                        visible: !input.text
                        x: 6
                        text: ["Search apps", "Color from Kamura ink, the wallpaper or a palette", "Find a window", "2 + 2, 20 usd to eur…", "Find a file or folder"][root.mode]
                        font: input.font
                        color: Theme.mute
                    }
                    Keys.onPressed: e => {
                        if (e.key === Qt.Key_Escape) root.close();
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.mode === 4 && (e.modifiers & Qt.ControlModifier) ? root.reveal() : root.launch();
                        else if (e.key === Qt.Key_Tab) root.mode = (root.mode + 1) % root.modes.length;
                        else if (e.key === Qt.Key_Backtab) root.mode = (root.mode + root.modes.length - 1) % root.modes.length;
                        else if (e.key === Qt.Key_Down) root.move(1, 0);
                        else if (e.key === Qt.Key_Up) root.move(-1, 0);
                        else if (e.key === Qt.Key_Right && (!input.text || input.cursorPosition === input.text.length) && root.flat.length) root.move(0, 1);
                        else if (e.key === Qt.Key_Left && (!input.text || input.cursorPosition === 0) && root.flat.length) root.move(0, -1);
                        else return;
                        e.accepted = true;
                    }
                }
                Row {
                    id: chips
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Repeater {
                        model: root.modes
                        Rectangle {
                            required property string modelData
                            required property int index
                            width: chip.width + 32
                            height: chip.height + 20
                            radius: height / 2
                            color: root.mode === index ? Theme.accent : "transparent"
                            Behavior on color { ColorAnimation { duration: 160 } }
                            Lb { id: chip; anchors.centerIn: parent; text: parent.modelData; px: 11; color: root.mode === parent.index ? Theme.accentText : Theme.grey }
                            TapHandler { onTapped: { root.mode = parent.index; input.forceActiveFocus(); } }
                        }
                    }
                }
            }

            // what the current mode does (was the board's subtitle)
            Row {
                id: hint
                x: 30
                y: search.y + search.height + 10
                height: 14
                spacing: 8
                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: Theme.hilite }
                Lb { anchors.verticalCenter: parent.verticalCenter; text: ["apps — pick your quest", "style — colours of the outpost", "windows — rejoin a hunt", "calc — the smithy's ledger", "files — ↵ open · ctrl ↵ show its folder"][root.mode]; px: 10; color: Theme.gold }
            }

            Flickable {
                id: flick
                anchors { left: parent.left; right: parent.right; top: hint.bottom; bottom: parent.bottom; topMargin: 14; leftMargin: 28; rightMargin: 28; bottomMargin: 26 }
                contentHeight: body.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                function ensure(y, h) {
                    if (y < contentY) contentY = Math.max(0, y);
                    else if (y + h > contentY + height) contentY = y + h - height;
                }

                Column {
                    id: body
                    width: flick.width

                    // calc: ответ крупно, Enter — скопировать
                    Card {
                        visible: root.mode === 3
                        width: body.width
                        title: root.calcOut ? "result · ↵ copy" : "result · qalc"
                        kanji: "算"
                        Num { width: parent.width; elide: Text.ElideRight; text: root.calcOut || "—"; font.pixelSize: 96 }
                    }

                    // files: rows, best match first
                    Card {
                        visible: root.mode === 4
                        width: body.width
                        title: root.query.trim() ? `files · ${root.files.length}${root.files.length === 40 ? "+" : ""}` : "opened lately"
                        kanji: "巻物"
                        Column {
                            width: parent.width
                            Text {
                                visible: !root.files.length
                                height: 40
                                verticalAlignment: Text.AlignVCenter
                                text: root.noFd ? "File search needs fd: sudo pacman -S fd" : root.query.trim() ? finder.running || findT.running ? "Tracking…" : "No trace of it." : "Type a name to track it down."
                                color: Theme.mute
                                font { family: Theme.ui; pixelSize: 15 }
                            }
                            Repeater {
                                model: root.mode === 4 ? root.files.length : 0
                                Item {
                                    id: fr
                                    required property int index
                                    readonly property var f: root.files[index] ?? ({ name: "", dir: "", when: 0 })
                                    readonly property bool on: root.sel === index
                                    width: parent.width
                                    height: 50
                                    onOnChanged: if (on) flick.ensure(mapToItem(body, 0, 0).y - 4, height + 8)
                                    Rectangle {
                                        anchors { fill: parent; topMargin: 2; bottomMargin: 2 }
                                        radius: 8
                                        visible: fr.on || fh.hovered
                                        color: fr.on ? Theme.accent : Theme.fade(Theme.accent, 0.18)
                                        border { width: 1; color: Theme.fade(Theme.gold, fr.on ? 0.8 : 0.3) }
                                    }
                                    Icon { id: fi; x: 14; anchors.verticalCenter: parent.verticalCenter; text: root.fileIcon(fr.f); font.pixelSize: 22; color: fr.on ? Theme.accentText : Theme.gold }
                                    Column {
                                        anchors { left: parent.left; leftMargin: 52; right: fw.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
                                        Text { width: parent.width; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: fr.f.name; color: fr.on ? Theme.accentText : Theme.fg; font { family: Theme.ui; pixelSize: 15; weight: Font.Bold } }
                                        Text { width: parent.width; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: fr.f.dir; color: fr.on ? Theme.fade(Theme.accentText, 0.75) : Theme.grey; font { family: Theme.ui; pixelSize: 12 } }
                                    }
                                    Lb { id: fw; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: root.ago(fr.f.when); px: 9; color: fr.on ? Theme.accentText : Theme.grey }
                                    HoverHandler { id: fh; cursorShape: Qt.PointingHandCursor }
                                    TapHandler { onTapped: { root.sel = fr.index; root.launch(); } }
                                }
                            }
                        }
                    }

                    // по индексу, а не по массиву: новый blocks (буква в поиске, запуск, recent) не пересоздаёт ~160 ячеек
                    // с иконками и слоями — им только меняются данные
                    Repeater {
                        id: blockRep
                        model: root.blocks.length

                        Item {
                            id: block
                            required property int index
                            readonly property var modelData: root.blocks[index] ?? ({ head: "", items: [] })
                            readonly property Item g: card.g
                            width: body.width
                            height: card.height + (index ? 14 : 0)

                            // a section card per block: "◆ ALL APPS · 40 · A–F 全" over a dashed rule, the grid below
                            Card {
                                id: card
                                readonly property Item g: grid
                                y: block.index ? 14 : 0
                                width: parent.width
                                title: block.modelData.head + (block.modelData.sub ? ` · ${block.modelData.sub}` : "") + (block.modelData.all && root.range ? ` · ${root.range}` : "")
                                kanji: ({ recent: "近", "all apps": "全", results: "結果", windows: "窓" })[block.modelData.head] ?? "色"
                                Grid {
                                    id: grid
                                    y: 6 // room for a swatch's ring above the disc
                                    columns: 6
                                    rowSpacing: 22
                                    Repeater {
                                        model: block.modelData.items.length
                                        Cell { items: block.modelData.items; gy: block.y + card.y + card.padding + card.headH + grid.y }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // алфавит справа: буквы в окне — белые, клик — к первой на эту букву
            Column {
                visible: root.mode === 0 && !root.query && !!root.allGrid
                anchors { right: parent.right; rightMargin: 9; top: flick.top; topMargin: 46 }
                spacing: 3
                Repeater {
                    model: [..."ABCDEFGHIJKLMNOPQRSTUVWXYZ"]
                    Text {
                        required property string modelData
                        width: 12
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        font { family: Theme.mono; pixelSize: 10 }
                        color: root.range.includes(modelData) ? Theme.fg : Theme.mute
                        TapHandler { onTapped: root.jump(parent.modelData) }
                    }
                }
            }
        }
    }

    // буквы всех приложений, чьи ряды сейчас видны: «A–F»
    readonly property var allItems: blocks.find(b => b.all)?.items ?? []
    readonly property Item allGrid: { const i = blocks.findIndex(b => b.all); return blockRep.count > i && i >= 0 ? blockRep.itemAt(i)?.g ?? null : null; }
    readonly property string range: {
        if (!allGrid || !allItems.length) return "";
        const top = allGrid.mapToItem(body, 0, 0).y, rh = 88 + 10 + 20 + 22; // круг, отступ, подпись, зазор
        const r0 = Math.max(0, Math.floor((flick.contentY - top) / rh)), r1 = Math.floor((flick.contentY + flick.height - top) / rh);
        const seen = allItems.slice(r0 * 6, (r1 + 1) * 6).map(a => a.name[0].toUpperCase());
        return seen.length ? seen[0] === seen[seen.length - 1] ? seen[0] : `${seen[0]}–${seen[seen.length - 1]}` : "";
    }
    function jump(l) {
        const i = allItems.findIndex(a => a.name[0].toUpperCase() >= l);
        if (i < 0) return;
        sel = allItems[i].k;
        flick.contentY = Math.min(Math.max(0, flick.contentHeight - flick.height), allGrid.mapToItem(body, 0, 0).y + Math.floor(i / 6) * (88 + 10 + 20 + 22));
    }

    // приложение: круг 88 с глифом или иконкой точками, подпись — совпавшие буквы белые
    component Cell: Column {
        id: cell
        required property int index
        property var items: []
        readonly property var modelData: items[index] ?? ({ name: "", hl: [] })
        readonly property bool on: root.sel === modelData.k
        // окно layer-shell Quickshell пересоздаёт на каждое открытие, и Image грузит текстуру даже скрытым: 160 иконок —
        // ~60 мс первого кадра. Вне прокрутки (с запасом в ряд) ячейка пустая и без иконки, высоту держит сама
        property real gy // y сетки в body
        readonly property bool near: gy + y < flick.contentY + flick.height + 140 && gy + y + height > flick.contentY - 140
        width: (body.width - 32) / 6 // inside a Card: its padding off both sides
        height: 88 + spacing + label.implicitHeight
        spacing: 10
        onOnChanged: if (on) flick.ensure(mapToItem(body, 0, 0).y - 8, height + 8) // 8 — кольцо образца над кругом

        Rectangle {
            id: disc
            visible: cell.near
            anchors.horizontalCenter: parent.horizontalCenter
            width: 88
            height: 88
            radius: cell.modelData.fill ? 44 : 10
            color: cell.modelData.fill ?? Theme.s2
            border { width: 1; color: cell.modelData.fill ? Theme.s3 : Theme.fade(Theme.gold, cell.on ? 0.9 : 0.2) }
            Rectangle { // chosen: a crimson wash and a soft aura
                visible: !cell.modelData.fill
                anchors { fill: parent; margins: 1 }
                radius: parent.radius
                opacity: cell.on ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 160 } }
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.accent }
                    GradientStop { position: 1; color: Qt.darker(Theme.accent, 1.5) }
                }
            }
            Rectangle { visible: cell.on && !cell.modelData.fill; anchors { fill: parent; margins: -6 } radius: parent.radius + 4; color: "transparent"; border { width: 5; color: Theme.fade(Theme.glow, 0.16) } } // чёрный образец на панели
            // образец под курсором — кольцо вокруг: залить белым — пропал бы цвет. dot — акцент палитры, что стоит сейчас — точка
            Rectangle { visible: cell.on && !!cell.modelData.fill; anchors.centerIn: parent; width: 104; height: 104; radius: 52; color: "transparent"; border { width: 2; color: Theme.fg } }
            Rectangle { id: inner; visible: !!cell.modelData.dot; anchors.centerIn: parent; width: 40; height: 40; radius: 20; color: cell.modelData.dot ?? "transparent" }
            Rectangle { visible: !!cell.modelData.now; anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: Theme.on(inner.visible ? inner.color : disc.color) }
            Icon {
                anchors.centerIn: parent
                visible: !!cell.modelData.glyph
                text: cell.modelData.glyph ?? ""
                font.pixelSize: 36
                color: Theme.fg
            }
            Image {
                anchors.centerIn: parent
                visible: !cell.modelData.glyph && status === Image.Ready
                width: 44
                height: 44
                source: cell.near ? cell.modelData.src ?? "" : ""
                sourceSize: Qt.size(44, 44)
                asynchronous: true
                retainWhileLoading: true // ячейке сменили приложение — старая иконка, пока грузится новая
                // rise: icons keep their own colours — recognisable at a glance
            }
            TapHandler { onTapped: { root.sel = cell.modelData.k; root.launch(); } }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
        Text {
            id: label
            visible: cell.near
            width: parent.width - 8
            anchors.horizontalCenter: parent.horizontalCenter
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            textFormat: Text.StyledText
            readonly property var hl: cell.modelData.hl ?? []
            text: [...cell.modelData.name].map((c, i) => {
                const e = c === "<" ? "&lt;" : c === "&" ? "&amp;" : c;
                return hl.includes(i) ? `<font color="${Theme.fg}">${e}</font>` : e;
            }).join("")
            font { family: Theme.ui; pixelSize: 14 }
            color: cell.on ? Theme.fg : Theme.grey
        }
    }
}
