import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components
import qs.services

// the bar: a dark lacquer strip across the top with a double gold rule beneath, and a plate hanging from its centre
// holding the clock — like a shop sign in Kamura. Left: the hunter's seal (launcher), workspaces in kanji numerals
// (active one circled in a red ensō), the focused window. Right: tray, network, volume, battery as a stamina bar, power.
PanelWindow {
    id: root

    signal sealClicked()
    signal powerClicked()

    readonly property int strip: 42
    readonly property int hang: 16 // how far the clock plate drops below the strip
    anchors { top: true; left: true; right: true }
    implicitHeight: strip + hang
    exclusiveZone: strip
    color: "transparent"
    WlrLayershell.namespace: "rise-bar"
    mask: Region { item: stripBg; Region { item: plate } }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property int active: Hyprland.focusedWorkspace?.id ?? 1
    readonly property int count: Math.min(10, Math.max(5, active, ...Hyprland.workspaces.values.filter(w => w.id > 0 && w.toplevels.values.length).map(w => w.id)))
    readonly property var top: ToplevelManager.activeToplevel
    readonly property var bat: UPower.displayDevice

    // ---- the strip ----
    Rectangle {
        id: stripBg
        width: parent.width
        height: root.strip
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.fade(Theme.bg, 0.96) }
            GradientStop { position: 1; color: Theme.fade(Theme.s1, 0.92) }
        }
        // double rule
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.gold; opacity: 0.85 }
        Rectangle { anchors { bottom: parent.bottom; bottomMargin: 3 } width: parent.width; height: 1; color: Theme.goldDim; opacity: 0.6 }
    }

    // ---- left: seal, workspaces, title ----
    Row {
        anchors { left: parent.left; leftMargin: 14; verticalCenter: stripBg.verticalCenter; verticalCenterOffset: -1 }
        spacing: 14

        Hanko {
            anchors.verticalCenter: parent.verticalCenter
            size: 28
            glyph: "狩"
            pressed: sealMouse.pressed
            MouseArea { id: sealMouse; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.sealClicked() }
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater {
                model: root.count
                Item {
                    id: ws
                    required property int index
                    readonly property int n: index + 1
                    readonly property bool on: root.active === n
                    readonly property bool occ: (Hyprland.workspaces.values.find(w => w.id === n)?.toplevels.values.length ?? 0) > 0
                    width: 30
                    height: 30
                    Brush {
                        anchors.centerIn: parent
                        width: 30; height: 30
                        variant: 1
                        color: Theme.red
                        opacity: ws.on ? 1 : 0
                        scale: ws.on ? 1 : 0.6
                        rotation: ws.n * 37
                        Behavior on opacity { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.slash } }
                        Behavior on scale { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.expressive } }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: Theme.kn(ws.n)
                        color: ws.on ? Theme.fg : ws.occ ? Theme.grey : Theme.mute
                        font { family: Theme.serif; pixelSize: 15; weight: ws.on || ws.occ ? Font.Bold : Font.Normal }
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                    // a gold tick under occupied, inactive workspaces
                    Rectangle {
                        visible: ws.occ && !ws.on
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                        width: 8; height: 1.5; color: Theme.goldDim
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = "${ws.n}" })`)
                    }
                }
            }
        }

        Diamond { anchors.verticalCenter: parent.verticalCenter; size: 7; color: Theme.goldDim; visible: !!root.top }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width / 2 - 360)
            elide: Text.ElideRight
            text: root.top?.title ?? ""
            color: Theme.grey
            font { family: Theme.serif; pixelSize: 13; weight: Font.Medium }
        }
    }

    // ---- centre: the hanging clock plate ----
    Item {
        id: plate
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0
        width: 236
        height: root.strip + root.hang - 2

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            // a banner: straight top flush with the screen edge, chamfered bottom corners, a notch in the middle
            ShapePath {
                fillColor: Theme.s1
                strokeColor: Theme.gold
                strokeWidth: 1.2
                joinStyle: ShapePath.MiterJoin
                PathPolyline {
                    readonly property real w: plate.width
                    readonly property real h: plate.height
                    path: [Qt.point(0, 0), Qt.point(0, h - 14), Qt.point(14, h), Qt.point(w / 2 - 10, h), Qt.point(w / 2, h - 6),
                           Qt.point(w / 2 + 10, h), Qt.point(w - 14, h), Qt.point(w, h - 14), Qt.point(w, 0)]
                }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: Theme.goldDim
                strokeWidth: 1
                PathPolyline {
                    readonly property real w: plate.width - 10
                    readonly property real h: plate.height - 5
                    path: [Qt.point(5, 0), Qt.point(5, h - 11), Qt.point(16, h), Qt.point(w - 6, h), Qt.point(w + 5, h - 11), Qt.point(w + 5, 0)]
                }
            }
        }

        Row {
            anchors { centerIn: parent; verticalCenterOffset: -3 }
            spacing: 12
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.jpDate(clock.date)
                color: Theme.grey
                font { family: Theme.serif; pixelSize: 12; weight: Font.Medium }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.hhmm(clock.date)
                color: Theme.fg
                font { family: Theme.title; pixelSize: 24 }
            }
        }
    }

    // ---- right: tray, status, power ----
    Row {
        anchors { right: parent.right; rightMargin: 14; verticalCenter: stripBg.verticalCenter; verticalCenterOffset: -1 }
        spacing: 16

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Repeater {
                model: SystemTray.items
                Item {
                    id: ti
                    required property var modelData
                    width: 18; height: 18
                    anchors.verticalCenter: parent.verticalCenter
                    IconImage { anchors.fill: parent; source: ti.modelData.icon; asynchronous: true }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: e => {
                            const m = ti.modelData;
                            if (e.button === Qt.RightButton || (e.button === Qt.LeftButton && m.onlyMenu)) {
                                if (m.hasMenu) {
                                    const p = ti.mapToItem(null, 0, ti.height + 10);
                                    m.display(root, p.x, p.y);
                                }
                            } else if (e.button === Qt.MiddleButton) m.secondaryActivate();
                            else m.activate();
                        }
                    }
                }
            }
        }

        Rectangle { visible: SystemTray.items.values.length > 0; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 16; color: Theme.s3 }

        Stat {
            icon: Net.icon
            label: Net.kind === "wifi" ? Net.ssid : Net.kind === "ethernet" ? "wired" : "offline"
            tint: Net.kind === "none" ? Theme.mute : Theme.fg
            maxLabel: 110
        }

        Stat {
            icon: Audio.muted ? "󰝟" : Audio.volume > 0.6 ? "󰕾" : Audio.volume > 0.25 ? "󰖀" : "󰕿"
            label: Audio.muted ? "mute" : Math.round(Audio.volume * 100) + "%"
            tint: Audio.muted ? Theme.mute : Theme.fg
            onClicked: Audio.toggleMute()
            onScrolled: d => Audio.nudge(d * 0.05)
        }

        // stamina bar: the battery, like the hunter's yellow gauge — red when it runs low, moss while charging
        Row {
            visible: root.bat?.isLaptopBattery ?? false
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            readonly property real p: root.bat?.percentage ?? 0
            readonly property bool charging: root.bat?.state === UPowerDeviceState.Charging || root.bat?.state === UPowerDeviceState.FullyCharged
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: parent.charging ? "󱐋" : "󰁹"
                color: parent.charging ? Theme.ok : Theme.grey
                font { family: Theme.nf; pixelSize: 14 }
            }
            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: 64; height: 8
                Rectangle { anchors.fill: parent; color: Theme.bg; border { width: 1; color: Theme.goldDim } }
                Rectangle {
                    x: 2; y: 2
                    height: parent.height - 4
                    width: (parent.width - 4) * parent.parent.p
                    color: parent.parent.charging ? Theme.ok : parent.parent.p < 0.15 ? Theme.red : Theme.gold
                    Behavior on width { NumberAnimation { duration: 600 } }
                }
                // tick marks every quarter
                Repeater {
                    model: 3
                    Rectangle { required property int index; x: (index + 1) * parent.width / 4; y: 2; width: 1; height: parent.height - 4; color: Theme.bg; opacity: 0.7 }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(parent.p * 100)
                color: Theme.fg
                font { family: Theme.title; pixelSize: 13 }
            }
        }

        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: 26; height: 26
            Diamond { anchors.centerIn: parent; size: 26; color: powerMouse.containsMouse ? Theme.redDeep : "transparent"; border: Theme.goldDim }
            Text { anchors.centerIn: parent; text: "⏻"; color: powerMouse.containsMouse ? Theme.fg : Theme.gold; font { family: Theme.nf; pixelSize: 13 } }
            MouseArea { id: powerMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.powerClicked() }
        }
    }

    component Stat: Item {
        id: st
        property string icon
        property string label
        property color tint: Theme.fg
        property real maxLabel: 80
        signal clicked()
        signal scrolled(int d)
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: row.implicitWidth
        implicitHeight: 30
        Row {
            id: row
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7
            Text { anchors.verticalCenter: parent.verticalCenter; text: st.icon; color: st.tint; font { family: Theme.nf; pixelSize: 15 } }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, st.maxLabel)
                elide: Text.ElideRight
                text: st.label
                color: Theme.grey
                font { family: Theme.serif; pixelSize: 12; weight: Font.Medium }
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: st.clicked()
            onWheel: w => st.scrolled(w.angleDelta.y > 0 ? 1 : -1)
        }
    }
}
