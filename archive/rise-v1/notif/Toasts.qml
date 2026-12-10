import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components
import qs.services

// "Quest Update" toasts, top-right under the bar. Each slides in from the right with a gold frame; critical ones carry a
// red seal and stay until clicked. Click: default action (or dismiss). Right-click: dismiss.
PanelWindow {
    id: root

    property var shown: [] // notifications currently on screen, newest first
    readonly property int maxShown: 4

    Connections {
        target: Notifs
        function onArrived(n) { root.shown = [n].concat(root.shown.filter(x => x !== n)).slice(0, root.maxShown); }
    }
    function drop(n) { shown = shown.filter(x => x !== n); }

    visible: shown.length > 0
    anchors { top: true; right: true }
    margins { top: 12; right: 14 }
    implicitWidth: 400
    implicitHeight: Math.max(1, stack.implicitHeight)
    exclusionMode: ExclusionMode.Normal
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rise-toasts"

    Column {
        id: stack
        width: parent.width
        spacing: 12
        Repeater {
            model: root.shown
            Toast {}
        }
    }

    component Toast: Item {
        id: t
        required property var modelData
        readonly property var n: modelData
        readonly property bool critical: n.urgency === NotificationUrgency.Critical
        width: stack.width
        height: frame.implicitHeight
        implicitHeight: height

        property real slide: 1
        Component.onCompleted: slide = 0
        Behavior on slide { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.slash } }

        Timer {
            running: !t.critical && !hover.hovered
            interval: t.n.expireTimeout > 0 ? t.n.expireTimeout : 6000
            onTriggered: root.drop(t.n)
        }
        // the app closed it (or it was dismissed elsewhere)
        Connections { target: t.n; function onClosed() { root.drop(t.n); } }

        Frame {
            id: frame
            x: t.slide * 60
            opacity: 1 - t.slide
            width: parent.width
            implicitHeight: body.implicitHeight + 2 * padding
            height: implicitHeight
            cut: 10
            padding: 18
            crest: false
            line: t.critical ? Theme.red : Theme.gold

            Row {
                id: body
                width: parent.width
                spacing: 14

                Item {
                    width: 40; height: 40
                    IconImage {
                        id: img
                        anchors.fill: parent
                        visible: status === Image.Ready
                        source: t.n.image || (t.n.appIcon ? Quickshell.iconPath(t.n.appIcon, true) : "")
                        asynchronous: true
                    }
                    Hanko { visible: !img.visible; anchors.centerIn: parent; size: 34; glyph: t.critical ? "急" : "報"; ink: t.critical ? Theme.red : Theme.redDeep }
                }

                Column {
                    width: parent.width - 54
                    spacing: 4
                    Row {
                        spacing: 8
                        Diamond { anchors.verticalCenter: parent.verticalCenter; size: 7; color: t.critical ? Theme.red : Theme.gold }
                        Text {
                            text: (t.critical ? "URGENT QUEST · " : "QUEST UPDATE · ") + (t.n.appName || "Kamura").toUpperCase()
                            color: t.critical ? Theme.red : Theme.gold
                            font { family: Theme.title; pixelSize: 11; letterSpacing: 1.5 }
                        }
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        text: t.n.summary
                        color: Theme.fg
                        font { family: Theme.serif; pixelSize: 15; weight: Font.Bold }
                    }
                    Text {
                        visible: text
                        width: parent.width
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: t.n.body
                        color: Theme.grey
                        font { family: Theme.serif; pixelSize: 13 }
                    }
                    Row {
                        visible: t.n.actions.length > 0
                        topPadding: 4
                        spacing: 8
                        Repeater {
                            model: t.n.actions
                            Rectangle {
                                id: act
                                required property var modelData
                                width: lbl.implicitWidth + 22
                                height: 26
                                color: am.containsMouse ? Theme.redDeep : Theme.s2
                                border { width: 1; color: Theme.goldDim }
                                Text { id: lbl; anchors.centerIn: parent; text: act.modelData.text; color: Theme.fg; font { family: Theme.serif; pixelSize: 12; weight: Font.Medium } }
                                MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: act.modelData.invoke() }
                            }
                        }
                    }
                }
            }
        }

        HoverHandler { id: hover }
        TapHandler {
            acceptedButtons: Qt.LeftButton
            onTapped: {
                const d = t.n.actions.find(a => a.identifier === "default");
                if (d) d.invoke(); else t.n.dismiss();
                root.drop(t.n);
            }
        }
        TapHandler { acceptedButtons: Qt.RightButton; onTapped: { t.n.dismiss(); root.drop(t.n); } }
    }
}
