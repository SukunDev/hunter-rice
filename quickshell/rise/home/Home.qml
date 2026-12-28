import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Bluetooth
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

    readonly property bool home: Wm.focusedCount === 0
    Binding { target: SysStats; property: "detailed"; value: root.home || Sys.deckOpen }
    // not in a delegate: a destroyed Binding doesn't restore — remove the widget and cava would run forever
    Binding { target: Cava; property: "active"; value: root.home && bento.model.some(w => w.id === "cava") }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var en: Qt.locale("en_US")
    readonly property var player: Media.player
    readonly property var buds: Bluetooth.devices.values.find(d => d.connected && d.batteryAvailable) ?? null
    readonly property string hello: { const h = clock.date.getHours(); return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"; }
    readonly property string who: Theme.state.name || Quickshell.env("USER") || "hunter"
    function week(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
        return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
    }
    readonly property bool paperRim: Theme.light // small text straight on the wallpaper gets a rim of paper in the light theme
    function hm(sec) { const h = Math.floor(sec / 3600); return `${h}:${String(Math.floor(sec / 60) % 60).padStart(2, "0")}`; }

    // a soft shade behind the clock and the bento, so they read on any wallpaper (heavier on bright walls). In the light
    // theme the text is ink-dark: a light wash of paper, and the small lines get a paper rim (see paperRim) to hold on a
    // dark photo
    Rectangle {
        anchors.fill: parent
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.fade(Theme.bg, Theme.light ? 0.62 : 0.5 + 0.3 * Theme.wallBright) }
            GradientStop { position: 0.3; color: Theme.fade(Theme.bg, Theme.light ? 0.42 : 0.167 + 0.18 * Theme.wallBright) }
            GradientStop { position: 0.45; color: Theme.fade(Theme.bg, Theme.light ? 0.1 : 0.12 * Theme.wallBright) }
            GradientStop { position: 0.6; color: Theme.fade(Theme.bg, 0.12 * Theme.wallBright) }
            GradientStop { position: 1; color: Theme.fade(Theme.bg, 0.45 + 0.3 * Theme.wallBright) } }
    }

    Stage {
        id: stage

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
                    style: root.paperRim ? Text.Outline : Text.Normal
                    styleColor: Theme.fade(Theme.bg, 0.85)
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
                Meta { visible: Quests.pressing > 0; icon: "\u{F0BC1}"; text: `${Quests.pressing} quest${Quests.pressing === 1 ? "" : "s"} due` }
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

    // ---- widgets: each a Sunbreak card — "◆ Title · kanji" over a dashed rule, content beneath (as on Hunter Status) ----
    // weather — Expedition
    Component {
        id: weatherW
        W {
            title: "expedition"; kanji: "天候"
            Row {
                x: 18; y: 50
                spacing: 10
                Icon { anchors.verticalCenter: parent.verticalCenter; text: Weather.glyph(Weather.now?.code ?? 3, Weather.now?.day); font.pixelSize: 42; color: Theme.silver }
                Num { anchors.verticalCenter: parent.verticalCenter; text: Weather.ok ? Math.round(Weather.now.temp) + "°" : "--"; font.pixelSize: 50 }
            }
            Column {
                anchors { left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 18; bottom: parent.bottom; bottomMargin: 18 }
                spacing: 4
                Text { width: parent.width; elide: Text.ElideRight; text: Weather.ok ? Weather.name(Weather.now.code) : "no sky"; color: Theme.fg; font { family: Theme.ui; pixelSize: 15; weight: Font.Bold; capitalization: Font.Capitalize } }
                Dash { width: parent.width }
                Item {
                    width: parent.width; height: 16
                    Lb { anchors.verticalCenter: parent.verticalCenter; text: `feels ${Math.round(Weather.now?.feels ?? 0)}°`; px: 9 }
                    Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } textFormat: Text.StyledText; text: Weather.days[0] ? `<b><font color="${Theme.hilite}">${Math.round(Weather.days[0].max)}°</font></b> <font color="${Theme.grey}">${Math.round(Weather.days[0].min)}°</font>` : ""; font { family: Theme.ui; pixelSize: 12 } }
                }
            }
        }
    }
    // calendar — the month, the day in great Cinzel, the week with today's kanji seal
    Component {
        id: calendarW
        W {
            title: root.en.monthName(clock.date.getMonth()); kanji: "暦"
            Row {
                x: 18; y: 48
                spacing: 12
                Num { text: clock.date.getDate(); font.pixelSize: 82 }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    Hanko { size: 32; glyph: Theme.kanjiDays[clock.date.getDay()] }
                    Lb { text: root.en.dayName(clock.date.getDay(), Locale.ShortFormat); px: 10; color: Theme.hilite }
                }
            }
            Row {
                anchors { left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 18; bottom: parent.bottom; bottomMargin: 22 }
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
    Component { id: cpuW; MeterW { title: "health"; kanji: "体力"; f: SysStats.cpu; value: Math.round(SysStats.cpu * 100); unit: "%"; sub: `cpu · ${Math.round(SysStats.cpuTemp)}°c`; tint: Theme.health } }
    Component { id: ramW; MeterW { title: "stamina"; kanji: "持久"; f: SysStats.mem; value: Math.round(SysStats.mem * 100); unit: "%"; sub: `memory · ${SysStats.memUsed.toFixed(1)} of ${SysStats.memTotal.toFixed(0)} g`; tint: Theme.stamina } }
    Component { id: gpuW; MeterW { title: "forge"; kanji: "鍛冶"; f: SysStats.gpu; value: Math.round(SysStats.gpu * 100); unit: "%"; sub: `gpu · ${Math.round(SysStats.gpuTemp)}°c`; tint: Theme.teal } }
    Component { id: diskW; MeterW { title: "pouch"; kanji: "道具"; f: SysStats.disks[0]?.used ?? 0; value: Math.round((SysStats.disks[0]?.used ?? 0) * 100); unit: "%"; sub: `disk · ${SysStats.disks[0]?.mount ?? "root"}`; tint: Theme.silver } }
    Component {
        id: batteryW
        MeterW {
            readonly property var bat: UPower.displayDevice
            readonly property bool charging: bat.state === UPowerDeviceState.Charging
            title: "battery"; kanji: "電池"
            f: bat.percentage
            value: Math.round(bat.percentage * 100); unit: "%"
            sub: charging ? "charging" : UPower.onBattery ? "on battery" : "on ac"
            tint: charging ? Theme.teal : bat.percentage < 0.15 ? Theme.glow : Theme.gold
        }
    }
    Component {
        id: budsW
        MeterW {
            title: root.buds ? "buds" : "volume"; kanji: "耳"
            f: root.buds ? root.buds.battery : Sys.vol
            value: Math.round((root.buds ? root.buds.battery : Sys.vol) * 100); unit: "%"
            sub: root.buds?.name ?? (Sys.muted ? "muted" : "speaker")
            tint: Theme.teal
        }
    }
    // player — Song
    Component {
        id: playerW
        W {
            span: 2
            title: "song"; kanji: "音"
            Item {
                id: art
                x: 22
                y: 54
                width: 134; height: 134
                property real turn: 0
                Timer { running: root.home && Media.playing; interval: 33; repeat: true; onTriggered: art.turn = (art.turn + 360 / 14 / 30) % 360 }
                Rectangle { anchors { fill: parent; margins: -5 } radius: width / 2; color: "transparent"; border { width: 1; color: Theme.fade(Theme.gold, 0.5) } }
                Art { anchors.fill: parent; rotation: art.turn; url: root.player?.trackArtUrl ?? ""; step: 5 }
            }
            Column {
                id: info
                anchors { left: art.right; leftMargin: 22; right: parent.right; rightMargin: 22; top: art.top }
                spacing: 4
                Lb { id: src; width: parent.width; elide: Text.ElideRight; text: root.player?.identity ?? "silence"; px: 9; color: Theme.hilite }
                // the title takes two lines only when they fit above the progress bar; otherwise one, so the
                // artist / lyric line under it is never covered by the gauge
                Text {
                    id: ttl
                    width: parent.width
                    elide: Text.ElideRight
                    wrapMode: Text.Wrap
                    maximumLineCount: Math.max(1, Math.min(2, Math.floor((ctl.y - info.y - 6 - src.height - sub.height - 2 * info.spacing) / ttlFm.lineSpacing)))
                    text: root.player?.trackTitle || "Silence in the village"
                    color: Theme.fg
                    font { family: Theme.ui; pixelSize: 18; weight: Font.Bold }
                    FontMetrics { id: ttlFm; font: ttl.font }
                }
                Text {
                    id: sub
                    width: parent.width
                    elide: Text.ElideRight
                    readonly property bool sung: Media.lyrics.length > 0 && Media.line >= 0
                    text: sung ? "♪ " + Media.lyrics[Media.line][1] : root.player?.trackArtist ?? ""
                    color: sung ? Theme.hilite : Theme.grey
                    font { family: Theme.ui; pixelSize: 13; weight: sung ? Font.Bold : Font.Normal }
                }
            }
            Column {
                id: ctl
                anchors { left: art.right; leftMargin: 22; right: parent.right; rightMargin: 22; bottom: art.bottom }
                spacing: 6
                Gauge { width: parent.width; height: 7; f: root.player?.lengthSupported && root.player.length > 0 ? Media.position / root.player.length : 0; color: Theme.silver }
                Item {
                    width: parent.width; height: 40
                    Lb { anchors.verticalCenter: parent.verticalCenter; text: Media.time(Media.position); px: 9 }
                    Controls { anchors.centerIn: parent; size: 18; play: 40 }
                    Lb { anchors { right: parent.right; verticalCenter: parent.verticalCenter } visible: !!root.player?.lengthSupported; text: Media.time(root.player?.length); px: 9 }
                }
            }
        }
    }
    // system — the Guild Card
    Component {
        id: systemW
        W {
            span: 3
            title: "guild card"; kanji: "狩人"
            Row {
                x: 22; y: 46
                spacing: 14
                Text { id: who; width: Math.min(implicitWidth, 360); elide: Text.ElideRight; text: root.who; color: Theme.fg; font { family: Theme.dot; pixelSize: 26; weight: Font.Bold } }
                Row { anchors.baseline: who.baseline; spacing: 4
                    Text { text: "HR"; color: Theme.gold; font { family: Theme.dot; pixelSize: 14; weight: Font.Bold } }
                    Text { text: Quests.rank; color: Theme.hilite; font { family: Theme.dot; pixelSize: 20; weight: Font.Bold } } }
            }
            Column {
                anchors { right: parent.right; rightMargin: 22; top: parent.top; topMargin: 44 }
                Lb { anchors.right: parent.right; text: "hunt time"; px: 9 }
                Num { anchors.right: parent.right; text: root.hm(SysStats.uptime); font.pixelSize: 24; color: Theme.hilite }
            }
            Grid {
                anchors { left: parent.left; leftMargin: 22; right: parent.right; rightMargin: 22; bottom: parent.bottom; bottomMargin: 18 }
                columns: 2
                columnSpacing: 28
                rowSpacing: 6
                readonly property real cw: (width - columnSpacing) / 2
                Stat { width: parent.cw; name: "health"; sub: "cpu"; f: SysStats.cpu; value: Math.round(SysStats.cpu * 100) + "%"; tint: Theme.health }
                Stat { width: parent.cw; name: "stamina"; sub: "memory"; f: SysStats.mem; value: SysStats.memUsed.toFixed(1) + " G"; tint: Theme.stamina }
                Stat { width: parent.cw; name: "pouch"; sub: SysStats.disks[0]?.mount ?? "disk"; f: SysStats.disks[0]?.used ?? 0; value: Math.round((SysStats.disks[0]?.used ?? 0) * 100) + "%"; tint: Theme.teal }
                Stat { width: parent.cw; name: "forge"; sub: "gpu"; f: SysStats.gpu; value: Math.round(SysStats.gpuTemp) + "°"; tint: Theme.accent }
            }
        }
    }
    // cat — the Palico
    Component {
        id: catW
        W {
            title: "palico"; kanji: "猫"
            Gif { anchors { fill: parent; margins: 14; topMargin: 44 } playing: root.home; bg: Theme.s1 }
        }
    }
    // cava — the hunting horn's song as flowing bars, mirrored from the middle
    Component {
        id: cavaW
        W {
            title: "horn"; kanji: "笛"
            Row {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 22 }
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

    // a bento cell: a Sunbreak panel with a card heading — span × 220 wide, 220 tall
    component W: Panel {
        id: w
        property int span: 1
        property string title
        property string kanji
        width: span * 220 + (span - 1) * 20
        height: 220
        padding: 0
        Title { x: 18; y: 16; width: w.width - 36; text: w.title; kanji: w.kanji; px: 10 }
    }
    // a meter cell: the value large in Cinzel, a small ring beside it, what it measures, a slim gauge along the bottom
    component MeterW: W {
        id: mw
        property real f
        property int value
        property string unit
        property string sub
        property color tint: Theme.fg
        Row {
            x: 18; y: 54
            spacing: 4
            Num { text: mw.value; font.pixelSize: 60 }
            Text { anchors.baseline: parent.children[0].baseline; text: mw.unit; color: Theme.grey; font { family: Theme.dot; pixelSize: 20; weight: Font.Bold } }
        }
        Ring { anchors { right: parent.right; rightMargin: 18; top: parent.top; topMargin: 52 } width: 56; height: 56; dot: 5; f: mw.f; on: mw.tint; off: Theme.s3 }
        Column {
            anchors { left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 18; bottom: parent.bottom; bottomMargin: 20 }
            spacing: 6
            Row {
                spacing: 6
                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: mw.tint }
                Text { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 160); elide: Text.ElideRight; text: mw.sub; color: Theme.silver; font { family: Theme.ui; pixelSize: 12; weight: Font.Bold } }
            }
            Gauge { width: parent.width; height: 7; f: mw.f; color: mw.tint }
        }
    }
    component Meta: Row {
        property string icon
        property string text
        spacing: 8
        Icon { anchors.verticalCenter: parent.verticalCenter; text: parent.icon; font.pixelSize: 16; color: Theme.gold }
        Lb { anchors.verticalCenter: parent.verticalCenter; text: parent.text; px: 12; color: Theme.silver; style: Theme.light ? Text.Outline : Text.Normal; styleColor: Theme.fade(Theme.bg, 0.85) }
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
