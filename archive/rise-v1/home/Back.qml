import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components

// the desktop: the sumi-e wallpaper on the background layer, a soft ink vignette, and in the corner a brush clock with
// a hunter's greeting for the hour. Windows cover it; it shows on an empty workspace.
PanelWindow {
    id: root

    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.bg
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "rise-back"

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var greeting: Theme.greet(clock.date)

    Image {
        anchors.fill: parent
        source: Theme.url(Theme.wall)
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.width, root.height)
        asynchronous: true
        smooth: true
    }

    // ink vignette: darker edges, heavier at the bottom-left where the clock sits
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.fade(Theme.bg, 0.55) }
            GradientStop { position: 0.35; color: Theme.fade(Theme.bg, 0.0) }
            GradientStop { position: 0.8; color: Theme.fade(Theme.bg, 0.0) }
            GradientStop { position: 1; color: Theme.fade(Theme.bg, 0.35) }
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.fade(Theme.bg, 0.35) }
            GradientStop { position: 0.2; color: Theme.fade(Theme.bg, 0.0) }
            GradientStop { position: 0.7; color: Theme.fade(Theme.bg, 0.0) }
            GradientStop { position: 1; color: Theme.fade(Theme.bg, 0.6) }
        }
    }

    // ---- the brush clock ----
    Item {
        id: dial
        x: 70
        anchors { bottom: parent.bottom; bottomMargin: 70 }
        width: 560
        height: col.implicitHeight

        Column {
            id: col
            spacing: 4

            Row {
                spacing: 18
                Hanko { anchors.verticalCenter: parent.verticalCenter; size: 54; glyph: root.greeting[0].slice(0, 1) }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Theme.jpDate(clock.date)
                    color: Theme.fg
                    font { family: Theme.serif; pixelSize: 22; weight: Font.Bold; letterSpacing: 2 }
                }
            }

            Text {
                text: Theme.hhmm(clock.date)
                color: Theme.fg
                font { family: Theme.brush; pixelSize: 150 }
                style: Text.Raised
                styleColor: Theme.fade(Theme.bg, 0.6)
            }

            // a red brush swipe under the greeting
            Item {
                width: greet.implicitWidth + 60
                height: 40
                Brush { anchors.fill: parent; color: Theme.red; opacity: 0.9; seed: 3 }
                Text {
                    id: greet
                    anchors { left: parent.left; leftMargin: 24; verticalCenter: parent.verticalCenter; verticalCenterOffset: 1 }
                    text: root.greeting[1]
                    color: Theme.fg
                    font { family: Theme.serif; pixelSize: 16; weight: Font.Bold; letterSpacing: 0.5 }
                }
            }
        }
    }

    // ---- a vertical inscription down the right edge, as on a hanging scroll ----
    Column {
        anchors { right: parent.right; rightMargin: 44; verticalCenter: parent.verticalCenter }
        spacing: 2
        Repeater {
            model: "百竜夜行".split("")
            Text { required property string modelData; text: modelData; color: Theme.fade(Theme.fg, 0.55); font { family: Theme.brush; pixelSize: 34 } }
        }
        Item { width: 1; height: 10 }
        Hanko { anchors.horizontalCenter: parent.horizontalCenter; size: 30; glyph: "里"; opacity: 0.85 }
    }
}
