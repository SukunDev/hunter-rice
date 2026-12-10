import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components

// the Quest Board: tap Super. Type to filter, ↑↓ to pick, ↵ to accept the quest (launch), esc to walk away.
// The picked row gets a red brush swipe behind it and a gold marker, like the cursor on the village request board.
PanelWindow {
    id: root

    property bool shown: false
    property string query: ""
    property int sel: 0
    property var apps: []

    function toggle() { shown ? close() : open(); }
    function open() { query = ""; input.text = ""; sel = 0; shown = true; input.forceActiveFocus(); }
    function close() { shown = false; }

    // DesktopEntries fills in one by one on start: rebuild once it settles, not on every entry
    Timer {
        id: rebuild
        interval: 200
        running: true
        onTriggered: root.apps = DesktopEntries.applications.values.filter(e => !e.noDisplay).map(e => ({
            name: e.name, generic: e.genericName || e.comment || "", icon: e.icon,
            hay: `${e.name} ${e.genericName} ${e.id} ${(e.keywords ?? []).join(" ")}`.toLowerCase(), entry: e
        })).sort((a, b) => a.name.localeCompare(b.name))
    }
    Connections { target: DesktopEntries.applications; function onValuesChanged() { rebuild.restart(); } }

    // starts-with on the name beats a match anywhere; then alphabetical
    readonly property var results: {
        const q = query.trim().toLowerCase();
        if (!q) return apps;
        const words = q.split(/\s+/);
        return apps.filter(a => words.every(w => a.hay.includes(w)))
            .map(a => ({ a, s: a.name.toLowerCase().startsWith(q) ? 0 : a.name.toLowerCase().includes(q) ? 1 : 2 }))
            .sort((x, y) => x.s - y.s).map(x => x.a);
    }
    onResultsChanged: sel = 0

    function accept() {
        const a = results[sel];
        if (!a) return;
        a.entry.execute();
        close();
    }

    visible: shown || card.opacity > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-launcher"

    Rectangle {
        anchors.fill: parent
        color: Theme.fade(Theme.bg, root.shown ? 0.55 : 0)
        Behavior on color { ColorAnimation { duration: Theme.t } }
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Frame {
        id: card
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.shown ? 0 : 30
        width: 680
        height: 580
        opacity: root.shown ? 1 : 0
        padding: 30
        Behavior on opacity { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.slash } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.slash } }
        MouseArea { anchors.fill: parent } // swallow clicks so the scrim doesn't close us

        Column {
            anchors.fill: parent
            spacing: 16

            // header: 依頼 in brush over a red swipe, english beside it
            Item {
                width: parent.width
                height: 50
                Brush { x: -8; width: 150; height: 46; anchors.verticalCenter: parent.verticalCenter; color: Theme.red; seed: 2 }
                Text {
                    x: 22
                    anchors.verticalCenter: parent.verticalCenter
                    text: "依頼"
                    color: Theme.fg
                    font { family: Theme.brush; pixelSize: 34 }
                }
                Column {
                    x: 160
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text { text: "QUEST BOARD"; color: Theme.gold; font { family: Theme.title; pixelSize: 20; letterSpacing: 3 } }
                    Text { text: `${root.results.length} requests posted in Kamura`; color: Theme.grey; font { family: Theme.serif; pixelSize: 12 } }
                }
            }

            // search: an ink line with a brush caret
            Item {
                width: parent.width
                height: 44
                Text {
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    text: "󰍉"
                    color: Theme.gold
                    font { family: Theme.nf; pixelSize: 18 }
                }
                TextInput {
                    id: input
                    anchors { left: parent.left; leftMargin: 32; right: parent.right; verticalCenter: parent.verticalCenter }
                    color: Theme.fg
                    selectionColor: Theme.redDeep
                    cursorDelegate: Rectangle { width: 2; color: Theme.red }
                    font { family: Theme.serif; pixelSize: 19; weight: Font.Medium }
                    onTextChanged: root.query = text
                    Keys.onPressed: e => {
                        const n = root.results.length;
                        if (e.key === Qt.Key_Down || (e.key === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier))) root.sel = n ? (root.sel + 1) % n : 0;
                        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) root.sel = n ? (root.sel + n - 1) % n : 0;
                        else if (e.key === Qt.Key_PageDown) root.sel = Math.min(n - 1, root.sel + 8);
                        else if (e.key === Qt.Key_PageUp) root.sel = Math.max(0, root.sel - 8);
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.accept();
                        else if (e.key === Qt.Key_Escape) root.close();
                        else return;
                        e.accepted = true;
                    }
                    Text {
                        visible: !input.text
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Search for a quest…"
                        color: Theme.mute
                        font: input.font
                    }
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.goldDim }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: input.activeFocus ? parent.width : 0
                    height: 2
                    color: Theme.red
                    Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.slash } }
                }
            }

            ListView {
                id: list
                width: parent.width
                height: parent.height - 50 - 44 - 16 * 3 - footer.height
                clip: true
                model: root.results
                currentIndex: root.sel
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 140
                highlightFollowsCurrentItem: true
                preferredHighlightBegin: 0
                preferredHighlightEnd: height
                highlightRangeMode: ListView.ApplyRange
                highlight: Item {
                    width: list.width
                    height: 52
                    Brush { anchors.fill: parent; anchors.rightMargin: 40; color: Theme.redDeep; opacity: 0.95; seed: 4 }
                }
                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool on: root.sel === index
                    width: list.width
                    height: 52

                    Diamond {
                        anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                        size: 9
                        color: Theme.gold
                        opacity: row.on ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                    }
                    IconImage {
                        id: ico
                        anchors { left: parent.left; leftMargin: 24; verticalCenter: parent.verticalCenter }
                        implicitSize: 30
                        source: Quickshell.iconPath(row.modelData.icon, "application-x-executable")
                        asynchronous: true
                    }
                    Column {
                        anchors { left: ico.right; leftMargin: 14; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                        spacing: 1
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: row.modelData.name
                            color: row.on ? Theme.fg : Qt.darker(Theme.fg, 1.15)
                            font { family: Theme.serif; pixelSize: 15; weight: row.on ? Font.Bold : Font.Medium }
                        }
                        Text {
                            visible: text
                            width: parent.width
                            elide: Text.ElideRight
                            text: row.modelData.generic
                            color: row.on ? Theme.fade(Theme.fg, 0.7) : Theme.mute
                            font { family: Theme.serif; pixelSize: 11 }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.sel = row.index
                        onClicked: root.accept()
                    }
                }

                Text {
                    visible: !root.results.length
                    anchors.centerIn: parent
                    text: "No such quest on the board"
                    color: Theme.mute
                    font { family: Theme.serif; pixelSize: 14; italic: true }
                }
            }

            Row {
                id: footer
                spacing: 18
                height: 16
                Repeater {
                    model: [["↑↓", "choose"], ["↵", "depart"], ["esc", "abandon"]]
                    Row {
                        required property var modelData
                        spacing: 6
                        Text { text: parent.modelData[0]; color: Theme.gold; font { family: Theme.nf; pixelSize: 11 } }
                        Text { text: parent.modelData[1]; color: Theme.mute; font { family: Theme.serif; pixelSize: 11 } }
                    }
                }
            }
        }
    }
}
