import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs
import qs.components
import qs.settings
import qs.services

// быстрые настройки: Super+A или клик по трею. Панель 470 у правого края, прижата к низу, выезжает справа: часы, пилюли Wi-Fi/Bluetooth,
// круглые плитки, слайдеры (залитое — белая пилюля, пустое — точки), мини-плеер, уведомления. Окна за ней гаснут на 35%
PanelWindow {
    id: root

    signal powerRequested
    signal settingsRequested
    signal questsRequested

    property bool open: false
    readonly property real cw: col.width - 32 // inside a card
    // peeked — открыта наведением на правый край (Hot): клавиатуру не забирает, курсор ушёл с панели — закрывается сама
    property bool peeked: false
    function toggle() { peeked = false; open = !open; }
    function close() { open = false; }
    // клик внутри — панель приколота: дальше закрывается как обычно (esc, мимо), наведение её больше не решает
    function pin() { peeked = false; }
    function peek() {
        if (open) return;
        peeked = true;
        open = true;
    }
    // открытый список: "wifi" | "bt" — под пилюлями (Picker), "rec" — под плитками (Rec), "sink" — под громкостью (Outputs), "" — ничего
    property string pick: ""
    onOpenChanged: if (open) Sys.earRun([]); else { pick = ""; notes.held = null; }
    // курсор 500мс вне панели и полосы Hot — закрываем. seen: Hyprland не отдаёт курсор свежей поверхности, пока мышь не сдвинется —
    // до первого движения неизвестно, где он, и панель ждёт (иначе у неподвижного курсора открывалась и тут же закрывалась)
    Timer { interval: 500; running: root.open && root.peeked && seen.hovered && !keep.hovered && !edge.hovered; onTriggered: root.close() }

    property real t: open ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open && !peeked ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-quick"

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var net: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var btDev: Bluetooth.devices.values.find(d => d.connected) ?? null
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.35 * root.t
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Stage {
        id: stage
        HoverHandler { id: seen }
        // зона наведения: панель и полоса до края экрана — курсор у самого края не считается «ушёл», иначе она закрылась бы
        // и тут же открылась. Панель внутри зоны, а не соседом: HoverHandler кнопки (клетки режимов, строки Picker) гасит
        // наведение соседа под собой, а предка — нет
        Item {
            anchors { right: parent.right; top: parent.top; topMargin: 28 }
            width: panel.width + panel.anchors.rightMargin
            height: panel.height + 14
            HoverHandler { id: keep }
            Panel {
                id: panel
                anchors { right: parent.right; rightMargin: 16 - 30 * (1 - root.t); top: parent.top; topMargin: 6 }
                width: 470
                height: flick.height + 58
                opacity: root.t
                padding: 0
                tab: "Hunter's Kit"
                tabKanji: "道具袋"
                focus: true
                Keys.onEscapePressed: root.close()
                MouseArea { anchors.fill: parent } // клик по панели не закрывает

                // never taller than the screen: what doesn't fit scrolls (a long quest log, a picker open)
                Flickable {
                    id: flick
                    x: 20
                    y: 34
                    width: parent.width - 40
                    height: Math.min(col.height, stage.height - 28 - 34 - 24 - 20)
                    contentHeight: col.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: col
                    width: flick.width
                    spacing: 10

                    Item {
                        width: parent.width
                        height: 44
                        Column {
                            x: 4
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Num { text: `${Theme.hh(clock.date)}:${Qt.formatTime(clock.date, "mm")}`; font.pixelSize: 30 }
                            Lb { text: Qt.locale("en_US").toString(clock.date, "dddd · d MMMM"); px: 10; color: Theme.hilite }
                        }
                        Row {
                            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                            spacing: 14
                            Round { icon: "\u{F0BC1}"; onClicked: { root.close(); root.questsRequested(); } } // quest log (a scroll)
                            Round { icon: "\u{F0493}"; onClicked: { root.close(); root.settingsRequested(); } } // настройки; шеллы — в их SHELL
                            Round { icon: "\u{F0425}"; onClicked: { root.close(); root.powerRequested(); } }
                        }
                    }

                    Card {
                        title: "connections"; kanji: "通信"
                        width: parent.width
                        height: implicitHeight
                        padding: 12
                        Column {
                            width: parent.width
                            spacing: 12
                            Row {
                                width: parent.width
                                spacing: 12
                                Pill {
                                    on: Networking.wifiEnabled
                                    icon: on ? "\u{F05A9}" : "\u{F05AA}"
                                    name: "Wi-Fi"
                                    sub: !on ? "off" : (Networking.connectivity === NetworkConnectivity.Portal ? "sign in · " : "") + (root.net?.name ?? "no network")
                                    picked: root.pick === "wifi"
                                    onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                                    onMenu: root.pick = picked ? "" : "wifi"
                                }
                                Pill {
                                    on: root.bt?.enabled ?? false
                                    icon: on ? "\u{F00AF}" : "\u{F00B2}"
                                    name: "Bluetooth"
                                    sub: !on ? "off" : root.btDev?.name ?? "on"
                                    picked: root.pick === "bt"
                                    onClicked: if (root.bt) root.bt.enabled = !root.bt.enabled
                                    onMenu: root.pick = picked ? "" : "bt"
                                }
                            }

                            Picker { width: parent.width; kind: root.pick; onTouched: root.pin() }

                            // наушники Nothing / CMF (Sys.ear): имя и заряд, под ними шумодав — клетки как у режимов питания
                            Column {
                                visible: !!Sys.ear
                                width: parent.width
                                spacing: 10
                                Item {
                                    width: parent.width
                                    height: 20
                                    Lb { x: 6; text: Sys.buds?.name ?? "" }
                                    Lb {
                                        anchors.right: parent.right
                                        rightPadding: 6
                                        text: ["l", "r", "case"].filter(k => Sys.ear?.[k] !== undefined).map(k => `${k} ${Sys.ear[k]}`).join(" · ")
                                        color: Theme.fg
                                    }
                                }
                                Rectangle {
                                    id: anc
                                    width: parent.width
                                    height: 44
                                    radius: Theme.corner(27)
                                    color: Theme.s2
                                    readonly property real cell: (width - 12) / Sys.ancModes.length
                                    readonly property int at: Sys.ancModes.findIndex(m => m[0] === Sys.ear?.mode)
                                    Rectangle {
                                        visible: anc.at >= 0
                                        x: 6 + anc.cell * anc.at
                                        y: 6
                                        width: anc.cell
                                        height: parent.height - 12
                                        radius: 6
                                        color: Theme.accent
                                        Behavior on x { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                                    }
                                    Repeater {
                                        model: Sys.ancModes
                                        Item {
                                            id: am
                                            required property var modelData
                                            required property int index
                                            x: 6 + anc.cell * index
                                            width: anc.cell
                                            height: anc.height
                                            Lb { anchors.centerIn: parent; text: am.modelData[1]; color: anc.at === am.index ? Theme.fg : Theme.grey }
                                            TapHandler { onTapped: { root.pin(); Sys.setAnc(am.modelData[0]); } }
                                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Card {
                        title: "tools"; kanji: "道具"
                        width: parent.width
                        height: implicitHeight
                        padding: 12
                        Column {
                            width: parent.width
                            spacing: 12
                            Grid {
                                width: parent.width
                                columns: 4
                                rowSpacing: 14
                                Tile { icon: "\u{F009B}"; name: "dnd"; on: Theme.state.dnd; onClicked: Theme.state.dnd = !Theme.state.dnd }
                                Tile { visible: !!Wm.caps.nightLight; icon: "\u{F0594}"; name: "night"; on: Sys.night; onClicked: Sys.toggleNight() }
                                Tile { icon: "\u{F001D}"; name: "airplane"; on: Sys.air; onClicked: Sys.toggleAir() }
                                Tile { icon: "\u{F0176}"; name: "caffeine"; on: Sys.caffeine; onClicked: Sys.caffeine = !Sys.caffeine }
                                Tile { icon: on ? "\u{F036C}" : "\u{F036D}"; name: "mic"; on: Sys.micOn; onClicked: Sys.toggleMic() }
                                Tile { icon: "\u{F044A}"; name: "record"; on: Sys.rec; picked: root.pick === "rec"; onClicked: { root.close(); Sys.toggleRec(); } onMenu: root.pick = picked ? "" : "rec" }
                                Tile { icon: "\u{F0483}"; name: "vpn"; on: Sys.vpn; onClicked: Sys.toggleVpn() }
                                Tile { icon: "\u{F050E}"; name: "dark"; on: !Theme.light; onClicked: Theme.setLight(!Theme.light) }
                            }

                            Rec { width: parent.width; visible: root.pick === "rec"; onTouched: root.pin(); onStart: { root.close(); Sys.toggleRec(); } }
                        }
                    }

                    Card {
                        title: "levels"; kanji: "調整"
                        width: parent.width
                        height: implicitHeight
                        padding: 12
                        Column {
                            width: parent.width
                            spacing: 12
                            Slider { icon: "\u{F00E0}"; visible: Sys.hasBri; value: Sys.bri; onMoved: v => Sys.setBri(v) }
                            // right-click: the outputs to play through
                            Slider { icon: Sys.muted ? "\u{F075F}" : "\u{F057E}"; value: Sys.muted ? 0 : Sys.vol; onMoved: v => Sys.setVol(v); onMenu: root.pick = root.pick === "sink" ? "" : "sink" }
                            Outputs { width: parent.width; shown: root.pick === "sink"; onTouched: root.pin() }
                        }
                    }

                    Card {
                        title: "power"; kanji: "力"
                        width: parent.width
                        height: implicitHeight
                        padding: 12
                        Column {
                            width: parent.width
                            spacing: 12
                            // режим питания, как в caelestia: четыре клетки, белая заливка переезжает к выбранной; засечки — сила.
                            // ultra — ещё 60 Гц и без анимаций, blur и теней (Rules.modes)
                            // справа — игровой режим, как в caelestia (Rules.store.game): без анимаций, blur, теней и зазоров, tearing
                            Row {
                                width: parent.width
                                spacing: 12
                                Rectangle {
                                    id: modes
                                    width: parent.width - game.width - 12
                                    height: 44
                                    radius: 10
                                    color: Theme.s2
                                    border { width: 1; color: Theme.fade(Theme.gold, 0.18) }
                                    readonly property real cell: (width - 12) / Rules.modeCount
                                    Rectangle {
                                        x: 6 + modes.cell * Rules.mode
                                        y: 6
                                        width: modes.cell
                                        height: parent.height - 12
                                        radius: 6
                                        gradient: Gradient { orientation: Gradient.Horizontal
                                            GradientStop { position: 0; color: Qt.darker(Theme.accent, 1.25) }
                                            GradientStop { position: 1; color: Theme.accent } }
                                        Behavior on x { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                                    }
                                    Repeater {
                                        model: Rules.modeCount
                                        Item {
                                            id: mc
                                            required property int index
                                            readonly property bool on: Rules.mode === index
                                            x: 6 + modes.cell * index
                                            width: modes.cell
                                            height: modes.height
                                            Row {
                                                anchors.centerIn: parent
                                                spacing: 10
                                                Row {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    spacing: 3
                                                    Repeater {
                                                        model: 4
                                                        Rectangle {
                                                            required property int index
                                                            anchors.bottom: parent.bottom
                                                            width: 4
                                                            height: 6 + index * 4
                                                            radius: 2
                                                            color: index <= mc.index ? (mc.on ? Theme.accentText : Theme.fg) : (mc.on ? Theme.fade(Theme.accentText, 0.35) : Theme.s3)
                                                        }
                                                    }
                                                }
                                                Lb { anchors.verticalCenter: parent.verticalCenter; text: Rules.modes[mc.index].short; color: mc.on ? Theme.accentText : Theme.grey }
                                            }
                                            TapHandler { onTapped: { root.pin(); Rules.setMode(mc.index); } }
                                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                                        }
                                    }
                                }
                                Rectangle {
                                    id: game
                                    width: 44
                                    height: 44
                                    radius: 10
                                    color: Rules.gaming ? Theme.accent : Theme.s2
                                    border { width: 1; color: Theme.fade(Theme.gold, Rules.gaming ? 0.8 : 0.18) }
                                    Behavior on color { ColorAnimation { duration: Theme.t } }
                                    Icon { anchors.centerIn: parent; text: "\u{F0297}"; font.pixelSize: 22; color: Theme.fg }
                                    TapHandler { onTapped: { root.pin(); Rules.store.game = !Rules.store.game; } }
                                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                                }
                            }
                        }
                    }

                    Card {
                        title: "song"; kanji: "音"
                        width: parent.width
                        height: implicitHeight
                        padding: 12
                        // only while something is actually on — an idle browser tab doesn't count
                        visible: !!(Media.player?.trackTitle)
                        Column {
                            width: parent.width
                            spacing: 12
                            // мини-плеер
                            Rectangle {
                                visible: !!Media.player
                                width: parent.width
                                height: 52
                                color: "transparent"
                                Art { id: mart; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 48; height: 48; step: 4; url: Media.player?.trackArtUrl ?? "" }
                                Column {
                                    anchors { left: mart.right; leftMargin: 16; right: mctl.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
                                    Text { width: parent.width; elide: Text.ElideRight; text: Media.player?.trackTitle || "Nothing on"; font { family: Theme.ui; pixelSize: 16; weight: Font.DemiBold } color: Theme.fg }
                                    Text { width: parent.width; elide: Text.ElideRight; text: Media.player?.trackArtist ?? ""; font { family: Theme.ui; pixelSize: 13 } color: Theme.grey }
                                }
                                Controls { id: mctl; anchors { right: parent.right; rightMargin: 0; verticalCenter: parent.verticalCenter } size: 18; play: 38 }
                            }
                        }
                    }

                    Card {
                        id: questCard
                        title: "quest log"; kanji: "依頼"
                        width: parent.width
                        height: implicitHeight
                        padding: 12
                        visible: Notes.list.length > 0
                        Column {
                            width: parent.width
                            spacing: 12
                            Item {
                                width: parent.width
                                height: 20
                                Lb { x: 0; text: Notes.list.length ? `${Notes.list.length} waiting` : "all quiet"; px: 10; color: Theme.grey }
                                Lb {
                                    anchors.right: parent.right
                                    rightPadding: 6
                                    visible: Notes.list.length > 0
                                    text: "clear all"
                                    color: Theme.fg
                                    TapHandler { onTapped: { root.pin(); Notes.clear(); } }
                                }
                            }

                            // карточки уведомлений, свежие сверху; не влезли — листаются
                            ListView {
                                id: notes
                                width: parent.width
                                // fills what is left of the screen under the quest log heading, never past it — scrolls inside
                                height: Math.min(contentHeight, Math.max(140, (stage.height - 28 - 34 - 24 - 20) - questCard.y - 12 - 30 - 20 - 12 - 12))
                                clip: true
                                spacing: 10
                                // by app: a folded app shows its newest card and how many wait under it. While a reply is being
                                // written the cards stay as they are: the next message from the same app would take its place, text and all
                                property var held: null // { by: the notification being answered, cards }
                                property var unfolded: ({}) // app → true
                                function fold(app, open) { unfolded = Object.assign({}, unfolded, { [app]: open }); }
                                readonly property var cards: Notes.groups.reduce((a, g) => a.concat(unfolded[g.app] ? g.notes : g.notes.slice(0, 1)), [])
                                model: ScriptModel { values: notes.held && Notes.list.includes(notes.held.by) ? notes.held.cards.filter(n => Notes.list.includes(n)) : notes.cards }
                                cacheBuffer: 4000 // the card with the reply stays alive when scrolled away
                                boundsBehavior: Flickable.StopAtBounds

                                delegate: Rectangle {
                                    id: nc
                                    required property var modelData
                                    required property int index
                                    readonly property var n: modelData
                                    readonly property string app: n?.appName || "app"
                                    readonly property var mates: Notes.groups.find(g => g.app === app)?.notes ?? []
                                    readonly property bool open: !!notes.unfolded[app]
                                    // the line under the newest card (folded) or the oldest (unfolded)
                                    readonly property bool foot: mates.length > 1 && mates[open ? mates.length - 1 : 0] === n
                                    width: notes.width
                                    height: body.height + 32
                                    radius: 8
                                    color: Theme.s2
                                    border { width: 1; color: n?.urgency === NotificationUrgency.Critical ? Theme.glow : Theme.fade(Theme.gold, 0.18) }
                                    HoverHandler { id: nh }

                                    Rectangle {
                                        x: 18
                                        y: 16
                                        width: 42
                                        height: 42
                                        radius: 21
                                        color: Theme.s3
                                        Icon { anchors.centerIn: parent; text: "\u{F009A}"; visible: !nicon.visible }
                                        Image {
                                            id: nicon
                                            anchors.centerIn: parent
                                            width: 24
                                            height: 24
                                            visible: status === Image.Ready
                                            source: nc.n?.appIcon ? Quickshell.iconPath(nc.n.appIcon, true) : ""
                                            sourceSize: Qt.size(24, 24)
                                            layer.enabled: true
                                            layer.effect: Dm { step: 2 }
                                        }
                                    }
                                    Column {
                                        id: body
                                        x: 74
                                        y: 16
                                        width: parent.width - x - 18
                                        Lb { width: parent.width - 24; elide: Text.ElideRight; text: nc.n ? `${nc.app} · ${Notes.ago(nc.n, clock.date.getTime())}` : ""; px: 11 }
                                        Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: nc.n?.summary ?? ""; font { family: Theme.ui; pixelSize: 15; weight: Font.DemiBold } color: Theme.fg }
                                        Text {
                                            width: parent.width
                                            visible: !!text
                                            topPadding: 2
                                            wrapMode: Text.Wrap
                                            maximumLineCount: 3
                                            elide: Text.ElideRight
                                            textFormat: Text.PlainText
                                            text: nc.n?.body ?? ""
                                            font { family: Theme.ui; pixelSize: 14 }
                                            color: Theme.grey
                                        }
                                        NoteActions { width: parent.width; topPadding: 8; n: nc.n; onTouched: root.pin(); onReplyingChanged: { notes.held = replying ? { by: nc.n, cards: notes.cards.slice() } : null; if (replying) Qt.callLater(notes.positionViewAtIndex, nc.index, ListView.Contain); } }
                                        Item {
                                            visible: nc.foot
                                            width: parent.width
                                            height: 28
                                            Row {
                                                anchors.bottom: parent.bottom
                                                spacing: 6
                                                Icon { anchors.verticalCenter: parent.verticalCenter; text: nc.open ? "\u{F0143}" : "\u{F0140}"; font.pixelSize: 15; color: Theme.gold }
                                                Lb { anchors.verticalCenter: parent.verticalCenter; text: nc.open ? "fold" : `${nc.mates.length - 1} more`; px: 10; color: Theme.gold }
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.pin(); notes.fold(nc.app, !nc.open); } }
                                        }
                                    }
                                    // ×: this one, or the whole app while it is folded. Nothing is opened
                                    Text {
                                        visible: nh.hovered
                                        anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 9 }
                                        text: "×"
                                        color: xm.containsMouse ? Theme.glow : Theme.grey
                                        font { family: Theme.ui; pixelSize: 20; weight: Font.Bold }
                                        MouseArea {
                                            id: xm
                                            anchors { fill: parent; margins: -8 }
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: { root.pin(); for (const x of nc.open ? [nc.n] : nc.mates.slice()) x?.dismiss(); }
                                        }
                                    }
                                    // клик — действие по умолчанию (если есть) и убрать. invoke() сам закрывает уведомление, а с ним
                                    // и эту карточку — дальше только через свою ссылку, и dismiss, лишь если ещё живо
                                    TapHandler {
                                        onTapped: {
                                            root.pin();
                                            const it = nc.n;
                                            if (!it) return;
                                            it.actions.find(a => a.identifier === "default")?.invoke();
                                            if (it.tracked) it.dismiss();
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
    // полоса Hot: панель ложится поверх неё, курсор на ней держит панель, как и сама панель
    Item {
        anchors { right: parent.right; bottom: parent.bottom }
        width: 2
        height: Math.round(parent.height * 0.8)
        HoverHandler { id: edge }
    }

    // круглая кнопка в шапке
    component Round: Rectangle {
        property string icon
        signal clicked
        width: 44
        height: 44
        radius: 22
        color: rh.hovered ? Theme.s3 : Theme.s2
        border { width: 1; color: Theme.fade(Theme.gold, 0.4) }
        Icon { anchors.centerIn: parent; text: parent.icon; color: Theme.gold; font.pixelSize: 18 }
        HoverHandler { id: rh; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: { root.pin(); parent.clicked(); } }
    }
    // пилюля: вкл — белая, текст чёрный. Правый клик — список сетей/устройств, шеврон показывает, открыт ли
    component Pill: Rectangle {
        id: pill
        property bool on
        property bool picked
        signal menu
        property string icon
        property string name
        property string sub
        signal clicked
        width: (root.cw - 12) / 2
        height: 58
        radius: 10
        color: Theme.s2
        border { width: 1; color: Theme.fade(Theme.gold, on ? 0.7 : 0.18) }
        Rectangle { // lit: a crimson wash
            anchors { fill: parent; margins: 1 }
            radius: parent.radius
            opacity: pill.on ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.t } }
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.darker(Theme.accent, 1.35) }
                GradientStop { position: 1; color: Theme.accent } }
        }
        Rectangle {
            id: pi
            x: 9
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 40
            radius: 20
            color: pill.on ? Theme.fade(Theme.bg, 0.35) : Theme.s3
            Icon { anchors.centerIn: parent; text: pill.icon; font.pixelSize: 18; color: pill.on ? Theme.accentText : Theme.silver }
        }
        Column {
            anchors { left: pi.right; leftMargin: 12; right: chev.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            Text { text: pill.name; font { family: Theme.ui; pixelSize: 16; weight: Font.Bold } color: pill.on ? Theme.accentText : Theme.fg }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: pill.sub
                font { family: Theme.mono; pixelSize: 11; letterSpacing: 0.9; capitalization: Font.AllUppercase }
                color: pill.on ? Theme.accentText : Theme.fg
                opacity: 0.72
            }
        }
        Icon {
            id: chev
            anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
            text: "\u{F0140}"
            font.pixelSize: 18
            color: pill.on ? Theme.accentText : Theme.fg
            opacity: pill.picked ? 1 : 0.4
            rotation: pill.picked ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        }
        TapHandler { onTapped: { root.pin(); pill.clicked(); } }
        TapHandler { acceptedButtons: Qt.RightButton; onTapped: { root.pin(); pill.menu(); } }
    }
    // круглая плитка 68: вкл — белый круг. Правый клик — menu (у record — настройки записи), открыто — подпись белая
    component Tile: Column {
        id: tile
        property bool on
        property bool picked
        signal menu
        property string icon
        property string name
        signal clicked
        width: root.cw / 4
        spacing: 8
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 52
            height: 52
            radius: 26
            color: tile.on ? Theme.accent : Theme.s2
            border { width: 1; color: Theme.fade(Theme.gold, tile.on ? 0.85 : 0.2) }
            Behavior on color { ColorAnimation { duration: Theme.t } }
            Rectangle { anchors { fill: parent; margins: -5 } radius: width / 2; color: "transparent"; border { width: 4; color: Theme.fade(Theme.glow, tile.on ? 0.18 : 0) } }
            Icon { anchors.centerIn: parent; text: tile.icon; font.pixelSize: 20; color: tile.on ? Theme.accentText : Theme.silver }
            TapHandler { onTapped: { root.pin(); tile.clicked(); } }
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: { root.pin(); tile.menu(); } }
        }
        Lb { anchors.horizontalCenter: parent.horizontalCenter; text: tile.name; px: 10; color: tile.picked ? Theme.fg : Theme.grey }
    }
    // слайдер: залитая часть — белая пилюля с иконкой, пустая — ряд точек
    component Slider: Rectangle {
        id: sl
        property real value
        property string icon
        signal moved(real v)
        signal menu // right-click
        readonly property real shown: area.pressed && area.pressedButtons & Qt.LeftButton ? area.v : value
        width: root.cw
        height: 44
        radius: 10
        color: Theme.s2
        border { width: 1; color: Theme.fade(Theme.gold, 0.18) }
        // rise: the empty part is a thin ink line
        Rectangle {
            x: 22; width: parent.width - 44; height: 2; radius: 1
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.s3
        }
        Rectangle {
            width: Math.max(height, sl.width * sl.shown)
            height: parent.height
            radius: 10
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.darker(Theme.teal, 1.6) }
                GradientStop { position: 1; color: Theme.teal }
            }
            Behavior on width { enabled: !area.pressed; NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
            Icon { x: 18; anchors.verticalCenter: parent.verticalCenter; text: sl.icon; font.pixelSize: 21; color: Theme.bg }
        }
        Rectangle {
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            width: val.width + 16
            height: val.height + 8
            radius: Theme.corner(10)
            color: Theme.s2
            Lb { id: val; anchors.centerIn: parent; text: Math.round(sl.shown * 100) }
        }
        MouseArea {
            id: area
            property real v
            anchors.fill: parent
            preventStealing: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            function set(x) { v = Math.max(0, Math.min(1, x / width)); sl.moved(v); }
            onPressed: e => { root.pin(); if (e.button === Qt.RightButton) sl.menu(); else set(e.x); }
            onPositionChanged: e => { if (pressedButtons & Qt.LeftButton) set(e.x); }
        }
    }
}
