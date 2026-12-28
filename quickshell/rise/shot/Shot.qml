import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// скриншот: экран замирает (grim в файл, кадр под оверлеем) и гаснет; область — белая рамка 1px с точками по углам
// и размером Doto, у курсора лупа — пиксели точками в круге и цвет. Режимы — чипы в пилюле снизу.
// Выстрел: рамка вспыхивает белым (запись — красным), снимок уже в буфере и в папке, карточка в углу; клик — правка (Editor)
Scope {
    id: root

    readonly property var modes: ["region", "window", "screen", "record", "text"] // text — read the area (tesseract) into the clipboard
    readonly property var delays: [0, 3, 13]
    readonly property string run: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

    property int mode: 0
    property int delay: 0
    property string frozen: ""
    property var scr: null
    // всё ниже — в пикселях макета (Stage); логические = × Theme.s, кадра — × k
    property var wins: []       // окна текущего ws: { x, y, w, h }
    property rect drag: Qt.rect(0, 0, 0, 0) // w = 0 — ничего не выбрано
    property real mx: 0
    property real my: 0
    readonly property var hover: wins.find(w => mx >= w.x && mx < w.x + w.w && my >= w.y && my < w.y + w.h) ?? null
    readonly property rect sel: mode === 2 ? Qt.rect(0, 0, stage.width, stage.height)
        : mode === 1 ? (hover ? Qt.rect(hover.x, hover.y, hover.w, hover.h) : Qt.rect(0, 0, 0, 0))
        : drag
    readonly property real k: frozenImg.sourceSize.width / Math.max(1, stage.width)

    // последний выстрел: для вспышки и карточки
    property string shot: ""
    property string shotWhat: ""
    property string shotDims: ""
    property rect shotRect
    property bool shotRec: false
    property bool shotText: false

    function open() {
        if (aim.visible) return;
        scr = Quickshell.screens.find(s => s.name === Wm.monitor.name) ?? Quickshell.screens[0];
        Wm.refresh();
        picker.unloadImage(frozenImg.source); // холст держит кадр в памяти, пока не выгрузим
        freeze.next = `${run}/rise-frozen-${Date.now()}.ppm`; // ponytail: ppm без сжатия — grim 90 мс против 450 у png
        freeze.exec(["sh", "-c", 'rm -f "$3"/rise-frozen-*; grim -t ppm -o "$1" "$2" && echo ok', "sh", scr.name, freeze.next, run]);
    }
    function close() { aim.shown = false; }
    // rise: in use for shell.qml's Lazy — the overlay, the shot card, the editor, or grim/vips still at work
    readonly property bool busy: aim.visible || fired.visible || editor.busy || freeze.running || take.running || ocr.running

    function fire() {
        const r = sel.width > 2 && sel.height > 2 ? sel : Qt.rect(0, 0, stage.width, stage.height);
        const full = r.width === stage.width && r.height === stage.height;
        const s = Theme.s, w = Math.round(r.width * s), h = Math.round(r.height * s);
        const x = Math.round(scr.x + r.x * s), y = Math.round(scr.y + r.y * s);
        shotRect = r;
        shotRec = mode === 3;
        shotText = mode === 4;
        shotWhat = `${modes[mode]} · ${Qt.formatTime(new Date(), "hh:mm")}`;
        shotDims = `${w}×${h}`;
        // оверлей гаснет сразу, без анимации: запись и снимок с таймером идут с живого экрана
        aim.snap = true;
        aim.shown = false;
        if (shotRec) {
            const g = full ? `-w ${scr.name}` : `-w region -region ${w}x${h}+${x}+${y}`;
            Quickshell.execDetached(["sh", "-c", `sleep ${delay}; notify-send -a "shot · rec" "Recording." "ctrl+alt+r — стоп"; `
                + `gpu-screen-recorder ${g} ${Sys.recArgs()} -o "$(xdg-user-dir VIDEOS)/rec-$(date +%F_%H-%M-%S).mp4"`]);
            return fx.restart();
        }
        // без таймера режем замёрзший кадр — что видел, то и снял; с таймером снимаем живой экран
        // vips, в отличие от magick, падает на рамке за краем кадра на пиксель — дробный масштаб, поэтому зажимаем
        const cx = Math.round(r.x * k), cy = Math.round(r.y * k);
        const crop = `${cx} ${cy} ${Math.min(Math.round(r.width * k), frozenImg.sourceSize.width - cx)} ${Math.min(Math.round(r.height * k), frozenImg.sourceSize.height - cy)}`;
        if (shotText) {
            fx.restart();
            return ocr.exec(["sh", Quickshell.shellPath("shot/ocr.sh"), String(delay), crop, `${x},${y} ${w}x${h}`, frozen]);
        }
        take.exec(["sh", "-c", `d="$(xdg-user-dir PICTURES)/shots"; mkdir -p "$d"; f="$d/shot-$(date +%F_%H-%M-%S).png"
            if [ "$1" = 0 ]; then vips crop "$4" "$f[compression=1]" $2 2>/dev/null; else sleep "$1"; grim -g "$3" "$f"; fi \
                && wl-copy -t image/png < "$f" && printf '%s' "$f"`,
            "sh", String(delay), crop, `${x},${y} ${w}x${h}`, frozen]);
    }

    Process {
        id: freeze
        property string next
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim()) return;
                root.frozen = freeze.next; // только теперь: файл дописан
                root.mode = 0;
                root.drag = Qt.rect(0, 0, 0, 0);
                const s = Theme.s;
                // окна текущего ws — только если компоновщик говорит их геометрию (Wm.caps.geometry)
                root.wins = !Wm.caps.geometry ? [] : Wm.windows
                    .filter(t => t.ws === Wm.focusedWs && !t.hidden && t.w > 0)
                    .sort((a, b) => b.floating - a.floating) // плавающие сверху
                    .map(t => ({ x: (t.x - root.scr.x) / s, y: (t.y - root.scr.y) / s, w: t.w / s, h: t.h / s }));
                aim.snap = false;
                aim.shown = true;
                stage.forceActiveFocus();
            }
        }
    }
    Process {
        id: take
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) return;
                root.shot = text;
                fx.restart();
            }
        }
    }

    Process { id: ocr } // says itself what it read (a notification)

    Editor { id: editor }

    // ============ прицел ============
    PanelWindow {
        id: aim

        // t: 0 → 1 за Theme.t. Открывается кадр сразу (он и так совпадает с экраном), гаснет целиком; snap — без анимации
        property bool shown: false
        property bool snap: false
        property real t: shown ? 1 : 0
        Behavior on t { enabled: !aim.snap; NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

        screen: root.scr
        visible: t > 0
        anchors { left: true; right: true; top: true; bottom: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "rise-shot"

        Stage {
            id: stage
            opacity: aim.shown ? 1 : aim.t
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) root.close();
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.fire();
                else if (e.key === Qt.Key_Space) root.mode = 1;
                else if (e.key === Qt.Key_Tab) root.mode = (root.mode + 1) % root.modes.length;
                else if (e.key === Qt.Key_Backtab) root.mode = (root.mode + root.modes.length - 1) % root.modes.length;
                else if (e.key === Qt.Key_T) root.delay = (root.delay + 1) % 3;
                else return;
                e.accepted = true;
            }

            Image {
                id: frozenImg
                anchors.fill: parent
                source: root.frozen ? "file://" + root.frozen : "" // кэш общий с лупой и пипеткой: кадр декодится раз, не трижды
            }

            // всё вне рамки гаснет; пока рамки нет — гаснет слегка
            Item {
                anchors.fill: parent
                opacity: aim.t
                readonly property color c: Theme.fade(Theme.bg, root.sel.width ? 0.74 : 0.35)
                readonly property rect r: root.sel.width ? root.sel : Qt.rect(0, 0, 0, 0)
                Rectangle { width: parent.width; height: parent.r.y; color: parent.c }
                Rectangle { y: parent.r.y + parent.r.height; width: parent.width; height: parent.height - y; color: parent.c }
                Rectangle { y: parent.r.y; width: parent.r.x; height: parent.r.height; color: parent.c }
                Rectangle { x: parent.r.x + parent.r.width; y: parent.r.y; width: parent.width - x; height: parent.r.height; color: parent.c }
            }

            // перекрестье — пунктир точками через весь экран
            Dots { y: Math.round(root.my) - 4; width: parent.width; height: 8; opacity: 0.5 * aim.t; tint: Theme.silver }
            Dots { x: Math.round(root.mx) - 4; width: 8; height: parent.height; opacity: 0.5 * aim.t; tint: Theme.silver }

            // рамка: 1px White, трети точками, точки по углам; сверху режим и размер
            Item {
                id: vf
                visible: root.sel.width > 0
                opacity: aim.t
                x: root.sel.x
                y: root.sel.y
                width: root.sel.width
                height: root.sel.height

                // rise · sunbreak: a brass frame with a faint inner rim, softly rounded at the corners
                Rectangle { anchors.fill: parent; radius: 3; color: "transparent"; border { width: 1.5; color: Theme.gold } }
                Rectangle { anchors { fill: parent; margins: 4 } visible: vf.width > 24 && vf.height > 24; radius: 2; color: "transparent"; border { width: 1; color: Theme.fade(Theme.gold, 0.22) } }
                Repeater {
                    model: 2
                    Item {
                        required property int index
                        anchors.fill: parent
                        Dots { x: parent.width * (index + 1) / 3 - 4; width: 8; height: parent.height; opacity: 0.4 }
                        Dots { y: parent.height * (index + 1) / 3 - 4; width: parent.width; height: 8; opacity: 0.4 }
                    }
                }
                Repeater {
                    model: 4
                    Handle {
                        required property int index
                        x: (index % 2 ? vf.width : 0) - width / 2
                        y: (index > 1 ? vf.height : 0) - height / 2
                    }
                }

                // над рамкой; у верхнего края — внутри
                Item {
                    y: vf.y > 70 ? -height - 18 : 18
                    width: parent.width
                    height: dims.height
                    Row {
                        x: 2
                        anchors.bottom: parent.bottom
                        spacing: 10
                        // запись — красная точка: единственное «живое» на экране
                        Rectangle { visible: root.mode === 3; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; color: Theme.accent }
                        Lb { text: root.modes[root.mode]; color: Theme.gold }
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 2
                        spacing: 14
                        Lb { anchors.bottom: parent.bottom; text: `${Math.round(root.sel.width * root.k)}×${Math.round(root.sel.height * root.k)} px` }
                        Num { id: dims; text: `${Math.round(root.sel.width * Theme.s)}×${Math.round(root.sel.height * Theme.s)}` }
                    }
                }
            }

            // лупа: пиксели под курсором ×12, каждый — точка (Dm с шагом в пиксель), снизу координаты и цвет
            Item {
                id: loupe
                readonly property int px: Math.floor(root.mx * root.k)
                readonly property int py: Math.floor(root.my * root.k)
                readonly property int zoom: 12
                opacity: aim.t
                x: root.mx + 24 + width > stage.width ? root.mx - 24 - width : root.mx + 24
                y: root.my + 24 + height > stage.height ? root.my - 24 - height : root.my + 24
                width: 180
                height: 240

                // цвет пикселя: читаем из 1×1 холста, он прячется под лупой
                Canvas {
                    id: picker
                    property string hex: "#000000"
                    x: 90
                    y: 90
                    width: 1
                    height: 1
                    onImageLoaded: requestPaint()
                    onPaint: {
                        const g = getContext("2d"), src = frozenImg.source.toString();
                        if (!isImageLoaded(src)) return loadImage(src);
                        g.drawImage(src, loupe.px, loupe.py, 1, 1, 0, 0, 1, 1);
                        const d = g.getImageData(0, 0, 1, 1).data;
                        hex = "#" + [d[0], d[1], d[2]].map(v => v.toString(16).padStart(2, "0")).join("").toUpperCase();
                    }
                    Connections { target: loupe; function onPxChanged() { picker.requestPaint(); } function onPyChanged() { picker.requestPaint(); } }
                }

                Rectangle { x: 6; y: 6; width: 168; height: 168; radius: 84; color: Theme.bg; border { width: 1; color: Theme.fade(Theme.gold, 0.5) } }
                // 13 × 13 пикселей; сетка точек совпадает с пикселями: центр — середина 7-й клетки
                Item {
                    x: 12
                    y: 12
                    width: 13 * loupe.zoom
                    height: 13 * loupe.zoom
                    layer.enabled: true
                    layer.effect: Dm { step: loupe.zoom; circle: true }
                    Image {
                        source: frozenImg.source
                        smooth: false
                        width: frozenImg.sourceSize.width * loupe.zoom
                        height: frozenImg.sourceSize.height * loupe.zoom
                        x: (6 - loupe.px) * loupe.zoom
                        y: (6 - loupe.py) * loupe.zoom
                    }
                }
                Rectangle { x: 80; y: 80; width: 20; height: 20; radius: 10; color: "transparent"; border { width: 1.5; color: Theme.glow } }
                Ring { width: 180; height: 180; n: 48; dot: 3; on: Theme.gold; off: Theme.goldDim }
                // four brass studs on the ring, like the rivets of a hunter's scope
                Repeater {
                    model: 4
                    Diamond {
                        required property int index
                        size: 9
                        color: Theme.gold
                        x: 90 + 88.5 * Math.cos(index * Math.PI / 2) - size / 2
                        y: 90 + 88.5 * Math.sin(index * Math.PI / 2) - size / 2
                    }
                }

                Pill {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                    height: 44
                    pad: 18
                    spacing: 12
                    Num { anchors.verticalCenter: parent.verticalCenter; text: `${Math.round(root.mx * Theme.s)} · ${Math.round(root.my * Theme.s)}`; font.pixelSize: 26 }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; radius: 6; color: picker.hex; border { width: 1; color: Theme.s3 } }
                    Lb { anchors.verticalCenter: parent.verticalCenter; text: picker.hex; px: 11 }
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.CrossCursor
                property point from
                onPositionChanged: e => {
                    root.mx = e.x;
                    root.my = e.y;
                    if (pressed && root.mode !== 1 && root.mode !== 2)
                        root.drag = Qt.rect(Math.min(from.x, e.x), Math.min(from.y, e.y), Math.abs(e.x - from.x), Math.abs(e.y - from.y));
                }
                onPressed: e => {
                    if (root.mode === 1 || root.mode === 2) return root.fire(); // окно или экран — снимаем по клику
                    from = Qt.point(e.x, e.y);
                    root.drag = Qt.rect(e.x, e.y, 0, 0);
                }
            }

            // режимы и таймер — чипы в пилюле, под ней клавиши; доезжают снизу
            Column {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 44 - 24 * (1 - aim.t) }
                opacity: aim.t
                spacing: 12
                // rise · sunbreak: the Snapshot plate — crest and title, then the mode chips
                Pill {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 60
                    pad: 12
                    spacing: 6
                    Item {
                        width: plate.width + 16
                        height: 36
                        Row {
                            id: plate
                            x: 4
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            Crest { anchors.verticalCenter: parent.verticalCenter; size: 30 }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                Text { text: "Snapshot"; color: Theme.fg; font { family: Theme.dot; pixelSize: 15; weight: Font.Bold; letterSpacing: 1.2 } }
                                Text { text: "写真"; color: Theme.fade(Theme.gold, 0.7); font { family: Theme.brush; pixelSize: 11 } }
                            }
                        }
                    }
                    Sep {}
                    Repeater {
                        model: root.modes
                        Chip {
                            required property string modelData
                            required property int index
                            text: modelData
                            on: index === root.mode
                            onClicked: root.mode = index
                        }
                    }
                    Sep {}
                    Chip {
                        text: root.delay ? `${root.delays[root.delay]}s` : "timer"
                        on: root.delay > 0
                        onClicked: root.delay = (root.delay + 1) % 3
                    }
                }
                Pill {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 36
                    pad: 22
                    spacing: 28
                    Repeater {
                        model: ["drag select", "space window", "tab mode", "t timer", "↵ capture", "esc cancel"]
                        Lb { required property string modelData; text: modelData; px: 10 }
                    }
                }
            }
        }
    }

    // ============ выстрел: рамка вспыхивает, снимок въезжает карточкой в правый нижний угол ============
    PanelWindow {
        id: fired
        screen: root.scr
        visible: false
        anchors { left: true; right: true; top: true; bottom: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region { item: root.shotRec || root.shotText ? null : card } // мимо карточки клики проходят насквозь
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "rise-shot"

        Stage {
            id: fstage

            // вспышка: снятая область светится белым и гаснет. Запись — красная рамка снаружи, без заливки и свечения:
            // рекордер стартует, пока она гаснет, в кадр попасть не должна. ponytail: у записи всего экрана рамка за краем — не видна
            Rectangle {
                id: flash
                readonly property real o: root.shotRec ? 4 : 0
                x: root.shotRect.x - o
                y: root.shotRect.y - o
                width: root.shotRect.width + o * 2
                height: root.shotRect.height + o * 2
                radius: 4
                color: root.shotRec ? "transparent" : Theme.fade(Theme.gold, 0.12)
                border { width: 2; color: root.shotRec ? Theme.accent : Theme.gold }
                layer.enabled: fired.visible && !root.shotRec
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Theme.glow
                    shadowBlur: 0.7
                    blurMax: 20
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                }
            }

            // rise · sunbreak: the card is an Elgado panel with a crimson aura — the fresh catch; snapshot in a brass frame
            Panel {
                id: card
                property real t: 0
                visible: !root.shotRec && !root.shotText
                x: fstage.width - 28 - width + 48 * (1 - t)
                y: fstage.height - 28 - height
                opacity: t
                width: 360
                height: col.height + 36
                padding: 0
                glowing: 0.6

                Column {
                    id: col
                    x: 16
                    y: 18
                    width: parent.width - 32
                    spacing: 16
                    Item {
                        width: parent.width
                        height: 184
                        layer.enabled: true
                        layer.effect: MultiEffect { maskEnabled: true; maskSource: thumbMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                        Rectangle { anchors.fill: parent; color: Theme.s2 }
                        Image {
                            anchors.fill: parent
                            source: root.shot ? "file://" + root.shot : ""
                            sourceSize: Qt.size(328, 184)
                            fillMode: Image.PreserveAspectCrop
                            cache: false // после правки тот же путь — перечитать
                        }
                    }
                    Item {
                        width: parent.width
                        height: cdims.height
                        Num { id: cdims; x: 8; text: root.shotDims; font.pixelSize: 30 }
                        Lb { anchors { right: parent.right; rightMargin: 8; bottom: parent.bottom } text: root.shotWhat; px: 11 }
                    }
                    Row {
                        x: 8
                        spacing: 8
                        Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: Theme.accent }
                        Lb { text: "copied · click to edit"; px: 10; color: Theme.fade(Theme.gold, 0.8) }
                    }
                }
                // brass rim over the snapshot, concentric with the card
                Rectangle { x: col.x - 1; y: col.y - 1; width: 330; height: 186; radius: Theme.corner(24) + 1; color: "transparent"; border { width: 1; color: Theme.fade(Theme.gold, 0.55) } }
                Rectangle { id: thumbMask; width: 328; height: 184; radius: Theme.corner(24); visible: false; layer.enabled: true }

                TapHandler { onTapped: { fx.stop(); fired.visible = false; editor.open(root.shot, root.scr); } }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }

        // вспышка гаснет за 0.9 с, карточка доезжает справа, висит пару секунд и уходит тем же путём
        SequentialAnimation {
            id: fx
            PropertyAction { target: fired; property: "visible"; value: true }
            ParallelAnimation {
                NumberAnimation { target: flash; property: "opacity"; from: 1; to: 0; duration: 900; easing.type: Easing.OutQuad }
                NumberAnimation { target: card; property: "t"; from: 0; to: 1; duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide }
            }
            PauseAnimation { duration: 2200 }
            NumberAnimation { target: card; property: "t"; to: 0; duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide }
            PropertyAction { target: fired; property: "visible"; value: false }
        }
    }

    // rise · sunbreak: a selection handle — a brass ring with a crimson bead
    component Handle: Rectangle {
        width: 16
        height: 16
        radius: 8
        color: Theme.bg
        border { width: 1.5; color: Theme.gold }
        Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: Theme.glow }
    }
    // a brass diamond between groups on a plate
    component Sep: Item {
        width: 20
        height: 36
        Diamond { anchors.centerIn: parent; size: 7; color: Theme.fade(Theme.gold, 0.7) }
    }

    // пунктир: ряд или столбец точек шагом 8 — линия толщиной 8 даёт ровно один ряд. tint — цвет точек
    component Dots: Image {
        property color tint: Theme.gold
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft
        verticalAlignment: Image.AlignTop
        source: "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8"><circle cx="4" cy="4" r="1.2" fill="#${Theme.hex(tint)}"/></svg>`)
    }
}
