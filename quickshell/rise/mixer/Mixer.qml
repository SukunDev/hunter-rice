import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components

// rise · sunbreak — Hunting Horn: the sound mixer (Ctrl+Alt+V), in place of pavucontrol. Built like Hunter Status: a wide
// plate with a title tab on its top edge, one card per section — "◆ Title" over a dashed rule, a kanji beside it:
//   output — Melody: the default speaker, its volume and live level, and the other outputs to switch to
//   input — Echo: the same for the microphone
//   apps — Encore: every app that is playing, each with its own volume
// Gauges take a click, a drag or the wheel; the diamond beside a device makes it the default. Esc or a click outside
// closes, ↑/↓ nudge the output volume, M mutes it
PanelWindow {
    id: root

    property bool shown: false
    property real t: shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    function open() { shown = true; }
    function close() { shown = false; }
    function toggle() { shown ? close() : open(); }

    // ---- the graph: hardware outputs and inputs, and the apps playing (properties only come once a node is tracked,
    // so sort by the flags every node has) ----
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio)
    readonly property var sinks: nodes.filter(n => n.isSink && !n.isStream)
    readonly property var sources: nodes.filter(n => !n.isSink && !n.isStream)
    // every stream is tracked so its properties arrive; only playback ones from other apps are shown (the shell's own
    // peak meters are capture streams)
    readonly property var allStreams: nodes.filter(n => n.isStream)
    readonly property var streams: allStreams.filter(n => n.properties?.["media.class"] === "Stream/Output/Audio"
                                                         && !/quickshell/i.test(n.properties?.["application.name"] ?? ""))
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: root.shown ? root.sinks.concat(root.sources, root.allStreams) : [] }

    function label(n) { return n ? (n.description || n.nickname || n.name) : ""; }
    function app(n) {
        const p = n?.properties ?? {};
        return p["application.name"] || p["application.process.binary"] || label(n);
    }
    function setVol(n, v) {
        if (!n?.audio) return;
        n.audio.muted = false;
        n.audio.volume = Math.max(0, Math.min(1, v));
    }
    function pct(n) { return Math.round((n?.audio?.volume ?? 0) * 100); }

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-mixer"

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        opacity: root.t
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) root.close();
            else if (e.key === Qt.Key_Up) root.setVol(root.sink, (root.sink?.audio?.volume ?? 0) + 0.05);
            else if (e.key === Qt.Key_Down) root.setVol(root.sink, (root.sink?.audio?.volume ?? 0) - 0.05);
            else if (e.key === Qt.Key_M && root.sink?.audio) root.sink.audio.muted = !root.sink.audio.muted;
            else return;
            e.accepted = true;
        }
    }

    readonly property int h: 300 // card height

    Stage {
        id: stage

        Item {
            id: plate
            x: (stage.width - width) / 2
            y: (stage.height - height) / 2 + 24 * (1 - root.t)
            width: cards.width + 48
            height: root.h + 56
            opacity: root.t

            Panel { anchors.fill: parent; padding: 0; tab: "Hunting Horn"; tabKanji: "狩猟笛" }
            MouseArea { anchors.fill: parent } // a click on the plate stays on it

            Row {
                id: cards
                x: 24
                y: 30
                spacing: 14

                // ---- Melody: the default output ----
                Card {
                    width: 330; height: root.h
                    title: "melody"; kanji: "旋律"
                    Device { width: parent.width; height: parent.height; node: root.sink; list: root.sinks; out: true }
                }
                // ---- Echo: the default input ----
                Card {
                    width: 330; height: root.h
                    title: "echo"; kanji: "木霊"
                    Device { width: parent.width; height: parent.height; node: root.source; list: root.sources; out: false }
                }
                // ---- Encore: what is playing ----
                Card {
                    width: 360; height: root.h
                    title: "encore"; kanji: "演奏"
                    Item {
                        width: parent.width; height: parent.height
                        Column {
                            visible: !root.streams.length
                            anchors.centerIn: parent
                            spacing: 8
                            Icon { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{F075B}"; font.pixelSize: 40; color: Theme.fade(Theme.silver, 0.5) }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Silence in the village"; color: Theme.fg; font { family: Theme.ui; pixelSize: 14; weight: Font.Bold } }
                            Lb { anchors.horizontalCenter: parent.horizontalCenter; text: "no app is playing"; px: 9 }
                        }
                        ListView {
                            anchors.fill: parent
                            clip: true
                            spacing: 12
                            boundsBehavior: Flickable.StopAtBounds
                            model: root.streams
                            delegate: Strip {
                                required property var modelData
                                width: ListView.view.width
                                node: modelData
                                name: root.app(modelData)
                                sub: modelData.properties?.["media.name"] ?? ""
                                icon: modelData.properties?.["application.icon-name"] ?? ""
                            }
                        }
                    }
                }
            }
        }
    }

    // a device card: name, the big percentage, the gauge with the live level, mute; below, every device to pick from
    component Device: Item {
        id: dev
        property var node
        property var list: []
        property bool out: true
        readonly property bool muted: node?.audio?.muted ?? true

        Column {
            id: head
            width: parent.width
            spacing: 8
            Lb { width: parent.width; elide: Text.ElideRight; text: root.label(dev.node) || "no device"; px: 9; color: Theme.hilite }
            Item {
                width: parent.width; height: 52
                Num { id: big; anchors.verticalCenter: parent.verticalCenter; text: dev.node ? root.pct(dev.node) : "--"; font.pixelSize: 48; color: dev.muted ? Theme.grey : Theme.fg }
                Lb { anchors { left: big.right; leftMargin: 6; bottom: big.bottom } text: dev.muted ? "% · muted" : "%"; px: 10; color: dev.muted ? Theme.glow : Theme.grey }
                Mute {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    node: dev.node
                    icon: dev.out ? (dev.muted ? "\u{F075F}" : "\u{F057E}") : (dev.muted ? "\u{F036D}" : "\u{F036C}")
                }
            }
            Knob { width: parent.width; node: dev.node; tint: dev.out ? Theme.teal : Theme.stamina }
        }
        Dash { id: rule; anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 14 } }
        ListView {
            anchors { left: parent.left; right: parent.right; top: rule.bottom; topMargin: 10; bottom: parent.bottom }
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: dev.list
            delegate: Item {
                id: row
                required property var modelData
                readonly property bool cur: modelData === dev.node
                width: ListView.view.width
                height: 30
                Rectangle {
                    anchors.fill: parent
                    radius: 4
                    color: row.cur ? Theme.fade(Theme.hilite, 0.1) : pick.containsMouse ? Qt.rgba(1, 1, 1, 0.04) : "transparent"
                    border { width: row.cur ? 1 : 0; color: Theme.fade(Theme.gold, 0.4) }
                }
                Diamond { id: gem; x: 10; anchors.verticalCenter: parent.verticalCenter; size: 8; color: row.cur ? Theme.hilite : "transparent"; border: Theme.fade(Theme.silver, row.cur ? 0 : 0.5) }
                Text {
                    anchors { left: gem.right; leftMargin: 10; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: root.label(row.modelData)
                    color: row.cur ? Theme.fg : Theme.silver
                    font { family: Theme.ui; pixelSize: 12; weight: row.cur ? Font.Bold : Font.Normal }
                }
                MouseArea {
                    id: pick
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (dev.out) Pipewire.preferredDefaultAudioSink = row.modelData; else Pipewire.preferredDefaultAudioSource = row.modelData
                }
            }
        }
    }

    // one app: icon, name, what it plays, its gauge and mute
    component Strip: Column {
        id: st
        property var node
        property string name
        property string sub
        property string icon
        spacing: 6
        Item {
            width: parent.width; height: 30
            Item {
                id: ico
                width: 26; height: 26
                anchors.verticalCenter: parent.verticalCenter
                IconImage { id: img; anchors.fill: parent; source: st.icon ? Quickshell.iconPath(st.icon, true) : ""; visible: status === Image.Ready }
                Icon { anchors.centerIn: parent; visible: !img.visible; text: "\u{F075A}"; font.pixelSize: 20; color: Theme.silver }
            }
            Column {
                anchors { left: ico.right; leftMargin: 10; right: m.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                Text { width: parent.width; elide: Text.ElideRight; text: st.name; color: Theme.fg; font { family: Theme.ui; pixelSize: 13; weight: Font.Bold; capitalization: Font.Capitalize } }
                Lb { width: parent.width; elide: Text.ElideRight; visible: !!st.sub && st.sub !== st.name; text: st.sub; px: 8 }
            }
            Mute {
                id: m
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                node: st.node
                small: true
                icon: st.node?.audio?.muted ? "\u{F075F}" : "\u{F057E}"
            }
        }
        Row {
            width: parent.width
            spacing: 10
            Knob { width: parent.width - pc.width - 10; node: st.node; tint: Theme.health; live: false; anchors.verticalCenter: parent.verticalCenter }
            Text { id: pc; width: 38; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: root.pct(st.node) + "%"; color: st.node?.audio?.muted ? Theme.grey : Theme.hilite; font { family: Theme.ui; pixelSize: 12; weight: Font.Bold } }
        }
    }

    // the HUD gauge, made a control: click or drag to set, wheel to nudge. A hairline below shows the live level
    component Knob: Item {
        id: kn
        property var node
        property color tint: Theme.teal
        property bool live: true // the level line; off for app streams (a mono one makes the peak monitor complain)
        implicitHeight: 18
        height: 18
        PwNodePeakMonitor { id: peak; node: kn.live ? kn.node : null; enabled: root.shown && kn.live && !!kn.node }
        Gauge {
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: 10
            f: kn.node?.audio?.volume ?? 0
            color: kn.node?.audio?.muted ? Theme.grey : kn.tint
        }
        Rectangle { // live level
            visible: kn.live
            y: 14; height: 2; radius: 1
            width: parent.width * Math.min(1, peak.peak)
            color: Theme.fade(kn.node?.audio?.muted ? Theme.grey : Theme.hilite, 0.7)
            Behavior on width { NumberAnimation { duration: 60 } }
        }
        MouseArea {
            anchors { fill: parent; margins: -4 }
            cursorShape: Qt.PointingHandCursor
            function at(x) { root.setVol(kn.node, (x - 4) / kn.width); }
            onPressed: e => at(e.x)
            onPositionChanged: e => { if (pressed) at(e.x); }
            onWheel: e => root.setVol(kn.node, (kn.node?.audio?.volume ?? 0) + (e.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }

    // a round brass-rimmed button that mutes a node; lit qurio pink while muted
    component Mute: Rectangle {
        id: mb
        property var node
        property string icon
        property bool small: false
        readonly property bool on: node?.audio?.muted ?? false
        width: small ? 30 : 40; height: width; radius: width / 2
        color: on ? Theme.fade(Theme.glow, 0.18) : ma.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
        border { width: 1; color: on ? Theme.fade(Theme.glow, 0.7) : Theme.fade(Theme.gold, 0.45) }
        Icon { anchors.centerIn: parent; text: mb.icon; font.pixelSize: mb.small ? 15 : 19; color: mb.on ? Theme.glow : Theme.silver }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (mb.node?.audio) mb.node.audio.muted = !mb.node.audio.muted
        }
    }
}
