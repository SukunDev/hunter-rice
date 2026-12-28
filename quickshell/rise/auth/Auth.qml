import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components
import qs.services
import qs.settings

// rise · sunbreak — the Guild Seal (認可): the password dialog when a program needs admin rights (polkit), instead of
// polkit-gnome's. Off until Options → SHELL turns it on. polkit takes one agent per session, so polkit-gnome is started at
// login as before and leaves only when this one takes over; it comes back when this is turned off, can't register, or the
// shell goes away (guard.sh). The password goes to polkit and nowhere else, and the field is emptied as soon as it is sent.
Scope {
    id: root

    readonly property string gnome: "/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1"
    // a test instance must not take the agent from the session it runs in
    readonly property bool wanted: Theme.state.agent && (!Rules.nested || !!Quickshell.env("RISE_AGENT"))
    property var agent: slot.item
    readonly property var flow: agent?.flow ?? null
    property int tries: 0
    Binding { target: Sys; property: "agentState"; value: !root.wanted ? "off" : root.agent?.isRegistered ? "on" : root.tries > 2 ? "failed" : "starting" }

    Component.onCompleted: if (wanted) take()
    onWantedChanged: wanted ? take() : give()
    function take() { tries = 0; leave.running = true; }
    function give() { slot.active = false; retry.stop(); back.restart(); }
    // polkit-gnome out, then register. Another agent in the way (KDE's, hyprpolkitagent): three tries, then leave it be
    Process { id: leave; command: ["pkill", "-f", "^" + root.gnome]; onExited: enter.restart() }
    Timer { id: enter; interval: 500; onTriggered: { if (!root.wanted) return; slot.active = true; retry.restart(); } }
    Timer {
        id: retry
        interval: 2500
        onTriggered: {
            if (!root.wanted) return;
            if (root.agent?.isRegistered) return Quickshell.execDetached([Quickshell.shellPath("auth/guard.sh"), String(Quickshell.processId)]);
            slot.active = false;
            if (++root.tries > 2) back.restart(); else enter.restart();
        }
    }
    Timer { id: back; interval: 500; onTriggered: Quickshell.execDetached(["sh", "-c", 'pgrep -f "^$1" >/dev/null || { [ -x "$1" ] && exec setsid "$1"; }', "sh", root.gnome]) }
    LazyLoader { id: slot; source: Quickshell.shellPath("auth/Agent.qml") }

    // ---- what is asked. Kept apart from the flow, which is gone the moment it ends, while the dialog still fades ----
    property string message: ""
    property string action: ""
    property string note: ""
    property bool wrong: false
    property bool sent: false
    onFlowChanged: {
        input.text = "";
        if (!flow) return;
        message = flow.message;
        action = flow.actionId;
        note = "";
        wrong = false;
        sent = false;
        // you, when you are one of those who may
        const me = flow.identities.find(i => i.string === Quickshell.env("USER"));
        if (me && flow.selectedIdentity !== me) flow.selectedIdentity = me;
        input.forceActiveFocus();
    }
    Connections {
        target: root.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed() { root.wrong = true; root.sent = false; shake.restart(); }
        function onIsResponseRequiredChanged() { if (root.flow?.isResponseRequired) { root.sent = false; input.forceActiveFocus(); } }
        function onSupplementaryMessageChanged() { root.note = root.flow?.supplementaryMessage ?? ""; }
    }
    function send() {
        if (!flow?.isResponseRequired || !input.text) return; // an empty one would count as a wrong password
        wrong = false;
        note = "";
        sent = true;
        const p = input.text;
        input.text = "";
        flow.submit(p);
    }
    function cancel() { input.text = ""; flow?.cancelAuthenticationRequest(); }

    PanelWindow {
        id: win
        readonly property bool shown: !!root.flow
        property real t: shown ? 1 : 0
        Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }
        visible: t > 0
        onVisibleChanged: if (visible) input.forceActiveFocus() // before this the window can't take it
        Connections { target: input.Window.window; function onActiveChanged() { if (win.shown) input.forceActiveFocus(); } }
        screen: Quickshell.screens.find(s => s.name === Wm.monitor.name) ?? Quickshell.screens[0]
        anchors { left: true; right: true; top: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "rise-launcher"

        // a click outside does nothing: too easy to lose what asked
        Rectangle { anchors.fill: parent; color: Theme.scrim; opacity: win.t; MouseArea { anchors.fill: parent; onClicked: input.forceActiveFocus() } }

        Stage {
            id: stage
            Panel {
                id: card
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 24 * (1 - win.t)
                width: 560
                height: col.implicitHeight + 34 + 30
                opacity: win.t
                padding: 0
                glowing: root.wrong ? 1 : 0.5
                tab: "Guild Seal"
                tabKanji: "認可"

                Column {
                    id: col
                    x: 34
                    y: 38
                    width: parent.width - 68
                    spacing: 16

                    Row {
                        width: parent.width
                        spacing: 18
                        Hanko { id: seal; size: 58; glyph: "印" }
                        Column {
                            width: parent.width - seal.width - 18
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 5
                            Text { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 5; elide: Text.ElideRight; textFormat: Text.PlainText; text: root.message; color: Theme.fg; font { family: Theme.ui; pixelSize: 16; weight: Font.Bold } }
                            Text { width: parent.width; elide: Text.ElideMiddle; textFormat: Text.PlainText; text: root.action; color: Theme.mute; font { family: Theme.nf; pixelSize: 11 } }
                        }
                    }

                    // who answers; with several admins a click takes the next
                    Row {
                        spacing: 8
                        Diamond { anchors.verticalCenter: parent.verticalCenter; size: 7; color: Theme.hilite }
                        Lb { anchors.verticalCenter: parent.verticalCenter; text: "password of"; px: 10 }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            readonly property var who: root.flow?.selectedIdentity ?? null
                            readonly property bool many: (root.flow?.identities.length ?? 0) > 1
                            property string kept: ""
                            onWhoChanged: if (who) kept = who.displayName || who.string
                            textFormat: Text.PlainText
                            text: kept + (many ? "  ▾" : "")
                            color: Theme.silver
                            font { family: Theme.ui; pixelSize: 14; weight: Font.Bold }
                            MouseArea {
                                anchors { fill: parent; margins: -6 }
                                enabled: parent.many
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: { const l = root.flow.identities; input.text = ""; root.flow.selectedIdentity = l[(l.indexOf(root.flow.selectedIdentity) + 1) % l.length]; input.forceActiveFocus(); }
                            }
                        }
                    }

                    Item {
                        id: field
                        width: parent.width
                        height: 54
                        property real dx: 0
                        Rectangle {
                            x: field.dx
                            width: parent.width
                            height: parent.height
                            radius: 10
                            color: Theme.s2
                            border { width: 1; color: root.wrong ? Theme.glow : Theme.fade(Theme.gold, input.activeFocus ? 0.6 : 0.25) }
                            Icon { id: key; x: 18; anchors.verticalCenter: parent.verticalCenter; text: "\u{F0306}"; font.pixelSize: 20; color: root.wrong ? Theme.glow : Theme.gold }
                            TextInput {
                                id: input
                                anchors { left: key.right; leftMargin: 14; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                                clip: true
                                focus: true
                                readOnly: root.sent
                                echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                                passwordCharacter: "◆"
                                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                                color: Theme.gold
                                selectionColor: Theme.s3
                                font { family: Theme.ui; pixelSize: 18; letterSpacing: echoMode === TextInput.Password ? 4 : 0 }
                                cursorDelegate: Rectangle { width: 2; color: Theme.accent; visible: !root.sent }
                                onTextChanged: if (text) root.wrong = false
                                Keys.onPressed: e => {
                                    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.send();
                                    else if (e.key === Qt.Key_Escape) root.cancel();
                                    else return;
                                    e.accepted = true;
                                }
                                Text {
                                    visible: !input.text
                                    text: root.sent ? "checking the seal…" : root.wrong ? "wrong password · try again" : root.flow && !root.flow.isResponseRequired ? "waiting…" : (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                                    color: root.wrong ? Theme.glow : Theme.mute
                                    font { family: Theme.ui; pixelSize: 15 }
                                }
                            }
                        }
                        SequentialAnimation {
                            id: shake
                            NumberAnimation { target: field; property: "dx"; to: -14; duration: 50 }
                            NumberAnimation { target: field; property: "dx"; to: 11; duration: 70 }
                            NumberAnimation { target: field; property: "dx"; to: -6; duration: 60 }
                            NumberAnimation { target: field; property: "dx"; to: 0; duration: 60 }
                        }
                    }
                    // PAM's own words: a finger to be read, how long the account stays locked
                    Text { visible: !!root.note; width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: root.note; color: Theme.hilite; font { family: Theme.ui; pixelSize: 13 } }

                    Item {
                        width: parent.width
                        height: 40
                        Lb { anchors.verticalCenter: parent.verticalCenter; text: "↵ allow · esc refuse"; px: 9 }
                        Row {
                            anchors.right: parent.right
                            spacing: 10
                            SealButton { text: "refuse"; onHit: root.cancel() }
                            SealButton { text: "allow"; lit: true; enabled: !!input.text && !root.sent; onHit: root.send() }
                        }
                    }
                }
            }
        }
    }
}
