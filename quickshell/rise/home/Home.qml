import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// rise · sunbreak — home, drawn over the wallpaper (windows cover it). Bottom-left: the hunt clock — the crest and the
// date, the time in great Cinzel capitals, a greeting brushed over a crimson stroke, and a line of tidings.
// Right: the bento — the widgets chosen and ordered in Options → HOME (Theme.state.widgets, widths in Theme.kinds), on a
// 3×3 grid of 220 cells, each drawn as a Sunbreak panel. A widget that doesn't fit isn't shown, as before.
PanelWindow {
    id: root

    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "rise-home"

    readonly property bool home: (Hyprland.focusedWorkspace?.toplevels.values.length ?? 0) === 0
    Binding { target: SysStats; property: "detailed"; value: root.home || Sys.deckOpen }
    // not in a delegate: a destroyed Binding doesn't restore — remove the widget and cava would run forever
    Binding { target: Cava; property: "active"; value: root.home && bento.model.some(w => w.id === "cava") }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var en: Qt.locale("en_US")
    readonly property var player: Media.player
    readonly property var buds: Bluetooth.devices.values.find(d => d.connected && d.batteryAvailable) ?? null
    readonly property string hello: { const h = clock.date.getHours(); return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"; }
    readonly property string who: Theme.state.name || Quickshell.env("USER")
    function week(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
        return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
    }
    function hm(sec) { const h = Math.floor(sec / 3600); return `${h}:${String(Math.floor(sec / 60) % 60).padStart(2, "0")}`; }

    // a soft shade behind the clock and the bento, so they read on any wallpaper (heavier on bright walls)
    Rectangle {
        anchors.fill: parent
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.fade(Theme.bg, 0.5 + 0.3 * Theme.wallBright) }
            GradientStop { position: 0.45; color: Theme.fade(Theme.bg, 0.12 * Theme.wallBright) }
            GradientStop { position: 0.6; color: Theme.fade(Theme.bg, 0.12 * Theme.wallBright) }
            GradientStop { position: 1; color: Theme.fade(Theme.bg, 0.45 + 0.3 * Theme.wallBright) } }
    }

    Stage {
        id: stage

        // ---- a soft pool of ink behind the clock ----
        Shape {
            x: 0
            y: stage.height - 560
            width: 1000
            height: 560
            opacity: 0.55 + 0.3 * Theme.wallBright
            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: 380; centerY: 360; centerRadius: 560
                    focalX: 380; focalY: 360
                    GradientStop { position: 0; color: Theme.fade(Theme.bg, 0.85) }
                    GradientStop { position: 0.55; color: Theme.fade(Theme.bg, 0.45) }
                    GradientStop { position: 1; color: Theme.fade(Theme.bg, 0) }
                }
                PathRectangle { width: 1000; height: 560 }
            }
        }

        // ---- the hunt clock ----
        Column {
            x: 150
            anchors { bottom: parent.bottom; bottomMargin: 84 }
            spacing: 6

            Row {
                spacing: 16
                Crest { anchors.verticalCenter: parent.verticalCenter; size: 50 }
                Lb {
                    anchors.verticalCenter: parent.verticalCenter
                    text: `${root.en.toString(clock.date, "dddd · d MMMM")} · week ${root.week(clock.date)}`
                    px: 15
                    color: Theme.gold
                }
            }
            Row {
                topPadding: 8
                Num { text: Theme.hh(clock.date); font.pixelSize: 210 }
                Num {
                    text: ":"
                    font.pixelSize: 210
                    color: Theme.accent
                    opacity: Theme.state.blink && blink.dim ? 0.25 : 1
                    Behavior on opacity { NumberAnimation { duration: 400 } }
                }
                Num { text: Qt.formatTime(clock.date, "mm"); font.pixelSize: 210 }
            }
            Item {
                width: greet.implicitWidth + 80
                height: 54
                Brush { anchors.fill: parent; color: Theme.accent; opacity: 0.92; seed: 3 }
                Text {
                    id: greet
                    anchors { left: parent.left; leftMargin: 30; verticalCenter: parent.verticalCenter; verticalCenterOffset: 1 }
                    text: `${root.hello}, ${root.who}.`
                    color: Theme.on(Theme.accent)
                    font { family: Theme.ui; pixelSize: 26; weight: Font.Bold }
                }
            }
            Row {
                topPadding: 14
                spacing: 26
                Meta { icon: "\u{F009A}"; text: `${Notes.list.length} notification${Notes.list.length === 1 ? "" : "s"}` }
                Meta { visible: Weather.ok; icon: Weather.glyph(Weather.now?.code ?? 0, Weather.now?.day); text: `${Math.round(Weather.now?.temp ?? 0)}° ${Weather.name(Weather.now?.code)}` }
                Meta { visible: !!root.buds; icon: "\u{F02CB}"; text: `${root.buds?.name ?? ""} · ${Math.round((root.buds?.battery ?? 0) * 100)}%` }
            }
        }
        QtObject { id: blink; property bool dim: false }
        Timer { running: root.home && Theme.state.blink; interval: 1000; repeat: true; onTriggered: blink.dim = !blink.dim }

        // ---- a hanging inscription: 月下の狩人, "the hunter under the moon" — decoration only ----
        Column {
            x: bentoX - 92
            y: 130
            spacing: 4
            opacity: 0.5
            Repeater {
                model: [..."月下の狩人"]
                Text { required property string modelData; anchors.horizontalCenter: parent.horizontalCenter; text: modelData; color: Theme.fg; font { family: Theme.brush; pixelSize: 44 } }
            }
            Item { width: 1; height: 10 }
            Hanko { anchors.horizontalCenter: parent.horizontalCenter; size: 32; glyph: "狩" }
        }

        // ---- the bento: cells 220, gap 20, 3×3; order and choice from Options → HOME ----
        readonly property real bentoX: stage.width - 100 - (3 * 220 + 2 * 20)
        Repeater {
            id: bento
            model: {
                const out = [];
                let r = 0, c = 0;
                for (const id of Theme.state.widgets ?? []) {
                    const w = Theme.kinds[id];
                    if (!w) continue;
                    if (c + w > 3) { r++; c = 0; }
                    if (r > 2) break;
                    out.push({ id, w, x: stage.bentoX + c * 240, y: 110 + r * 240 });
                    c += w;
                }
                return out;
            }
            Loader {
                required property var modelData
                x: modelData.x
                y: modelData.y
                sourceComponent: ({ weather: weatherW, calendar: calendarW, cpu: cpuW, ram: ramW, gpu: gpuW, disk: diskW,
                                    battery: batteryW, buds: budsW, player: playerW, system: systemW, cat: catW, cava: cavaW })[modelData.id] ?? null
            }
        }
    }
    readonly property real bentoX: stage.bentoX

    // ---- widgets ----
    // weather — Expedition
    Component {
        id: weatherW
        W {
            Column {
                anchors.centerIn: parent
                spacing: 4
                Title { width: 170; text: "expedition"; kanji: "天候"; px: 10 }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    topPadding: 6
                    spacing: 10
                    Icon { anchors.verticalCenter: parent.verticalCenter; text: Weather.glyph(Weather.now?.code ?? 3, Weather.now?.day); font.pixelSize: 44; color: Theme.silver }
                    Num { anchors.verticalCenter: parent.verticalCenter; text: Weather.ok ? Math.round(Weather.now.temp) + "°" : "--"; font.pixelSize: 54 }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; width: 180; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: Weather.name(Weather.now?.code); color: Theme.fg; font { family: Theme.ui; pixelSize: 15; weight: Font.Bold; capitalization: Font.Capitalize } }
                Lb { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.days[0] ? `${Math.round(Weather.days[0].max)}° / ${Math.round(Weather.days[0].min)}°` : ""; px: 10; color: Theme.hilite }
            }
        }
    }
    // calendar — the month, the day in great Cinzel, the week with today's kanji seal
    Component {
        id: calendarW
        W {
            Column {
                x: 22; y: 22
                width: parent.width - 44
                spacing: 2
                Title { width: parent.width; text: root.en.monthName(clock.date.getMonth()); kanji: "暦"; px: 10 }
                Row {
                    spacing: 10
                    Num { text: clock.date.getDate(); font.pixelSize: 96 }
                    Hanko { anchors.verticalCenter: parent.verticalCenter; size: 34; glyph: Theme.kanjiDays[clock.date.getDay()] }
                }
                Row {
                    width: parent.width
                    Repeater {
                        model: ["M", "T", "W", "T", "F", "S", "S"]
                        Text {
                            required property string modelData
                            required property int index
                            readonly property bool today: (clock.date.getDay() + 6) % 7 === index
                            width: parent.width / 7
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            font { family: Theme.ui; pixelSize: 12; weight: Font.Bold }
                            color: today ? Theme.hilite : Theme.grey
                            Diamond { visible: parent.today; anchors { top: parent.bottom; topMargin: 3; horizontalCenter: parent.horizontalCenter } size: 6; color: Theme.accent }
                        }
                    }
                }
            }
        }
    }
    Component { id: cpuW; RingW { f: SysStats.cpu; value: Math.round(SysStats.cpu * 100); label: "health · cpu %"; tint: Theme.health } }
    Component { id: ramW; RingW { f: SysStats.mem; value: Math.round(SysStats.mem * 100); label: "stamina · ram %"; tint: Theme.stamina } }
    Component { id: gpuW; RingW { f: SysStats.gpu; value: Math.round(SysStats.gpu * 100); label: `gpu · ${Math.round(SysStats.gpuTemp)}°`; tint: Theme.teal } }
    Component { id: diskW; RingW { f: SysStats.disks[0]?.used ?? 0; value: Math.round((SysStats.disks[0]?.used ?? 0) * 100); label: "pouch · disk %"; tint: Theme.silver } }
    Component {
        id: batteryW
        RingW {
            readonly property var bat: UPower.displayDevice
            f: bat.percentage
            value: Math.round(bat.percentage * 100)
            label: bat.state === UPowerDeviceState.Charging ? "charging" : "battery"
            tint: bat.state === UPowerDeviceState.Charging ? Theme.teal : bat.percentage < 0.15 ? Theme.accent : Theme.gold
        }
    }
    Component {
        id: budsW
        RingW {
            f: root.buds ? root.buds.battery : Sys.vol
            value: Math.round((root.buds ? root.buds.battery : Sys.vol) * 100)
            label: root.buds?.name ?? "volume"
            tint: Theme.teal
            icon: root.buds ? "\u{F02CB}" : "\u{F057E}"
        }
    }
    // player — Now Playing
    Component {
        id: playerW
        W {
            span: 2
            Item {
                id: art
                x: 26
                anchors.verticalCenter: parent.verticalCenter
                width: 150; height: 150
                property real turn: 0
                Timer { running: root.home && Media.playing; interval: 33; repeat: true; onTriggered: art.turn = (art.turn + 360 / 14 / 30) % 360 }
                Rectangle { anchors { fill: parent; margins: -5 } radius: width / 2; color: "transparent"; border { width: 1; color: Theme.fade(Theme.gold, 0.5) } }
                Art { anchors.fill: parent; rotation: art.turn; url: root.player?.trackArtUrl ?? ""; step: 5 }
            }
            Column {
                anchors { left: art.right; leftMargin: 24; right: parent.right; rightMargin: 26; verticalCenter: parent.verticalCenter }
                spacing: 4
                Title { width: parent.width; text: "now playing"; kanji: "音"; px: 10 }
                Text { width: parent.width; topPadding: 6; elide: Text.ElideRight; text: root.player?.trackTitle || "Silence in the village"; color: Theme.fg; font { family: Theme.ui; pixelSize: 20; weight: Font.Bold } }
                // the artist — or, while synced lyrics are known (lrclib), the line being sung, in MH yellow
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    readonly property bool sung: Media.lyrics.length > 0 && Media.line >= 0
                    text: sung ? "♪ " + Media.lyrics[Media.line][1] : root.player?.trackArtist ?? ""
                    color: sung ? Theme.hilite : Theme.grey
                    font { family: Theme.ui; pixelSize: 14; weight: sung ? Font.Bold : Font.Normal }
                }
                Item { width: 1; height: 8 }
                Gauge { width: parent.width; height: 8; f: root.player?.lengthSupported && root.player.length > 0 ? Media.position / root.player.length : 0; color: Theme.silver }
                Item { width: 1; height: 8 }
                Controls { size: 20; play: 44 }
            }
        }
    }
    // system — the Guild Card
    Component {
        id: systemW
        W {
            span: 3
            Column {
                x: 28; y: 22
                width: parent.width - 56
                spacing: 10
                Row {
                    width: parent.width
                    Title { width: parent.width - huntCol.width - 16; text: "guild card"; kanji: "狩人"; px: 11 }
                    Item { width: 16; height: 1 }
                    Column {
                        id: huntCol
                        Lb { anchors.right: parent.right; text: "hunt time"; px: 9 }
                        Num { anchors.right: parent.right; text: root.hm(SysStats.uptime); font.pixelSize: 26; color: Theme.hilite }
                    }
                }
                Row {
                    spacing: 14
                    Text { width: Math.min(implicitWidth, 380); elide: Text.ElideRight; text: root.who; color: Theme.fg; font { family: Theme.dot; pixelSize: 26; weight: Font.Bold } }
                    Row { anchors.baseline: parent.children[0].baseline; spacing: 4
                        Text { text: "HR"; color: Theme.gold; font { family: Theme.dot; pixelSize: 14; weight: Font.Bold } }
                        Text { text: Quests.rank; color: Theme.hilite; font { family: Theme.dot; pixelSize: 20; weight: Font.Bold } } }
                }
                Grid {
                    width: parent.width
                    columns: 2
                    columnSpacing: 28
                    rowSpacing: 4
                    readonly property real cw: (width - columnSpacing) / 2
                    Stat { width: parent.cw; name: "health"; sub: "cpu"; f: SysStats.cpu; value: Math.round(SysStats.cpu * 100) + "%"; tint: Theme.health }
                    Stat { width: parent.cw; name: "stamina"; sub: "memory"; f: SysStats.mem; value: SysStats.memUsed.toFixed(1) + " G"; tint: Theme.stamina }
                    Stat { width: parent.cw; name: "pouch"; sub: SysStats.disks[0]?.mount ?? "disk"; f: SysStats.disks[0]?.used ?? 0; value: Math.round((SysStats.disks[0]?.used ?? 0) * 100) + "%"; tint: Theme.teal }
                    Stat { width: parent.cw; name: "forge"; sub: "gpu"; f: SysStats.gpu; value: Math.round(SysStats.gpuTemp) + "°"; tint: Theme.accent }
                }
            }
        }
    }
    Component {
        id: catW
        W {
            id: cw
            Gif { anchors { fill: parent; margins: 6 } playing: root.home; bg: Theme.s1 }
        }
    }
    // cava — the hunting horn's song as flowing bars, mirrored from the middle
    Component {
        id: cavaW
        W {
            Title { x: 22; y: 18; width: parent.width - 44; text: "song"; kanji: "笛"; px: 10 }
            Row {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 26 }
                spacing: 6
                Repeater {
                    model: 15
                    Item {
                        required property int index
                        readonly property real v: Cava.bars[Math.abs(index - 7)] ?? 0
                        width: 6; height: 130
                        Rectangle {
                            anchors.centerIn: parent
                            width: 6
                            height: Math.max(6, parent.height * parent.v)
                            radius: 3
                            gradient: Gradient {
                                GradientStop { position: 0; color: Theme.glow }
                                GradientStop { position: 0.5; color: Theme.accent }
                                GradientStop { position: 1; color: Theme.glow }
                            }
                            Behavior on height { NumberAnimation { duration: 90 } }
                        }
                    }
                }
            }
        }
    }

    // a bento cell as a Sunbreak panel: span × 220 wide, 220 tall
    component W: Panel {
        property int span: 1
        width: span * 220 + (span - 1) * 20
        height: 220
        padding: 0
    }
    // a ring gauge cell: brushed arc in its tint, the value in Cinzel, a label beneath
    component RingW: W {
        id: rw
        property real f
        property int value
        property string label
        property color tint: Theme.fg
        property string icon: ""
        Ring { anchors { fill: parent; margins: 18 } dot: 7; f: rw.f; on: rw.tint; off: Theme.s3 }
        Column {
            anchors.centerIn: parent
            Icon { visible: !!rw.icon; anchors.horizontalCenter: parent.horizontalCenter; text: rw.icon; font.pixelSize: 24; color: rw.tint }
            Num { anchors.horizontalCenter: parent.horizontalCenter; text: rw.value; font.pixelSize: 54 }
            Lb { anchors.horizontalCenter: parent.horizontalCenter; topPadding: 6; width: 130; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: rw.label; px: 9 }
        }
    }
    component Meta: Row {
        property string icon
        property string text
        spacing: 8
        Icon { anchors.verticalCenter: parent.verticalCenter; text: parent.icon; font.pixelSize: 16; color: Theme.gold }
        Lb { anchors.verticalCenter: parent.verticalCenter; text: parent.text; px: 12; color: Theme.silver }
    }
    // a stat row like the Anomaly Research panel: "◆ Health · cpu ........ 12%", a slim gauge beneath, a dashed rule
    component Stat: Column {
        property string name
        property string sub
        property real f
        property string value
        property color tint
        spacing: 5
        Item {
            width: parent.width
            height: 20
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7
                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 7; color: Theme.fg }
                Text { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.parent.name; color: Theme.fg; font { family: Theme.ui; pixelSize: 15; weight: Font.Bold; capitalization: Font.Capitalize } }
                Lb { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.parent.sub; px: 9 }
            }
            Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: parent.parent.value; color: Theme.hilite; font { family: Theme.ui; pixelSize: 15; weight: Font.Bold } }
        }
        Gauge { x: 14; width: parent.width - 14; height: 7; f: parent.f; color: parent.tint }
        Dash { width: parent.width }
    }
}
