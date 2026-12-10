import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs
import qs.components

// rise · sunbreak — buds toast. подключились наушники Nothing / CMF (Sys.buds) — карточка снизу, как у AirPods: выезжает с пружиной, устройство светится
// силуэтом из точек Glyph и проявляется в фото, кольца заряда загораются волной. Клик — убрать, сама уходит через 6 с,
// наведение держит. Фото — buds/<имя-устройства>.png (официальный рендер с nothing.tech), нет файла — иконка
PanelWindow {
    id: root

    property string name
    readonly property string art: Quickshell.shellPath("buds/" + name.toLowerCase().replace(/[^a-z0-9]+/g, "-") + ".png")

    // ход показа: t — карточка, lit — силуэт из точек, pop — устройство встаёт на место, res — точки → фото
    property real t: 0
    property real lit: 0
    property real pop: 0
    property real res: 0
    property bool shown: false

    // на старте шелла наушники уже подключены — не показывать
    property bool armed: false
    Timer { running: true; interval: 3000; onTriggered: root.armed = true }
    Connections {
        target: Sys
        function onBudsChanged() { if (Sys.buds && root.armed) root.show(); }
    }

    function show() {
        name = Sys.buds.name;
        outA.stop();
        t = lit = pop = res = 0;
        shown = true;
        inA.restart();
    }
    function hide() {
        if (!shown) return;
        shown = false;
        inA.stop();
        outA.restart();
    }

    ParallelAnimation {
        id: inA
        NumberAnimation { target: root; property: "t"; to: 1; duration: 600; easing.type: Easing.OutBack; easing.overshoot: 1 }
        SequentialAnimation {
            PauseAnimation { duration: 150 }
            ParallelAnimation {
                NumberAnimation { target: root; property: "lit"; to: 1; duration: 300 }
                NumberAnimation { target: root; property: "pop"; to: 1; duration: 750; easing.type: Easing.OutBack }
            }
        }
        SequentialAnimation {
            PauseAnimation { duration: 800 }
            NumberAnimation { target: root; property: "res"; to: 1; duration: 700; easing.type: Easing.InOutSine }
        }
    }
    NumberAnimation { id: outA; target: root; property: "t"; to: 0; duration: 380; easing.type: Easing.InCubic }
    Timer { interval: 6000; running: root.shown && !hov.hovered; onTriggered: root.hide() }

    // лёгкое покачивание, пока видно
    property real bob: 0
    SequentialAnimation on bob {
        running: root.visible
        loops: Animation.Infinite
        NumberAnimation { from: 0; to: 1; duration: 1600; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1; to: 0; duration: 1600; easing.type: Easing.InOutSine }
    }

    visible: t > 0
    anchors.bottom: true
    implicitWidth: Math.ceil(460 * Theme.s)
    implicitHeight: Math.ceil(520 * Theme.s)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region { item: card }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rise-buds"

    Stage {
        // rise · sunbreak: a small Elgado plate — brass rim, crest in the top edge, the device rising out of a faint ensō,
        // ice-blue charge rings (crimson when low)
        Panel {
            id: card
            x: 20
            // the window has 40 spare at the top for the spring's overshoot (and the crest); t = 0 — the card is fully below the edge
            y: 40 + (1 - root.t) * 480
            width: 420
            height: 456
            padding: 0
            crest: true
            opacity: Math.min(1, root.t * 1.5)

            HoverHandler { id: hov }
            TapHandler { onTapped: root.hide() }

            Title { x: 40; width: parent.width - 80; y: 34; text: "connected"; kanji: "絆"; px: 11 }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 60
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                y: 60
                text: root.name
                font { family: Theme.dot; pixelSize: 21; weight: Font.Bold; letterSpacing: 0.5 }
                color: Theme.fg
            }

            Item {
                id: hero
                y: 92
                width: parent.width
                height: 222

                Orb { anchors.centerIn: parent; scale: 280 / 1100 }

                Item {
                    id: dev
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -6 * root.bob
                    width: 190
                    height: 210
                    scale: 0.7 + 0.3 * root.pop
                    rotation: -10 * (1 - root.pop)

                    // silhouette: lit dots (dark in the light theme), fading out as the photo develops
                    Item {
                        anchors.fill: parent
                        visible: photo.status === Image.Ready && opacity > 0
                        opacity: root.lit * (1 - root.res)
                        layer.enabled: visible
                        layer.effect: Dm { step: 6 }
                        Image {
                            anchors.fill: parent
                            source: photo.source
                            fillMode: Image.PreserveAspectFit
                            mipmap: true
                            layer.enabled: true
                            layer.effect: MultiEffect { brightness: Theme.light ? -1 : 1 }
                        }
                    }
                    Image {
                        id: photo
                        anchors.fill: parent
                        source: root.name ? root.art : ""
                        fillMode: Image.PreserveAspectFit
                        mipmap: true
                        opacity: root.res
                    }
                    Icon {
                        anchors.centerIn: parent
                        visible: photo.status === Image.Error
                        text: "\u{F02CB}"
                        font.pixelSize: 120
                        color: Theme.silver
                        opacity: root.lit
                    }
                }
            }

            // charge: left, right, case (case only while the buds are in it). Until ear answers — empty
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 322
                spacing: 30
                Repeater {
                    model: ["l", "r", "case"].filter(k => Sys.ear?.[k] !== undefined)
                    Column {
                        id: bat
                        required property string modelData
                        readonly property real v: Sys.ear?.[modelData] ?? 0
                        // each ring has its own wave: from zero to the charge, the numbers count along
                        property real k: 0
                        NumberAnimation on k { from: 0; to: 1; duration: 900; easing.type: Easing.OutCubic }
                        spacing: 8
                        Item {
                            width: 84
                            height: 84
                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: Theme.fade(Theme.bg, 0.5)
                                border { width: 1; color: Theme.fade(Theme.gold, 0.3) }
                            }
                            Ring {
                                anchors { fill: parent; margins: 4 }
                                dot: 5
                                f: bat.v / 100 * bat.k
                                on: bat.v < 15 ? Theme.accent : Theme.teal
                                off: Theme.fade(Theme.gold, 0.15)
                            }
                            Num { anchors.centerIn: parent; text: Math.round(bat.v * bat.k); font.pixelSize: 26; font.weight: Font.DemiBold }
                        }
                        Lb { anchors.horizontalCenter: parent.horizontalCenter; text: ({ l: "left", r: "right", case: "case" })[bat.modelData]; px: 10; color: Theme.gold }
                    }
                }
            }
        }
    }
}
