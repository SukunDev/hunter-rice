import QtQuick
import qs

// rise: what a notification lets you do: its buttons, and a reply field when the app takes one (Telegram and others: the
// "inline-reply" action). Used on the toast (Glyph) and on the card in Hunter's Kit. MouseArea, not TapHandler: a tap here
// must not reach the card, whose own tap opens the app and clears the notification
Column {
    id: root

    property var n: null             // the Notification; may go away while the toast leaves
    property bool replying: false    // the field is open: the window needs the keyboard
    signal used()                    // a button was pressed or a reply sent
    signal touched()                 // any click in here

    readonly property bool canReply: n?.hasInlineReply ?? false
    readonly property var acts: (n?.actions ?? []).filter(a => a.identifier !== "default" && a.identifier !== "inline-reply" && !!a.text).slice(0, 3)
    visible: canReply || acts.length > 0
    spacing: 8

    function send() {
        const text = input.text.trim();
        if (!text || !n) return;
        n.sendInlineReply(text);
        input.text = "";
        replying = false;
        used();
    }

    Row {
        visible: !root.replying
        spacing: 8
        Chip { visible: root.canReply; text: "reply"; lit: true; onHit: { root.replying = true; input.forceActiveFocus(); } }
        Repeater {
            model: root.acts.length
            Chip {
                required property int index
                text: root.acts[index]?.text ?? ""
                width: Math.min(implicitWidth, (root.width - 8 * root.acts.length - (root.canReply ? 80 : 0)) / Math.max(1, root.acts.length))
                onHit: { const a = root.acts[index]; if (a) a.invoke(); root.used(); }
            }
        }
    }
    Rectangle {
        visible: root.replying
        width: root.width
        height: 38
        radius: 8
        color: Theme.s1
        border { width: 1; color: Theme.fade(Theme.gold, input.activeFocus ? 0.7 : 0.3) }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: { root.touched(); input.forceActiveFocus(); } }
        TextInput {
            id: input
            anchors { left: parent.left; leftMargin: 12; right: go.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            clip: true
            color: Theme.fg
            selectionColor: Theme.s3
            font { family: Theme.ui; pixelSize: 14 }
            cursorDelegate: Rectangle { width: 2; color: Theme.accent }
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.send();
                else if (e.key === Qt.Key_Escape) root.replying = false;
                else return;
                e.accepted = true;
            }
            Text { visible: !input.text; width: parent.width; elide: Text.ElideRight; text: root.n?.inlineReplyPlaceholder || "Write a reply…"; color: Theme.mute; font: input.font }
        }
        Icon {
            id: go
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            text: "\u{F048A}"
            font.pixelSize: 18
            color: input.text.trim() ? Theme.glow : Theme.mute
            MouseArea { anchors { fill: parent; margins: -10 } cursorShape: Qt.PointingHandCursor; onClicked: { root.touched(); root.send(); } }
        }
    }

    component Chip: Rectangle {
        id: chip
        property string text
        property bool lit: false
        signal hit()
        implicitWidth: lb.implicitWidth + 24
        width: implicitWidth
        height: 28
        radius: 14
        color: ma.containsMouse ? Theme.accent : Theme.s3
        border { width: 1; color: Theme.fade(Theme.gold, lit || ma.containsMouse ? 0.7 : 0.25) }
        Behavior on color { ColorAnimation { duration: 140 } }
        Lb { id: lb; anchors.centerIn: parent; width: Math.min(implicitWidth, chip.width - 16); elide: Text.ElideRight; textFormat: Text.PlainText; text: chip.text; px: 10; color: ma.containsMouse ? Theme.accentText : Theme.fg }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.touched(); chip.hit(); } }
    }
}
