import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services

// rise · sunbreak — the Quest Log (Super+J): post your to-dos as quests, clear them for HRP, watch your Hunter Rank grow.
// Type + ↵ — post. Click a quest — clear it (a QUEST CLEAR stamp drops). × — remove. Click a cleared one — reopen.
PanelWindow {
    id: root

    property bool shown: false
    property real t: shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
    function toggle() { shown ? close() : open(); }
    function open() { shown = true; input.text = ""; input.forceActiveFocus(); }
    function close() { shown = false; }

    // the stamp
    property string stamped: ""
    property real stampT: 0
    Connections {
        target: Quests
        function onClearedOne(q) { root.stamped = q.text; stampAnim.restart(); }
    }
    SequentialAnimation {
        id: stampAnim
        NumberAnimation { target: root; property: "stampT"; from: 0; to: 1; duration: 260; easing.type: Easing.OutBack }
        PauseAnimation { duration: 1000 }
        NumberAnimation { target: root; property: "stampT"; to: 0; duration: 300 }
    }

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-launcher"

    Rectangle {
        anchors.fill: parent
        color: Theme.fade(Theme.bg, 0.6 * root.t)
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Stage {
        id: stage
        Panel {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            y: 130 + 24 * (1 - root.t)
            width: 780
            height: Math.min(stage.height - 220, body.implicitHeight + 70)
            opacity: root.t
            padding: 34
            crest: true
            MouseArea { anchors.fill: parent }

            Column {
                id: body
                width: parent.width
                spacing: 18

                // header: brush stroke + decorative kanji, the English title beside it
                Item {
                    width: parent.width
                    height: 56
                    Brush { x: -8; width: 170; height: 50; anchors.verticalCenter: parent.verticalCenter; color: Theme.accent; seed: 5 }
                    Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "狩猟記録"; color: Theme.fg; font { family: Theme.brush; pixelSize: 30 } }
                    Column {
                        x: 180
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text { text: "Quest Log"; color: Theme.fg; font { family: Theme.dot; pixelSize: 26; weight: Font.Bold } }
                        Lb { text: `${Quests.active.length} active · ${Quests.cleared.length} cleared`; px: 10; color: Theme.hilite }
                    }
                }

                // hunter rank
                Item {
                    width: parent.width
                    height: 74
                    Rectangle { anchors.fill: parent; radius: 8; color: Theme.fade(Theme.s2, 0.7); border { width: 1; color: Theme.fade(Theme.gold, 0.25) } }
                    Row {
                        anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
                        spacing: 14
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            Lb { text: "hunter rank"; px: 10 }
                            Row {
                                spacing: 6
                                Text { anchors.baseline: hr.baseline; text: "HR"; color: Theme.gold; font { family: Theme.dot; pixelSize: 20; weight: Font.Bold } }
                                Text { id: hr; text: Quests.rank; color: Theme.fg; font { family: Theme.dot; pixelSize: 40; weight: Font.Bold } }
                            }
                        }
                    }
                    Column {
                        anchors { left: parent.left; leftMargin: 170; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                        spacing: 8
                        Item {
                            width: parent.width; height: 18
                            Row { spacing: 7; Diamond { anchors.verticalCenter: parent.verticalCenter; size: 7; color: Theme.fg } Text { text: "Next rank"; color: Theme.fg; font { family: Theme.ui; pixelSize: 14; weight: Font.Bold } } }
                            Text { anchors.right: parent.right; text: `${Quests.points - Quests.floor} / ${Quests.ceil - Quests.floor} HRP`; color: Theme.hilite; font { family: Theme.ui; pixelSize: 14; weight: Font.Bold } }
                        }
                        Gauge { width: parent.width; height: 9; f: Quests.progress; color: Theme.accent }
                        Lb { text: "clear a quest · +50 hrp      finish a focus hunt · +25 hrp"; px: 9 }
                    }
                }

                // post a quest
                Item {
                    width: parent.width
                    height: 56
                    Rectangle { anchors.fill: parent; radius: 10; color: Theme.s2; border { width: 1; color: Theme.fade(Theme.gold, input.activeFocus ? 0.55 : 0.25) } }
                    Text { id: plus; x: 20; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: Theme.gold; font { family: Theme.dot; pixelSize: 24; weight: Font.Bold } }
                    TextInput {
                        id: input
                        anchors { left: plus.right; leftMargin: 14; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                        color: Theme.fg
                        selectionColor: Theme.s3
                        clip: true
                        font { family: Theme.ui; pixelSize: 18 }
                        cursorDelegate: Rectangle { width: 2; color: Theme.accent }
                        Keys.onPressed: e => {
                            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { Quests.add(text); text = ""; e.accepted = true; }
                            else if (e.key === Qt.Key_Escape) { root.close(); e.accepted = true; }
                        }
                        Text { visible: !input.text; text: "Post a new quest… (↵ accept)"; color: Theme.mute; font: input.font }
                    }
                }

                Title { width: parent.width; text: "active quests"; kanji: "依頼"; px: 11 }
                Text { visible: !Quests.active.length; text: "No quests posted. The village is quiet."; color: Theme.mute; font { family: Theme.ui; pixelSize: 14 } }
                Column {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: Quests.active
                        Item {
                            id: q
                            required property var modelData
                            width: parent.width
                            height: 46
                            Rectangle { anchors.fill: parent; radius: 8; color: qh.hovered ? Theme.fade(Theme.accent, 0.22) : Theme.fade(Theme.s2, 0.6); border { width: 1; color: qh.hovered ? Theme.fade(Theme.gold, 0.6) : Theme.fade(Theme.silver, 0.15) } }
                            Diamond { x: 18; anchors.verticalCenter: parent.verticalCenter; size: 9; color: Theme.hilite }
                            Text { anchors { left: parent.left; leftMargin: 40; right: x1.left; rightMargin: 12; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: q.modelData.text; color: Theme.fg; font { family: Theme.ui; pixelSize: 16; weight: Font.Bold } }
                            Lb { id: x1; anchors { right: del.left; rightMargin: 14; verticalCenter: parent.verticalCenter } text: qh.hovered ? "click · clear" : Qt.formatDate(new Date(q.modelData.made), "d MMM"); px: 9; color: qh.hovered ? Theme.hilite : Theme.mute }
                            Text {
                                id: del
                                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                                text: "×"; color: dh.hovered ? Theme.glow : Theme.mute; font { family: Theme.ui; pixelSize: 20; weight: Font.Bold }
                                HoverHandler { id: dh; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Quests.remove(q.modelData.id) }
                            }
                            HoverHandler { id: qh; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: Quests.clear(q.modelData.id) }
                        }
                    }
                }

                Item {
                    visible: Quests.cleared.length > 0
                    width: parent.width; height: 20
                    Title { width: parent.width - sweep.width - 16; text: "cleared"; kanji: "済"; px: 11 }
                    Lb { id: sweep; anchors.right: parent.right; text: "sweep"; px: 10; color: sh.hovered ? Theme.glow : Theme.grey
                        HoverHandler { id: sh; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Quests.sweep() } }
                }
                Column {
                    width: parent.width
                    spacing: 4
                    Repeater {
                        model: Quests.cleared.slice(0, 5)
                        Item {
                            id: c
                            required property var modelData
                            width: parent.width
                            height: 34
                            Hanko { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 22; glyph: "済" }
                            Text { anchors { left: parent.left; leftMargin: 46; right: parent.right; rightMargin: 90; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: c.modelData.text; color: Theme.grey; font { family: Theme.ui; pixelSize: 14; strikeout: true } }
                            Lb { anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: ch.hovered ? "reopen" : Qt.formatDate(new Date(c.modelData.done), "d MMM"); px: 9; color: ch.hovered ? Theme.hilite : Theme.mute }
                            HoverHandler { id: ch; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: Quests.reopen(c.modelData.id) }
                        }
                    }
                }
            }

            // QUEST CLEAR — the stamp drops onto the board
            Item {
                anchors.centerIn: parent
                visible: root.stampT > 0
                opacity: Math.min(1, root.stampT * 1.5)
                scale: 2.2 - 1.2 * root.stampT
                rotation: -8
                Column {
                    anchors.centerIn: parent
                    spacing: 8
                    Hanko { anchors.horizontalCenter: parent.horizontalCenter; size: 120; glyph: "済" }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "QUEST CLEAR"; color: Theme.hilite; style: Text.Outline; styleColor: Theme.bg; font { family: Theme.dot; pixelSize: 44; weight: Font.Bold; letterSpacing: 4 } }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; width: 420; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: root.stamped; color: Theme.fg; style: Text.Outline; styleColor: Theme.bg; font { family: Theme.ui; pixelSize: 16; weight: Font.Bold } }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "+50 HRP"; color: Theme.gold; style: Text.Outline; styleColor: Theme.bg; font { family: Theme.dot; pixelSize: 20; weight: Font.Bold } }
                }
            }
        }
    }
}
