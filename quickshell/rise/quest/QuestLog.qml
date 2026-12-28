import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services
import "../services/due.js" as Due

// rise · sunbreak — the Quest Log (Super+J): post your to-dos as quests, clear them for HRP, watch your Hunter Rank grow.
// Type + ↵ — post; the pills under it say when and how often, or the text does (@tomorrow @18:00 @weekly). Click a quest — clear it (a QUEST CLEAR stamp drops). Right click — another day. × — remove. Click a cleared one — reopen.
PanelWindow {
    id: root

    property bool shown: false
    property real t: shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
    function toggle() { shown ? close() : open(); }
    // what the pills say for the next quest
    property real due: 0
    property string every: ""
    readonly property var draft: Quests.parse(input.text, { due, every })
    // no day → today → tomorrow → in a week → no day
    function later(t) {
        const today = Due.midnight(Date.now()), way = [0, today, Due.plus(today, 1), Due.plus(today, 7)], i = way.indexOf(t ? Due.midnight(t) : 0);
        return way[(i + 1) % way.length];
    }
    function open() { shown = true; due = 0; every = ""; input.text = ""; input.forceActiveFocus(); }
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
            height: Math.min(stage.height - 220, body.implicitHeight + 34 + 24)
            opacity: root.t
            padding: 24
            tab: "Quest Log"
            tabKanji: "狩猟記録"
            MouseArea { anchors.fill: parent }

            Column {
                id: body
                y: 10 // clear of the title tab
                width: parent.width
                spacing: 14

                Row {
                    width: parent.width
                    spacing: 14

                    // hunter rank: HR, the climb to the next one, how to earn it
                    Card {
                        width: 400
                        height: 190
                        title: "hunter rank"
                        kanji: "狩人"
                        Row {
                            id: rankRow
                            width: parent.width
                            spacing: 16
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6
                                Text { anchors.baseline: hr.baseline; text: "HR"; color: Theme.gold; font { family: Theme.dot; pixelSize: 18; weight: Font.Bold } }
                                Text { id: hr; text: Quests.rank; color: Theme.fg; font { family: Theme.dot; pixelSize: 40; weight: Font.Bold } }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - x
                                spacing: 4
                                Item {
                                    width: parent.width; height: 16
                                    Row {
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 6
                                        Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: Theme.fg }
                                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Next rank"; color: Theme.fg; font { family: Theme.ui; pixelSize: 13; weight: Font.Bold } }
                                        Lb { anchors.verticalCenter: parent.verticalCenter; text: "hrp"; px: 8 }
                                    }
                                    Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: `${Quests.points - Quests.floor} / ${Quests.ceil - Quests.floor}`; color: Theme.hilite; font { family: Theme.ui; pixelSize: 13; weight: Font.Bold } }
                                }
                                Gauge { x: 12; width: parent.width - 12; height: 7; f: Quests.progress; color: Theme.accent }
                            }
                        }
                        Dash { anchors { left: parent.left; right: parent.right; bottom: hint.top; bottomMargin: 8 } }
                        Lb { id: hint; anchors.bottom: parent.bottom; width: parent.width; elide: Text.ElideRight; text: "clear a quest · +50 hrp    focus hunt · +25 hrp"; px: 9 }
                    }

                    // post a quest
                    Card {
                        width: parent.width - 400 - parent.spacing
                        height: 190
                        title: "post a quest"
                        kanji: "掲示"
                        Item {
                            width: parent.width
                            height: 52
                            Rectangle { anchors.fill: parent; radius: 10; color: Theme.s2; border { width: 1; color: Theme.fade(Theme.gold, input.activeFocus ? 0.55 : 0.25) } }
                            Text { id: plus; x: 18; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: Theme.gold; font { family: Theme.dot; pixelSize: 24; weight: Font.Bold } }
                            TextInput {
                                id: input
                                anchors { left: plus.right; leftMargin: 12; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                                color: Theme.fg
                                selectionColor: Theme.s3
                                clip: true
                                font { family: Theme.ui; pixelSize: 17 }
                                cursorDelegate: Rectangle { width: 2; color: Theme.accent }
                                Keys.onPressed: e => {
                                    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (Quests.add(text, { due: root.due, every: root.every })) { text = ""; root.due = 0; root.every = ""; } e.accepted = true; }
                                    else if (e.key === Qt.Key_Escape) { root.close(); e.accepted = true; }
                                }
                                Text { visible: !input.text; text: "Post a new quest…"; color: Theme.mute; font: input.font }
                            }
                        }
                        Row {
                            y: 60
                            spacing: 8
                            When { icon: "\u{F00ED}"; lit: root.draft.due > 0; text: root.draft.due ? Quests.label(root.draft) : "any day"; onHit: { root.due = root.later(root.due); input.forceActiveFocus(); } }
                            When { icon: "\u{F0456}"; lit: !!root.draft.every; text: Due.NAMES[root.draft.every]; onHit: { root.every = Due.EVERY[(Due.EVERY.indexOf(root.every) + 1) % Due.EVERY.length]; input.forceActiveFocus(); } }
                        }
                        Dash { anchors { left: parent.left; right: parent.right; bottom: keys.top; bottomMargin: 8 } }
                        Lb { id: keys; anchors.bottom: parent.bottom; width: parent.width; elide: Text.ElideRight; text: "↵ accept · or type @tomorrow @18:00 @weekly"; px: 9 }
                    }
                }

                // active quests: click to clear, × to remove
                Card {
                    width: parent.width
                    title: `active quests · ${Quests.active.length}`
                    kanji: "依頼"
                    Column {
                        width: parent.width
                        spacing: 0
                        Text { visible: !Quests.active.length; height: 30; verticalAlignment: Text.AlignVCenter; text: "No quests posted. The village is quiet."; color: Theme.mute; font { family: Theme.ui; pixelSize: 14 } }
                        Repeater {
                            model: Quests.active
                            Item {
                                id: q
                                required property var modelData
                                width: parent.width
                                height: 42
                                Rectangle { anchors { fill: parent; bottomMargin: 3; topMargin: 1 } radius: 6; visible: qh.hovered; color: Theme.fade(Theme.accent, 0.22); border { width: 1; color: Theme.fade(Theme.gold, 0.6) } }
                                readonly property bool late: Quests.late(modelData)
                                Diamond { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 8; color: q.late ? Theme.glow : Theme.hilite }
                                Text { anchors { left: parent.left; leftMargin: 32; right: x1.left; rightMargin: 12; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: q.modelData.text; color: Theme.fg; font { family: Theme.ui; pixelSize: 15; weight: Font.Bold } }
                                Text { id: x1; anchors { right: del.left; rightMargin: 14; verticalCenter: parent.verticalCenter } text: qh.hovered ? "clear · right: day" : (q.modelData.every ? "↻ " : "") + (Quests.label(q.modelData) || Qt.formatDate(new Date(q.modelData.made), "d MMM")); color: qh.hovered ? Theme.hilite : q.late ? Theme.glow : q.modelData.due ? Theme.silver : Theme.mute; font { family: Theme.ui; pixelSize: 12; weight: Font.Bold } }
                                Text {
                                    id: del
                                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                    text: "×"; color: dh.hovered ? Theme.glow : Theme.mute; font { family: Theme.ui; pixelSize: 20; weight: Font.Bold }
                                    HoverHandler { id: dh; cursorShape: Qt.PointingHandCursor }
                                    TapHandler { onTapped: Quests.remove(q.modelData.id) }
                                }
                                Dash { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } }
                                HoverHandler { id: qh; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Quests.clear(q.modelData.id) }
                                TapHandler { acceptedButtons: Qt.RightButton; onTapped: Quests.move(q.modelData.id, root.later(q.modelData.due ?? 0)) }
                            }
                        }
                    }
                }

                // cleared: the last five, click to reopen; sweep clears the list
                Card {
                    visible: Quests.cleared.length > 0
                    width: parent.width
                    title: `cleared · ${Quests.cleared.length}`
                    kanji: "済"
                    Column {
                        width: parent.width
                        Repeater {
                            model: Quests.cleared.slice(0, 5)
                            Item {
                                id: c
                                required property var modelData
                                width: parent.width
                                height: 34
                                Hanko { x: 4; anchors.verticalCenter: parent.verticalCenter; size: 22; glyph: "済" }
                                Text { anchors { left: parent.left; leftMargin: 38; right: parent.right; rightMargin: 90; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: c.modelData.text; color: Theme.grey; font { family: Theme.ui; pixelSize: 14; strikeout: true } }
                                Text { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: ch.hovered ? "reopen" : Qt.formatDate(new Date(c.modelData.done), "d MMM"); color: ch.hovered ? Theme.hilite : Theme.mute; font { family: Theme.ui; pixelSize: 12; weight: Font.Bold } }
                                HoverHandler { id: ch; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Quests.reopen(c.modelData.id) }
                            }
                        }
                        Item {
                            width: parent.width; height: 26
                            Row {
                                anchors { right: parent.right; rightMargin: 12; bottom: parent.bottom }
                                spacing: 6
                                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: sh.hovered ? Theme.glow : Theme.grey }
                                Lb { text: "sweep cleared"; px: 9; color: sh.hovered ? Theme.glow : Theme.grey }
                                HoverHandler { id: sh; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Quests.sweep() }
                            }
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

    // a pill that steps through its choices
    component When: Rectangle {
        id: pill
        property string icon
        property string text
        property bool lit
        signal hit()
        width: row.width + 24
        height: 30
        radius: 15
        color: ph.containsMouse ? Theme.s3 : Theme.s2
        border { width: 1; color: Theme.fade(Theme.gold, lit ? 0.75 : 0.25) }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Icon { anchors.verticalCenter: parent.verticalCenter; text: pill.icon; font.pixelSize: 14; color: pill.lit ? Theme.hilite : Theme.grey }
            Lb { anchors.verticalCenter: parent.verticalCenter; text: pill.text; px: 10; color: pill.lit ? Theme.fg : Theme.grey }
        }
        MouseArea { id: ph; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.hit() }
    }
}
