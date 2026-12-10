import QtQuick

// RISE · Sunbreak — the login screen (SDDM, Qt 6). Self-contained: SDDM runs as its own user before any session, so
// nothing from the shell is imported. Same language as the lock screen "Quest Paused": the wallpaper sunk in midnight,
// the sun-and-moon crest, the time in Cinzel capitals; below, the hunter (←/→ or the arrows to pick a user), a password
// plate where typed characters are brass diamonds (a failed login turns it qurio pink and shakes it), the session as
// chips, and Sleep / Reboot / Power off plates in the corner. Japanese only as decoration.
Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#090B12"

    // ---- palette: Elgado Night ----
    readonly property color bg: "#090B12"
    readonly property color s1: "#10131D"
    readonly property color s2: "#181C2A"
    readonly property color s3: "#272C3F"
    readonly property color mute: "#4A506B"
    readonly property color grey: "#8C91A7"
    readonly property color fg: "#E8E4D8"
    readonly property color gold: "#C9A35B"
    readonly property color silver: "#C3C9D6"
    readonly property color accent: "#C72A5C"
    readonly property color glow: "#FF5C93"
    readonly property color hilite: "#EAD37C"
    function fade(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function hex(c) { return c.toString().slice(-6); }

    FontLoader { id: cinzel; source: "fonts/Cinzel[wght].ttf" }
    FontLoader { id: maru; source: "fonts/ZenMaruGothic-Regular.ttf" }
    FontLoader { id: maruB; source: "fonts/ZenMaruGothic-Bold.ttf" }
    FontLoader { id: brush; source: "fonts/YujiSyuku-Regular.ttf" }
    readonly property string fTitle: cinzel.name || "serif"
    readonly property string fUi: maru.name || "sans-serif"
    readonly property string fBrush: brush.name || "serif"

    // ---- state ----
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }
    property int ui: Math.max(0, userModel.lastIndex)
    property int si: Math.max(0, sessionModel.lastIndex)
    property bool failed: false
    property bool busy: false
    // itemAt() is a call, not a property: a binding on it alone is evaluated once — before the Repeater has made its
    // items — and never again, which left the login name empty. users.count changes as the items arrive, so it re-runs
    readonly property var whoItem: users.count > 0 ? users.itemAt(Math.min(ui, users.count - 1)) : null
    readonly property string who: whoItem?.login || userModel.lastUser || ""
    readonly property string whoName: whoItem?.real || who
    // sddm's stock silhouette reads as an empty dark disc here: no portrait → the initial in Cinzel instead
    readonly property string whoIcon: (whoItem?.icon ?? "").includes("/sddm/faces/") ? "" : (whoItem?.icon ?? "")
    function login() {
        if (busy) return;
        if (!who) { failed = true; shake.restart(); return; } // never hand PAM an empty name
        busy = true;
        failed = false;
        sddm.login(who, pwd.text, si);
    }
    Connections {
        target: sddm
        function onLoginFailed() { root.busy = false; root.failed = true; pwd.text = ""; shake.restart(); }
        function onLoginSucceeded() { root.busy = false; }
    }
    // the models as plain items, to read a row by index
    Repeater { id: users; model: userModel; Item { required property string name; required property string realName; required property string icon; readonly property string login: name; readonly property string real: realName } }
    Repeater { id: sessions; model: sessionModel; Item { required property string name; readonly property string label: name } }

    // ---- backdrop ----
    Image {
        anchors.fill: parent
        source: config.stringValue("background") || "background.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: root.fade(root.bg, 0.55) }
            GradientStop { position: 0.5; color: root.fade(root.bg, 0.72) }
            GradientStop { position: 1; color: root.fade(root.bg, 0.92) }
        }
    }

    // ---- crest, title, time ----
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 120
        spacing: 8
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 86; height: 86
            sourceSize: Qt.size(172, 172)
            source: "data:image/svg+xml;utf8," + encodeURIComponent(root.crestSvg)
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Diamond { anchors.verticalCenter: parent.verticalCenter; size: 9; color: root.hilite }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "WELCOME, HUNTER"; color: root.fg; font { family: root.fUi; pixelSize: 16; weight: Font.Bold; letterSpacing: 2.5 } }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "狩猟開始"; color: root.fade(root.hilite, 0.75); font { family: root.fBrush; pixelSize: 19 } }
            Diamond { anchors.verticalCenter: parent.verticalCenter; size: 9; color: root.hilite }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 6
            readonly property bool h24: config.boolValue("clock24")
            Text { text: parent.h24 ? Qt.formatTime(root.now, "hh") : String(root.now.getHours() % 12 || 12); color: root.fg; font { family: root.fTitle; pixelSize: 170 } }
            Text { text: ":"; color: root.accent; font { family: root.fTitle; pixelSize: 170 } }
            Text { text: Qt.formatTime(root.now, "mm"); color: root.fg; font { family: root.fTitle; pixelSize: 170 } }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale("en_US").toString(root.now, "dddd · d MMMM").toUpperCase()
            color: root.gold
            font { family: root.fUi; pixelSize: 16; weight: Font.Bold; letterSpacing: 2 }
        }
    }

    // ---- the hunter and the password plate ----
    Column {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 150 }
        spacing: 16

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 26
            Arrow { visible: userModel.count > 1; anchors.verticalCenter: parent.verticalCenter; glyph: "◀"; onClicked: root.ui = (root.ui + userModel.count - 1) % userModel.count }
            Item {
                width: 110; height: 110
                Rectangle { anchors.fill: parent; radius: 55; color: root.s1; border { width: 2; color: root.gold } }
                Rectangle { anchors { fill: parent; margins: 6 } radius: width / 2; color: "transparent"; border { width: 1; color: root.fade(root.gold, 0.35) } }
                Image {
                    id: face
                    anchors { fill: parent; margins: 10 }
                    source: !root.whoIcon ? "" : root.whoIcon.startsWith("file:") ? root.whoIcon : "file://" + root.whoIcon // sddm may hand a url already
                    fillMode: Image.PreserveAspectCrop
                    visible: false
                }
                Text { // no portrait: the first letter in Cinzel
                    anchors.centerIn: parent
                    visible: face.status !== Image.Ready
                    text: (root.whoName || "?").charAt(0).toUpperCase()
                    color: root.gold
                    font { family: root.fTitle; pixelSize: 48; weight: Font.Bold }
                }
                Rectangle { // the portrait, masked round
                    anchors { fill: parent; margins: 10 }
                    radius: width / 2
                    visible: face.status === Image.Ready
                    clip: true
                    color: "transparent"
                    Image { anchors.fill: parent; source: face.source; fillMode: Image.PreserveAspectCrop }
                }
            }
            Arrow { visible: userModel.count > 1; anchors.verticalCenter: parent.verticalCenter; glyph: "▶"; onClicked: root.ui = (root.ui + 1) % userModel.count }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.whoName
            color: root.fg
            font { family: root.fTitle; pixelSize: 26; weight: Font.Bold; letterSpacing: 1 }
        }

        Item {
            id: field
            anchors.horizontalCenter: parent.horizontalCenter
            width: 440; height: 60
            Plate { anchors.fill: parent; line: root.failed ? root.glow : root.fade(root.silver, 0.45); glowing: root.failed }
            TextInput {
                id: pwd
                anchors.fill: parent
                opacity: 0 // drawn as diamonds below
                echoMode: TextInput.Password
                focus: true
                onTextChanged: if (text.length) root.failed = false
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { root.login(); e.accepted = true; }
                    else if (e.key === Qt.Key_Escape) { text = ""; e.accepted = true; }
                    else if ((e.key === Qt.Key_Left || e.key === Qt.Key_Right) && !text && userModel.count > 1) {
                        root.ui = (root.ui + (e.key === Qt.Key_Right ? 1 : userModel.count - 1)) % userModel.count; e.accepted = true;
                    } else if (e.key === Qt.Key_Tab) { root.si = (root.si + 1) % Math.max(1, sessionModel.count); e.accepted = true; }
                }
            }
            Row {
                anchors.centerIn: parent
                spacing: 9
                Repeater {
                    model: Math.min(pwd.text.length, 24)
                    Diamond { anchors.verticalCenter: parent.verticalCenter; size: 12; color: root.failed ? root.glow : root.gold; opacity: root.busy ? 0.4 : 1 }
                }
            }
            Text {
                visible: !pwd.text.length
                anchors.centerIn: parent
                text: root.failed ? "wrong password · try again" : "enter password to begin the hunt"
                color: root.failed ? root.glow : root.mute
                font { family: root.fUi; pixelSize: 15 }
            }
            MouseArea { anchors.fill: parent; onClicked: pwd.forceActiveFocus() }
            SequentialAnimation {
                id: shake
                NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: -16; duration: 50 }
                NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: 13; duration: 70 }
                NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: -8; duration: 60 }
                NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: 0; duration: 60 }
            }
        }

        // sessions as chips; Tab cycles
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            Repeater {
                model: sessionModel
                Rectangle {
                    id: chip
                    required property string name
                    required property int index
                    readonly property bool on: root.si === index
                    width: lbl.implicitWidth + 30
                    height: 32
                    radius: 6
                    color: on ? root.accent : root.fade(root.s1, 0.85)
                    border { width: 1; color: root.fade(on ? root.gold : root.silver, on ? 0.7 : 0.25) }
                    Text { id: lbl; anchors.centerIn: parent; text: chip.name; color: chip.on ? root.fg : root.grey; font { family: root.fUi; pixelSize: 13; weight: Font.Bold } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.si = chip.index; pwd.forceActiveFocus(); } }
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "↵ log in    ←→ hunter    tab session"
            color: root.grey
            font { family: root.fUi; pixelSize: 12; weight: Font.Bold; letterSpacing: 1.5 }
        }
    }

    // ---- corners: host & keyboard top-right, power plates bottom-right ----
    Row {
        anchors { right: parent.right; top: parent.top; margins: 40 }
        spacing: 18
        Text { text: sddm.hostName; color: root.silver; font { family: root.fUi; pixelSize: 13; weight: Font.Bold; letterSpacing: 1.5; capitalization: Font.AllUppercase } }
        Text { text: (keyboard.layouts[keyboard.currentLayout]?.shortName ?? "").toUpperCase(); color: root.gold; font { family: root.fUi; pixelSize: 13; weight: Font.Bold } }
        Text { visible: keyboard.capsLock; text: "CAPS"; color: root.glow; font { family: root.fUi; pixelSize: 13; weight: Font.Bold } }
    }
    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 40 }
        spacing: 12
        Repeater {
            model: [["Sleep", "眠", sddm.canSuspend, () => sddm.suspend()], ["Reboot", "巡", sddm.canReboot, () => sddm.reboot()], ["Power off", "終", sddm.canPowerOff, () => sddm.powerOff()]]
            Item {
                id: pw
                required property var modelData
                visible: modelData[2]
                width: 132; height: 54
                Plate { anchors.fill: parent; line: pwm.containsMouse ? root.gold : root.fade(root.silver, 0.4); fill: pwm.containsMouse ? root.fade(root.accent, 0.9) : root.fade(root.s1, 0.9) }
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text { anchors.verticalCenter: parent.verticalCenter; text: pw.modelData[1]; color: root.fade(root.hilite, 0.85); font { family: root.fBrush; pixelSize: 18 } }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: pw.modelData[0]; color: root.fg; font { family: root.fUi; pixelSize: 14; weight: Font.Bold } }
                }
                MouseArea { id: pwm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pw.modelData[3]() }
            }
        }
    }

    // ---- pieces ----
    readonly property string crestSvg: {
        const s = "#" + hex(gold), m = "#" + hex(accent);
        let rays = "";
        for (let i = 0; i < 16; i++) {
            const a = i / 16 * 2 * Math.PI, w = i % 2 ? 0.07 : 0.11, l = i % 2 ? 38 : 45;
            const p = (ang, rad) => `${(50 + rad * Math.cos(ang)).toFixed(2)},${(50 + rad * Math.sin(ang)).toFixed(2)}`;
            rays += `<polygon fill="${s}" points="${p(a - w, 24)} ${p(a, l)} ${p(a + w, 24)}"/>`;
        }
        return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><circle cx="50" cy="50" r="48" fill="none" stroke="${s}" stroke-width="1.6" opacity="0.7"/>`
            + rays + `<circle cx="50" cy="50" r="23" fill="${s}"/><path fill="${m}" d="M50 29 A21 21 0 1 0 50 71 A27 27 0 0 1 50 29 Z" transform="rotate(-25 50 50)"/></svg>`;
    }
    readonly property string hookSvg: `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g fill="none" stroke="#${hex(gold)}" stroke-linecap="square"><path stroke-width="1.6" d="M1.5 22 V1.5 H22"/><path stroke-width="1" d="M5 14 V5 H14"/></g><rect width="5" height="5" fill="#${hex(gold)}"/></svg>`

    component Diamond: Item {
        property real size: 8
        property color color: "white"
        width: size; height: size
        Rectangle { anchors.centerIn: parent; width: parent.size / Math.SQRT2; height: width; rotation: 45; antialiasing: true; color: parent.color }
    }
    // an MH-style plate: dark translucent slab, hairline frame, brass corner hooks
    component Plate: Item {
        id: pl
        property color line: root.fade(root.silver, 0.4)
        property color fill: root.fade(root.s1, 0.9)
        property bool glowing: false
        Rectangle { visible: pl.glowing; anchors { fill: parent; margins: -6 } radius: 12; color: "transparent"; border { width: 6; color: root.fade(root.glow, 0.18) } }
        Rectangle { anchors.fill: parent; radius: 8; color: pl.fill; border { width: 1; color: pl.line } Behavior on color { ColorAnimation { duration: 150 } } }
        Repeater {
            model: 4
            Image {
                required property int index
                width: 14; height: 14
                sourceSize: Qt.size(42, 42)
                x: index % 2 ? pl.width - width - 2 : 2
                y: index < 2 ? 2 : pl.height - height - 2
                rotation: [0, 90, 270, 180][index]
                source: "data:image/svg+xml;utf8," + encodeURIComponent(root.hookSvg)
            }
        }
    }
    component Arrow: Text {
        property string glyph
        signal clicked
        text: glyph
        color: am.containsMouse ? root.hilite : root.gold
        font.pixelSize: 18
        MouseArea { id: am; anchors.fill: parent; anchors.margins: -10; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }

    // ---- test only: theme.conf `snapshot=<path>` — photograph the screen once settled, then quit (offscreen preview) ----
    Timer {
        running: !!config.stringValue("snapshot")
        interval: 2500
        onTriggered: root.grabToImage(r => { r.saveToFile(config.stringValue("snapshot")); Qt.quit(); })
    }
    Component.onCompleted: pwd.forceActiveFocus()
}
