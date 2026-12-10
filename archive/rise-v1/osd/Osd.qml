import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// volume / brightness as a wirebug gauge: a row of teal segments in a small gold frame at the bottom centre.
// Appears on change, fades after a moment.
PanelWindow {
    id: root

    property string kind: "volume"
    readonly property real value: kind === "volume" ? (Audio.muted ? 0 : Audio.volume) : Backlight.value
    readonly property int segs: 20

    function show(k) { kind = k; shown = true; hide.restart(); }
    property bool shown: false
    Timer { id: hide; interval: 1400; onTriggered: root.shown = false }

    Connections { target: Audio; function onMoved() { root.show("volume"); } }
    Connections { target: Backlight; function onMoved() { root.show("bright"); } }

    visible: shown || frame.opacity > 0
    anchors { bottom: true }
    margins { bottom: 70 }
    implicitWidth: 420
    implicitHeight: 74
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rise-osd"
    mask: Region {} // never takes clicks

    Frame {
        id: frame
        anchors.fill: parent
        anchors.topMargin: root.shown ? 0 : 16
        opacity: root.shown ? 1 : 0
        padding: 18
        cut: 12
        crest: false
        Behavior on opacity { NumberAnimation { duration: 220 } }
        Behavior on anchors.topMargin { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.slash } }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: 22
                text: root.kind === "volume" ? (Audio.muted ? "󰝟" : "󰕾") : "󰃠"
                color: Theme.teal
                font { family: Theme.nf; pixelSize: 20 }
            }
            // segmented gauge, slanted like the wirebug charges
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Repeater {
                    model: root.segs
                    Rectangle {
                        required property int index
                        readonly property bool lit: index < Math.round(root.value * root.segs)
                        width: 11
                        height: 16
                        antialiasing: true
                        transform: Shear { xFactor: -0.35 }
                        color: lit ? Theme.teal : Theme.s3
                        opacity: lit ? 0.55 + 0.45 * (index / root.segs) : 1
                        Behavior on color { ColorAnimation { duration: 90 } }
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                horizontalAlignment: Text.AlignRight
                text: Math.round(root.value * 100)
                color: Theme.fg
                font { family: Theme.title; pixelSize: 18 }
            }
        }
    }
}
