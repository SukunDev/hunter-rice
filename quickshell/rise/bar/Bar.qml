import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components
import qs.services
import qs.settings

// rise · sunbreak — the bar is a kakejiku, a hanging scroll down the left edge: brass rods at top and bottom, a midnight
// body with a soft brass rim. Top to bottom: the crest (launcher; pulses while recording), workspaces in kanji numerals
// (the active one circled by a crimson ensō), the window title written sideways, the time in tategaki — 十六 時 四十七 分 —
// with the arabic time beneath and the weekday as a red seal (click: Hunt Calendar), the tray, the status parts in the
// order Prefs → BAR sets (click: Hunter's Kit), battery as an upright stamina gauge (hover: power card), power.
PanelWindow {
    id: root

    signal markClicked
    signal trayClicked
    signal powerClicked
    signal clockClicked

    readonly property int body: 62
    readonly property int margin: 10
    readonly property int rod: 10 // how far the rods stick out past the body
    anchors { left: true; top: true; bottom: true }
    implicitWidth: root.margin + root.body + root.rod + 4
    exclusiveZone: root.margin + root.body + 4
    color: "transparent"
    WlrLayershell.namespace: "rise-bar"
    mask: Region { item: scroll }

    readonly property int active: Hyprland.focusedWorkspace?.id ?? 0
    readonly property int count: Math.min(10, Math.max(5, active, ...Hyprland.workspaces.values.filter(w => w.id > 0 && w.toplevels.values.length).map(w => w.id)))
    readonly property var top: ToplevelManager.activeToplevel
    readonly property var bat: UPower.displayDevice
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool batLow: UPower.onBattery && bat.percentage < 0.15
    function go(ws) { Hyprland.dispatch(`hl.dsp.focus({ workspace = "${ws}" })`); }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Item {
        id: scroll
        x: root.margin - root.rod / 2
        y: root.margin
        width: root.body + root.rod
        height: parent.height - 2 * root.margin

        // ---- the scroll body ----
        Rectangle {
            id: paper
            x: root.rod / 2
            y: 8
            width: root.body
            height: parent.height - 16
            radius: 22
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.lighter(Theme.s1, Theme.light ? 1 : 1.22) }
                GradientStop { position: 0.5; color: Theme.s1 }
                GradientStop { position: 1; color: Qt.lighter(Theme.s1, Theme.light ? 1 : 1.12) } }
            border { width: 1; color: Theme.fade(Theme.gold, 0.42) }
            WheelHandler { onWheel: e => root.go(e.angleDelta.y > 0 ? "-1" : "+1") }
            Rectangle { // inner brass line
                anchors { fill: parent; margins: 4 }
                radius: 18
                color: "transparent"
                border { width: 1; color: Theme.fade(Theme.gold, 0.14) }
            }
        }
        // ---- the rods (jiku) ----
        Repeater {
            model: [0, 1]
            Item {
                required property int modelData
                width: scroll.width
                height: 16
                y: modelData ? scroll.height - height : 0
                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.lighter(Theme.gold, 1.25) }
                        GradientStop { position: 0.5; color: Theme.gold }
                        GradientStop { position: 1; color: Qt.darker(Theme.gold, 1.6) } }
                }
                Rectangle { anchors { left: parent.left; verticalCenter: parent.verticalCenter } width: 6; height: 20; radius: 3; color: Qt.darker(Theme.gold, 1.3) }
                Rectangle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 6; height: 20; radius: 3; color: Qt.darker(Theme.gold, 1.3) }
            }
        }

        // ---- top: crest + workspaces ----
        Column {
            id: head
            anchors { horizontalCenter: paper.horizontalCenter; top: paper.top; topMargin: 14 }
            spacing: 4

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 44; height: 44
                Rectangle { anchors.fill: parent; radius: 22; color: markHov.hovered ? Theme.s2 : "transparent"; Behavior on color { ColorAnimation { duration: 160 } } }
                Crest {
                    id: crest
                    anchors.centerIn: parent
                    size: 38
                    SequentialAnimation on scale {
                        running: Sys.live
                        loops: Animation.Infinite
                        onRunningChanged: if (!running) crest.scale = 1
                        NumberAnimation { to: 1.14; duration: 650; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 650; easing.type: Easing.InOutSine }
                    }
                }
                HoverHandler { id: markHov; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.markClicked() }
            }
            Diamond { anchors.horizontalCenter: parent.horizontalCenter; size: 6; color: Theme.goldDim }

            Repeater {
                model: root.count
                Item {
                    id: ws
                    required property int index
                    readonly property int n: index + 1
                    readonly property bool on: root.active === n
                    readonly property bool occ: (Hyprland.workspaces.values.find(w => w.id === n)?.toplevels.values.length ?? 0) > 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 44; height: root.count > 7 ? 29 : 35
                    Brush {
                        anchors.centerIn: parent
                        width: root.count > 7 ? 30 : 36; height: width
                        variant: 1
                        color: Theme.accent
                        rotation: ws.n * 41
                        opacity: ws.on ? 1 : 0
                        scale: ws.on ? 1 : 0.55
                        Behavior on opacity { NumberAnimation { duration: 220 } }
                        Behavior on scale { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: Theme.kn(ws.n)
                        color: ws.on ? Theme.fg : ws.occ ? Theme.silver : Theme.mute
                        font { family: Theme.brush; pixelSize: ws.on ? 20 : 18 }
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                    Rectangle { // a brass tick for occupied, inactive workspaces
                        visible: ws.occ && !ws.on
                        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                        width: 3; height: 3; radius: 1.5
                        color: Theme.gold
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: root.go(ws.n) }
                }
            }
        }

        // ---- middle: the window title, written sideways ----
        Item {
            id: title
            anchors { horizontalCenter: paper.horizontalCenter; top: head.bottom; topMargin: 10; bottom: clockCol.top; bottomMargin: 10 }
            width: 20
            clip: true
            visible: Theme.state.barTitle && height > 60 && (Hyprland.focusedWorkspace?.toplevels.values.length ?? 0) > 0
            Text {
                x: (parent.width - width) / 2
                y: (parent.height - height) / 2
                width: parent.height
                rotation: 90
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: root.top ? `${root.top.appId.split(".").pop()} · ${root.top.title}` : ""
                color: Theme.grey
                font { family: Theme.ui; pixelSize: 12; weight: Font.Medium }
            }
        }

        // ---- the time: full tategaki when there's room, a compact stack when it's tight, hidden when nothing fits
        // (many workspaces + a busy tray) — the calendar still opens from the hanko / the crest's neighbours ----
        Item {
            id: clockCol
            readonly property real room: foot.y - (head.y + head.height) - 16
            readonly property int level: room >= fullCol.implicitHeight ? 2 : room >= compactCol.implicitHeight ? 1 : 0
            anchors.horizontalCenter: paper.horizontalCenter
            width: 44
            height: level === 2 ? fullCol.implicitHeight : level === 1 ? compactCol.implicitHeight : 0
            visible: level > 0
            // centred in the room between the workspaces and the status column, never over either
            y: Math.max(head.y + head.height + 8, Math.min(foot.y - height - 8, (head.y + head.height + foot.y) / 2 - height / 2))

            Column {
                id: fullCol
                visible: clockCol.level === 2
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 0
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 26; height: 1; color: Theme.fade(Theme.gold, 0.4) }
                Item { width: 1; height: 8 }
                Repeater {
                    model: [...Theme.kn(clock.date.getHours())].map(c => [c, false]).concat([["時", true]], [...Theme.kn(clock.date.getMinutes())].map(c => [c, false]), [["分", true]])
                    Text {
                        required property var modelData
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData[0]
                        color: modelData[1] ? Theme.gold : Theme.fg
                        font { family: Theme.brush; pixelSize: modelData[1] ? 13 : 18 }
                    }
                }
                Item { width: 1; height: 6 }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: `${Theme.hh(clock.date)}:${Qt.formatTime(clock.date, "mm")}`
                    color: Theme.silver
                    font { family: Theme.dot; pixelSize: 12; weight: Font.Bold }
                }
                Item { width: 1; height: 8 }
                Hanko { anchors.horizontalCenter: parent.horizontalCenter; size: 26; glyph: Theme.kanjiDays[clock.date.getDay()] }
                Item { width: 1; height: 4 }
                Lb { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale("en_US").toString(clock.date, "d MMM"); px: 9; color: Theme.gold }
                Item { width: 1; height: 8 }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 26; height: 1; color: Theme.fade(Theme.gold, 0.4) }
            }
            Column {
                id: compactCol
                visible: clockCol.level === 1
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 0
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Theme.hh(clock.date); color: Theme.fg; font { family: Theme.dot; pixelSize: 18; weight: Font.Bold } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "mm"); color: Theme.fg; font { family: Theme.dot; pixelSize: 18; weight: Font.Bold } }
                Item { width: 1; height: 4 }
                Hanko { anchors.horizontalCenter: parent.horizontalCenter; size: 22; glyph: Theme.kanjiDays[clock.date.getDay()] }
            }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.clockClicked() }
        }

        // ---- bottom: tray, status, power ----
        Column {
            id: foot
            anchors { horizontalCenter: paper.horizontalCenter; bottom: paper.bottom; bottomMargin: 16 }
            spacing: 10

            Grid {
                anchors.horizontalCenter: parent.horizontalCenter
                columns: SystemTray.items.values.length > 3 ? 2 : 1
                spacing: 8
                Repeater {
                    model: SystemTray.items
                    Item {
                        id: ti
                        required property var modelData
                        width: 18; height: 18
                        IconImage { anchors.fill: parent; source: ti.modelData.icon; asynchronous: true }
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: e => {
                                const m = ti.modelData;
                                if (e.button === Qt.RightButton || (e.button === Qt.LeftButton && m.onlyMenu)) {
                                    if (m.hasMenu) { const p = ti.mapToItem(null, ti.width + 16, 0); m.display(root, p.x, p.y); }
                                } else if (e.button === Qt.MiddleButton) m.secondaryActivate();
                                else m.activate();
                            }
                        }
                    }
                }
            }
            Diamond { visible: SystemTray.items.values.length > 0; anchors.horizontalCenter: parent.horizontalCenter; size: 6; color: Theme.goldDim }

            Repeater {
                model: Theme.state.bar
                Loader {
                    id: part
                    required property string modelData
                    readonly property bool quick: modelData !== "mode" && modelData !== "power" && modelData !== "battery"
                    anchors.horizontalCenter: parent.horizontalCenter
                    sourceComponent: root.parts[modelData] ?? null
                    visible: !!sourceComponent && (modelData !== "battery" || root.bat.isLaptopBattery)
                    TapHandler { enabled: part.quick; onTapped: root.trayClicked() }
                    HoverHandler { enabled: part.quick; cursorShape: Qt.PointingHandCursor }
                }
            }
        }
    }

    // ---- status parts (stacked for the upright scroll) ----
    readonly property var parts: ({ layout: layoutC, wifi: wifiC, bluetooth: btC, sound: soundC, notes: notesC, battery: batC, mode: modeC, power: powerC, cat: catC })
    Component { id: layoutC; Lb { text: Sys.layout; px: 10; color: Theme.silver } }
    Component { id: catC; Bongo {} }
    Component {
        id: wifiC
        Icon {
            text: !Networking.wifiEnabled ? "\u{F092E}" : root.wifi?.connected ? "\u{F0928}" : "\u{F092F}"
            font.pixelSize: 18
            color: root.wifi?.connected ? Theme.fg : Theme.grey
        }
    }
    Component {
        id: btC
        Icon {
            text: Bluetooth.defaultAdapter?.enabled ? "\u{F00AF}" : "\u{F00B2}"
            font.pixelSize: 18
            color: Bluetooth.devices.values.some(d => d.connected) ? Theme.fg : Theme.grey
        }
    }
    Component {
        id: soundC
        Column {
            spacing: 3
            Icon { anchors.horizontalCenter: parent.horizontalCenter; text: Sys.muted ? "\u{F075F}" : "\u{F057E}"; font.pixelSize: 18 }
            Lb { anchors.horizontalCenter: parent.horizontalCenter; text: Sys.muted ? "–" : Math.round(Sys.vol * 100); px: 9; color: Theme.silver }
            WheelHandler { onWheel: e => Sys.setVol(Sys.vol + (e.angleDelta.y > 0 ? 0.05 : -0.05)) }
        }
    }
    Component {
        id: notesC
        Item {
            width: 20; height: 20
            Icon { anchors.centerIn: parent; text: Theme.state.dnd ? "\u{F009B}" : "\u{F009A}"; font.pixelSize: 18; color: Notes.list.length ? Theme.fg : Theme.grey }
            Rectangle { visible: Notes.list.length > 0; anchors { right: parent.right; top: parent.top; margins: -2 } width: 7; height: 7; radius: 3.5; color: Theme.glow }
        }
    }
    // battery: an upright stamina gauge — gold; crimson when low, ice while charging. Hover — the power card
    Component {
        id: batC
        Column {
            id: batc
            spacing: 5
            readonly property bool charging: root.bat.state === UPowerDeviceState.Charging
            HoverHandler { onHoveredChanged: { root.batHot = hovered; if (hovered) root.popAt = batc.mapToItem(null, 0, 0).y; } Component.onDestruction: root.batHot = false }
            Icon { anchors.horizontalCenter: parent.horizontalCenter; visible: !UPower.onBattery; text: "\u{F140B}"; font.pixelSize: 13; color: batc.charging ? Theme.teal : Theme.grey }
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 10; height: 34
                Gauge {
                    anchors.centerIn: parent
                    width: 34; height: 10
                    rotation: -90
                    f: root.bat.percentage
                    color: root.batLow ? Theme.accent : batc.charging ? Theme.teal : Theme.gold
                }
            }
            Lb { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(root.bat.percentage * 100); px: 10; color: Theme.fg }
        }
    }
    Component {
        id: modeC
        Item {
            width: 24; height: 20
            Row {
                anchors.centerIn: parent
                spacing: 2
                Repeater {
                    model: Rules.modeCount
                    Rectangle { required property int index; anchors.bottom: parent.bottom; width: 3; height: 5 + index * 3; radius: 1.5; color: index <= Rules.mode ? Theme.gold : Theme.s3 }
                }
            }
            HoverHandler { cursorShape: Qt.PointingHandCursor; onHoveredChanged: { root.tickHot = hovered; if (hovered) root.popAt = parent.mapToItem(null, 0, 0).y; } Component.onDestruction: root.tickHot = false }
            TapHandler { onTapped: Rules.setMode((Rules.mode + 1) % Rules.modeCount) }
        }
    }
    Component {
        id: powerC
        Item {
            width: 32; height: 32
            Rectangle { anchors.fill: parent; radius: 16; color: pwr.hovered ? Theme.accent : "transparent"; border { width: 1; color: Theme.fade(Theme.gold, 0.5) } Behavior on color { ColorAnimation { duration: 160 } } }
            Icon { anchors.centerIn: parent; text: "\u{F0425}"; font.pixelSize: 15; color: pwr.hovered ? Theme.on(Theme.accent) : Theme.gold }
            HoverHandler { id: pwr; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.powerClicked() }
        }
    }

    // ---- power card, opening to the right of the scroll ----
    property bool batHot: false
    property bool tickHot: false
    property real popAt: 0
    readonly property bool powHot: batHot || tickHot || popHov.hovered
    property bool powOpen: false
    property int powPeek: -1
    onPowHotChanged: powHot ? powOpenT.restart() : powCloseT.restart()
    Timer { id: powOpenT; interval: 180; onTriggered: if (root.powHot) root.powOpen = true }
    Timer { id: powCloseT; interval: 300; onTriggered: if (!root.powHot) root.powOpen = false }
    function hm(sec) { const m = Math.round(sec / 60); return m >= 60 ? `${Math.floor(m / 60)} h ${m % 60} m` : `${m} m`; }
    readonly property string batState: root.bat.state === UPowerDeviceState.Charging
        ? "charging" + (root.bat.timeToFull ? ` · full in ${hm(root.bat.timeToFull)}` : "")
        : !UPower.onBattery ? "on ac · full"
        : "on battery" + (root.bat.timeToEmpty ? ` · ${hm(root.bat.timeToEmpty)} left` : "")

    PopupWindow {
        id: pop
        property real t: root.powOpen ? 1 : 0
        Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        visible: t > 0
        anchor.window: root
        anchor.rect: Qt.rect(root.margin + root.body + 14, Math.max(14, Math.min(root.height - card.height - 34, root.popAt - card.height + 60)), 1, 1)
        anchor.edges: Edges.Top | Edges.Left
        anchor.gravity: Edges.Bottom | Edges.Right
        implicitWidth: 460
        implicitHeight: card.height + 20
        color: "transparent"

        Panel {
            id: card
            width: 440
            height: body.height + 2 * padding
            opacity: pop.t
            transform: Translate { x: -14 * (1 - pop.t) }
            HoverHandler { id: popHov }

            Column {
                id: body
                width: parent.width
                spacing: 16
                Row {
                    spacing: 14
                    Num { text: Math.round(root.bat.percentage * 100); font.pixelSize: 64 }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Lb { text: "% stamina"; color: Theme.gold }
                        Lb { text: root.batState }
                    }
                }
                Gauge { width: parent.width; height: 12; f: root.bat.percentage; color: root.batLow ? Theme.accent : Theme.gold }
                Title { width: parent.width; text: "power mode"; kanji: "力" }
                Row {
                    spacing: (body.width - Rules.modeCount * 80) / Math.max(1, Rules.modeCount - 1)
                    Repeater {
                        model: Rules.modeCount
                        Column {
                            id: mo
                            required property int index
                            readonly property bool on: Rules.mode === index
                            spacing: 10
                            Rectangle {
                                width: 80; height: 80; radius: 40
                                color: mo.on ? Theme.accent : moHov.hovered ? Theme.s3 : Theme.s2
                                border { width: 1; color: Theme.fade(Theme.gold, mo.on ? 0.8 : 0.25) }
                                Behavior on color { ColorAnimation { duration: Theme.t } }
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 4
                                    Repeater {
                                        model: 4
                                        Rectangle { required property int index; anchors.bottom: parent.bottom; width: 5; height: 8 + index * 6; radius: 2.5; color: index <= mo.index ? (mo.on ? Theme.on(Theme.accent) : Theme.fg) : Theme.fade(Theme.fg, 0.2) }
                                    }
                                }
                                HoverHandler { id: moHov; cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered) root.powPeek = mo.index; else if (root.powPeek === mo.index) root.powPeek = -1 }
                                TapHandler { onTapped: Rules.setMode(mo.index) }
                            }
                            Lb { anchors.horizontalCenter: parent.horizontalCenter; text: mo.index === 3 ? "max" : Rules.modes[mo.index].name; color: mo.on ? Theme.fg : Theme.grey }
                        }
                    }
                }
                Lb {
                    readonly property int i: root.powPeek >= 0 ? root.powPeek : Rules.mode
                    width: parent.width
                    elide: Text.ElideRight
                    text: `${Rules.modes[i].what} · ${i === 0 ? Rules.rates[0] : Rules.refreshHz} hz`
                }
            }
        }
    }
}
