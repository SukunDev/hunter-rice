import QtQuick
import Quickshell.Services.Pipewire
import qs
import qs.components

// rise · sunbreak — the speakers to play through, under the volume slider (right-click it). The same sunken tray as the
// Wi-Fi / Bluetooth list (Picker): rows are capsules, the current output crimson; a click makes it the default
Rectangle {
    id: root
    property bool shown: false
    signal touched // any click inside: the panel stays pinned

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    PwObjectTracker { objects: root.shown ? root.sinks : [] }

    function icon(n) {
        const d = (n.description || n.name || "").toLowerCase();
        return /hdmi|displayport|\bdp\b/.test(d) ? "\u{F0379}" : /usb|head|bluez|bluetooth/.test(n.name + d) ? "\u{F02CB}" : "\u{F04C3}";
    }

    visible: shown
    height: list.height + 32
    radius: Theme.corner(30)
    color: Theme.fade(Theme.bg, 0.45)
    border { width: 1; color: Theme.fade(Theme.gold, 0.18) }

    Column {
        id: list
        x: 16
        y: 16
        width: parent.width - 32
        spacing: 6

        Item {
            width: parent.width
            height: 24
            Row {
                x: 4
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: Theme.gold }
                Lb { anchors.verticalCenter: parent.verticalCenter; px: 11; color: Theme.gold; text: `outputs · ${root.sinks.length}` }
            }
        }

        Repeater {
            model: root.sinks
            Rectangle {
                id: row
                required property var modelData
                readonly property bool on: modelData === Pipewire.defaultAudioSink
                width: list.width
                height: 56
                radius: Theme.corner(28)
                color: hov.hovered ? Theme.s3 : Theme.s2
                border { width: 1; color: Theme.fade(Theme.gold, row.on ? 0.75 : 0.18) }
                Rectangle { // current: a crimson capsule
                    anchors { fill: parent; margins: 1 }
                    radius: parent.radius
                    opacity: row.on ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.t } }
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Qt.darker(Theme.accent, 1.3) }
                        GradientStop { position: 1; color: Theme.accent } }
                }
                Rectangle {
                    id: ic
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44; height: 44; radius: 22
                    color: row.on ? Theme.fade(Theme.bg, 0.35) : Theme.s3
                    Icon { anchors.centerIn: parent; text: root.icon(row.modelData); font.pixelSize: 19; color: row.on ? Theme.fg : Theme.silver }
                }
                Column {
                    anchors { left: ic.right; leftMargin: 14; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    Text { width: parent.width; elide: Text.ElideRight; text: row.modelData.description || row.modelData.nickname || row.modelData.name; font { family: Theme.ui; pixelSize: 15; weight: Font.DemiBold } color: Theme.fg }
                    Lb {
                        px: 10
                        color: row.on ? Theme.fade(Theme.fg, 0.8) : Theme.grey
                        text: (row.on ? "playing here" : "switch") + ` · ${row.modelData.audio?.muted ? "muted" : Math.round((row.modelData.audio?.volume ?? 0) * 100) + "%"}`
                    }
                }
                HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: { root.touched(); Pipewire.preferredDefaultAudioSink = row.modelData; } }
            }
        }
    }
}
