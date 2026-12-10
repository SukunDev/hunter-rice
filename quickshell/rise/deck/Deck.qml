import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// rise · sunbreak — Hunter Status: the drawer that rises from the bottom edge (hover it, or Super+Space). A wide MH plate
// with a title tab on its top edge; each section is its own card — "◆ Title" over a dashed rule, a kanji beside it
// (decoration). Sections and their order come from Options → DECK (Theme.state.deck):
//   clock — Time of Day: the time, the date, the sun's arc from rise to set
//   weather — Expedition: now and the days ahead
//   perf — Vitals: health (cpu), stamina (memory), forge (gpu), heat (cpu temperature), the busiest process
//   net — Courier: down / up speeds over a flowing wave
//   media — Song: cover, title, the line being sung, progress, controls
//   quests — Quests: Hunter Rank and the first active quests
Scope {
    id: root

    property var on: null // the screen it's open on
    function toggle() { on = on ? null : Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]; }

    // the song card only while something is actually on — an idle browser tab doesn't count
    readonly property bool songOn: !!(Media.player?.trackTitle)
    readonly property var ids: Theme.state.deck.filter(id => Theme.decks.includes(id) && (id !== "media" || songOn))
    readonly property int h: 214 // card height

    Binding { target: Sys; property: "deckOpen"; value: root.on !== null }
    Binding { target: SysStats; property: "perf"; value: root.on !== null }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var en: Qt.locale("en_US")
    function hm(d) { return Qt.formatTime(d, Theme.state.clock24 ? "hh:mm" : "h:mm ap"); }
    function week(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
        return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7);
    }
    readonly property real sunF: Weather.sun ? Math.max(0, Math.min(1, (clock.date - Weather.sun.rise) / (Weather.sun.set - Weather.sun.rise))) : 0
    readonly property bool daylight: Weather.sun ? clock.date >= Weather.sun.rise && clock.date <= Weather.sun.set : true

    property var net: []
    Timer { running: root.on !== null; interval: 2000; repeat: true; onTriggered: root.net = root.net.concat([[SysStats.rx, SysStats.tx]]).slice(-24) }

    // width and look of each section
    readonly property var widths: ({ clock: 240, weather: 250, perf: 290, net: 220, media: 320, quests: 270 })
    readonly property var titles: ({ clock: ["time of day", "刻"], weather: ["expedition", "天候"], perf: ["vitals", "体力"], net: ["courier", "伝書"], media: ["song", "音"], quests: ["quests", "依頼"] })

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData
            readonly property bool open: root.on === modelData
            property real t: open ? 1 : 0
            Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

            screen: modelData
            visible: Theme.state.deckHover && root.ids.length > 0 || t > 0
            anchors.bottom: true
            implicitWidth: Math.ceil((plate.width + 40) * Theme.s)
            implicitHeight: Math.ceil((plate.height + 40) * Theme.s)
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "rise-deck"
            mask: Region { y: win.open ? 0 : win.height - 2; width: win.width; height: win.open ? win.height : 2 }

            Timer { id: dwell; interval: 150; onTriggered: root.on = win.modelData }
            Timer { id: leave; interval: 300; onTriggered: if (win.open) root.on = null }

            Stage {
                HoverHandler {
                    onHoveredChanged: {
                        if (hovered) {
                            leave.stop();
                            if (!win.open && Theme.state.deckHover) dwell.restart();
                        } else {
                            dwell.stop();
                            if (win.open) leave.restart();
                        }
                    }
                }

                Item {
                    id: plate
                    anchors.horizontalCenter: parent.horizontalCenter
                    // rises from under the edge; leaves room above for the title tab
                    y: 22 + (1 - win.t) * (height + 14)
                    width: cards.width + 48
                    height: root.h + 56
                    opacity: win.t // not visible: a hidden Row has width 0, and the window is sized by it

                    Panel { anchors.fill: parent; padding: 0 }

                    // the title tab, set into the top edge like a menu tab in the game
                    Item {
                        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.top }
                        width: tab.implicitWidth + 64
                        height: 36
                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            gradient: Gradient {
                                GradientStop { position: 0; color: Qt.lighter(Theme.s1, Theme.light ? 1 : 1.35) }
                                GradientStop { position: 1; color: Theme.s1 }
                            }
                            border { width: 1; color: Theme.fade(Theme.gold, 0.6) }
                        }
                        Row {
                            id: tab
                            anchors.centerIn: parent
                            spacing: 10
                            Diamond { anchors.verticalCenter: parent.verticalCenter; size: 8; color: Theme.hilite }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "HUNTER STATUS"; color: Theme.fg; font { family: Theme.dot; pixelSize: 15; weight: Font.Bold; letterSpacing: 3 } }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "狩人の状態"; color: Theme.fade(Theme.hilite, 0.75); font { family: Theme.brush; pixelSize: 16 } }
                            Diamond { anchors.verticalCenter: parent.verticalCenter; size: 8; color: Theme.hilite }
                        }
                    }

                    Row {
                        id: cards
                        x: 24
                        y: 30
                        spacing: 14
                        Repeater {
                            model: root.ids
                            Item {
                                id: card
                                required property string modelData
                                width: root.widths[modelData] ?? 240
                                height: root.h
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 6
                                    color: Theme.light ? Theme.fade(Theme.s2, 0.7) : Qt.rgba(1, 1, 1, 0.025)
                                    border { width: 1; color: Theme.fade(Theme.silver, 0.14) }
                                }
                                Title {
                                    x: 16; y: 14
                                    width: parent.width - 32
                                    text: root.titles[card.modelData]?.[0] ?? card.modelData
                                    kanji: root.titles[card.modelData]?.[1] ?? ""
                                    px: 11
                                }
                                Loader {
                                    x: 16; y: 44
                                    width: parent.width - 32
                                    height: parent.height - 58
                                    sourceComponent: ({ clock: clockC, weather: weatherC, perf: perfC, net: netC, media: mediaC, quests: questsC })[card.modelData] ?? null
                                }
                            }
                        }
                    }
                }
            }

            // ---- Time of Day: the time, the date, and the sun's arc from rise to set ----
            Component {
                id: clockC
                Item {
                    Column {
                        spacing: 2
                        Row {
                            spacing: 8
                            Num { text: Theme.state.clock24 ? Qt.formatTime(clock.date, "hh") : String(clock.date.getHours() % 12 || 12); font.pixelSize: 56 }
                            Num { text: ":"; font.pixelSize: 56; color: Theme.accent }
                            Num { text: Qt.formatTime(clock.date, "mm"); font.pixelSize: 56 }
                        }
                        Text { text: root.en.toString(clock.date, "dddd, d MMMM"); color: Theme.fg; font { family: Theme.ui; pixelSize: 14; weight: Font.Bold } }
                        Lb { text: `week ${root.week(clock.date)}` + (Theme.state.clock24 ? "" : clock.date.getHours() < 12 ? " · am" : " · pm"); px: 10; color: Theme.hilite }
                    }
                    // the sun's arc
                    Item {
                        id: arc
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 46
                        readonly property real r: Math.min(width / 2 - 8, height - 6)
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                fillColor: "transparent"; strokeColor: Theme.fade(Theme.silver, 0.25); strokeWidth: 1.5
                                strokeStyle: ShapePath.DashLine; dashPattern: [3, 3]
                                PathAngleArc { centerX: arc.width / 2; centerY: arc.height; radiusX: arc.r; radiusY: arc.r; startAngle: 180; sweepAngle: 180 }
                            }
                            ShapePath {
                                fillColor: "transparent"; strokeColor: Theme.gold; strokeWidth: 2; capStyle: ShapePath.RoundCap
                                PathAngleArc { centerX: arc.width / 2; centerY: arc.height; radiusX: arc.r; radiusY: arc.r; startAngle: 180; sweepAngle: 180 * root.sunF }
                            }
                        }
                        Rectangle { // the sun — or, at night, a pale moon at the horizon
                            readonly property real a: Math.PI * (1 + root.sunF)
                            width: 12; height: 12; radius: 6
                            color: root.daylight ? Theme.hilite : Theme.silver
                            x: arc.width / 2 + arc.r * Math.cos(a) - 6
                            y: arc.height + arc.r * Math.sin(a) - 6
                            Rectangle { anchors { fill: parent; margins: -4 } radius: 10; color: "transparent"; border { width: 3; color: Theme.fade(root.daylight ? Theme.hilite : Theme.silver, 0.25) } }
                        }
                        Lb { anchors { left: parent.left; bottom: parent.bottom } text: Weather.sun ? root.hm(Weather.sun.rise) : "--:--"; px: 9 }
                        Lb { anchors { right: parent.right; bottom: parent.bottom } text: Weather.sun ? root.hm(Weather.sun.set) : "--:--"; px: 9 }
                    }
                }
            }

            // ---- Expedition: weather now and the days ahead ----
            Component {
                id: weatherC
                Item {
                    Row {
                        spacing: 12
                        Icon { anchors.verticalCenter: parent.verticalCenter; text: Weather.glyph(Weather.now?.code ?? 3, Weather.now?.day); font.pixelSize: 40; color: Theme.silver }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            Num { text: Weather.ok ? Math.round(Weather.now.temp) + "°" : "--"; font.pixelSize: 40 }
                            Text { text: Weather.ok ? Weather.name(Weather.now.code) : "no sky"; color: Theme.fg; font { family: Theme.ui; pixelSize: 13; weight: Font.Bold; capitalization: Font.Capitalize } }
                            Lb { visible: Weather.ok; text: `feels ${Math.round(Weather.now?.feels ?? 0)}° · ${Math.round(Weather.now?.wind ?? 0)} m/s`; px: 9 }
                        }
                    }
                    Dash { anchors { left: parent.left; right: parent.right; bottom: forecast.top; bottomMargin: 8 } }
                    Row {
                        id: forecast
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        Repeater {
                            model: Weather.days.slice(1, 5)
                            Column {
                                required property var modelData
                                required property int index
                                width: parent.width / 4
                                spacing: 2
                                Lb { anchors.horizontalCenter: parent.horizontalCenter; text: root.en.dayName((clock.date.getDay() + index + 1) % 7, Locale.ShortFormat); px: 9 }
                                Icon { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.glyph(modelData.code, true); font.pixelSize: 18; color: Theme.silver }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    textFormat: Text.StyledText
                                    text: `<b><font color="${Theme.hilite}">${Math.round(modelData.max)}°</font></b> <font color="${Theme.grey}">${Math.round(modelData.min)}°</font>`
                                    font { family: Theme.ui; pixelSize: 11 }
                                }
                            }
                        }
                    }
                }
            }

            // ---- Vitals: Anomaly-Research rows ----
            Component {
                id: perfC
                Column {
                    spacing: 6
                    Stat { width: parent.width; name: "health"; sub: "cpu"; f: SysStats.cpu; value: Math.round(SysStats.cpu * 100) + "%"; tint: Theme.health }
                    Stat { width: parent.width; name: "stamina"; sub: "memory"; f: SysStats.mem; value: SysStats.memUsed.toFixed(1) + " G"; tint: Theme.stamina }
                    Stat { width: parent.width; name: "forge"; sub: "gpu"; f: SysStats.gpu; value: Math.round(SysStats.gpu * 100) + "%"; tint: Theme.teal }
                    Stat { width: parent.width; name: "heat"; sub: "cpu temp"; f: Math.min(1, SysStats.cpuTemp / 100); value: Math.round(SysStats.cpuTemp) + "°"; tint: SysStats.cpuTemp >= 85 ? Theme.glow : Theme.accent }
                    Row {
                        spacing: 6
                        Lb { anchors.verticalCenter: parent.verticalCenter; text: "busiest"; px: 9 }
                        Text { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 200); elide: Text.ElideRight; text: SysStats.procs[0] ? `${SysStats.procs[0][0]} · ${Math.round(SysStats.procs[0][1])}%` : "—"; color: Theme.silver; font { family: Theme.ui; pixelSize: 11; weight: Font.Bold } }
                    }
                }
            }

            // ---- Courier: network down / up ----
            Component {
                id: netC
                Item {
                    Column {
                        spacing: 2
                        Lb { width: 190; elide: Text.ElideRight; text: SysStats.iface || "offline"; px: 9; color: Theme.hilite }
                        Speed { icon: "\u{F0045}"; b: SysStats.rx; tint: Theme.teal }
                        Speed { icon: "\u{F005D}"; b: SysStats.tx; tint: Theme.silver }
                    }
                    Item {
                        id: hist
                        readonly property real peak: Math.max(10240, ...root.net.map(p => Math.max(p[0], p[1])))
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 64
                        Wave { width: parent.width; height: parent.height / 2; values: root.net.map(p => p[0] / hist.peak); count: 24; line: Theme.teal; wash: Theme.teal }
                        Wave { y: parent.height / 2; width: parent.width; height: parent.height / 2; values: root.net.map(p => p[1] / hist.peak); count: 24; down: true; line: Theme.silver; wash: Theme.silver; lineWidth: 1.5 }
                    }
                }
            }

            // ---- Song: now playing, with the line being sung ----
            Component {
                id: mediaC
                Item {
                    Item {
                        id: art
                        width: 92; height: 92
                        property real turn: 0
                        Timer { running: root.on !== null && Media.playing; interval: 33; repeat: true; onTriggered: art.turn = (art.turn + 360 / 14 / 30) % 360 }
                        Rectangle { anchors { fill: parent; margins: -4 } radius: width / 2; color: "transparent"; border { width: 1; color: Theme.fade(Theme.gold, 0.5) } }
                        Art { anchors.fill: parent; rotation: art.turn; url: Media.player?.trackArtUrl ?? ""; step: 4 }
                    }
                    Column {
                        anchors { left: art.right; leftMargin: 14; right: parent.right; top: parent.top }
                        spacing: 3
                        Lb { width: parent.width; elide: Text.ElideRight; text: Media.player?.identity ?? "silence"; px: 9; color: Theme.hilite }
                        Text { width: parent.width; elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.Wrap; text: Media.player?.trackTitle || "Silence in the village"; color: Theme.fg; font { family: Theme.ui; pixelSize: 15; weight: Font.Bold } }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            readonly property bool sung: Media.lyrics.length > 0 && Media.line >= 0
                            text: sung ? "♪ " + Media.lyrics[Media.line][1] : Media.player?.trackArtist ?? ""
                            color: sung ? Theme.hilite : Theme.grey
                            font { family: Theme.ui; pixelSize: 12; weight: sung ? Font.Bold : Font.Normal }
                        }
                    }
                    Column {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        spacing: 6
                        Item {
                            width: parent.width; height: 12
                            Gauge { anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter } height: 7; f: Media.player?.lengthSupported && Media.player.length > 0 ? Media.position / Media.player.length : 0; color: Theme.silver }
                        }
                        Item {
                            width: parent.width; height: 36
                            Lb { anchors.verticalCenter: parent.verticalCenter; text: Media.time(Media.position); px: 9 }
                            Controls { anchors.centerIn: parent; size: 18; play: 36 }
                            Lb { anchors { right: parent.right; verticalCenter: parent.verticalCenter } visible: !!Media.player?.lengthSupported; text: Media.time(Media.player?.length); px: 9 }
                        }
                    }
                }
            }

            // ---- Quests: Hunter Rank and the first active quests ----
            Component {
                id: questsC
                Item {
                    Row {
                        id: rank
                        spacing: 6
                        Text { anchors.baseline: hrn.baseline; text: "HR"; color: Theme.gold; font { family: Theme.dot; pixelSize: 16; weight: Font.Bold } }
                        Text { id: hrn; text: Quests.rank; color: Theme.fg; font { family: Theme.dot; pixelSize: 34; weight: Font.Bold } }
                    }
                    Column {
                        anchors { left: rank.right; leftMargin: 16; right: parent.right; verticalCenter: rank.verticalCenter }
                        spacing: 5
                        Lb { anchors.right: parent.right; text: `${Quests.points - Quests.floor} / ${Quests.ceil - Quests.floor} hrp`; px: 9; color: Theme.hilite }
                        Gauge { width: parent.width; height: 8; f: Quests.progress; color: Theme.accent }
                    }
                    Column {
                        anchors { left: parent.left; right: parent.right; top: rank.bottom; topMargin: 10 }
                        spacing: 4
                        Text { visible: !Quests.active.length; text: "No quests posted · Super+J"; color: Theme.mute; font { family: Theme.ui; pixelSize: 12 } }
                        Repeater {
                            model: Quests.active.slice(0, 3)
                            Item {
                                required property var modelData
                                width: parent.width; height: 26
                                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 7; color: Theme.hilite }
                                Text { anchors { left: parent.left; leftMargin: 16; right: parent.right; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: parent.modelData.text; color: Theme.fg; font { family: Theme.ui; pixelSize: 13; weight: Font.Bold } }
                                Dash { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
                            }
                        }
                        Lb { visible: Quests.active.length > 3; text: `+${Quests.active.length - 3} more in the quest log`; px: 9 }
                    }
                }
            }
        }
    }

    component Speed: Row {
        id: sp
        property string icon
        property real b
        property color tint: Theme.fg
        readonly property var v: SysStats.rate(b).split(" ")
        spacing: 8
        Icon { anchors.verticalCenter: parent.verticalCenter; text: sp.icon; font.pixelSize: 16; color: sp.tint }
        Num { anchors.verticalCenter: parent.verticalCenter; text: sp.v[0]; font.pixelSize: 32 }
        Lb { anchors.verticalCenter: parent.verticalCenter; text: sp.v[1]; px: 10 }
    }
    // an Anomaly-Research row: "◆ Health · cpu ........ 12%", a slim gauge beneath
    component Stat: Column {
        property string name
        property string sub
        property real f
        property string value
        property color tint
        spacing: 3
        Item {
            width: parent.width
            height: 16
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: Theme.fg }
                Text { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.parent.name; color: Theme.fg; font { family: Theme.ui; pixelSize: 13; weight: Font.Bold; capitalization: Font.Capitalize } }
                Lb { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.parent.sub; px: 8 }
            }
            Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: parent.parent.value; color: Theme.hilite; font { family: Theme.ui; pixelSize: 13; weight: Font.Bold } }
        }
        Gauge { x: 12; width: parent.width - 12; height: 6; f: parent.f; color: parent.tint }
    }
}
