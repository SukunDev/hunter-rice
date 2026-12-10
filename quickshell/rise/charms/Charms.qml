import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import "charms.js" as Data

// чары: каомодзи, эмодзи и символы. Панель из семьи буфера: поиск-пилюля, вкладки чипами (Tab),
// слева сетка плиток, справа выбранное крупно. rise · sunbreak: the Charm Pouch — plaques with brass rims, the chosen one crimson. ⏎ — в буфер, вставляешь сам Ctrl+V
PanelWindow {
    id: root

    readonly property var tabs: ["kaomoji", "emoji", "symbols"]
    readonly property var cols: [2, 8, 8]
    property int tab: 0
    property int sel: 0
    // ё → е: в словах CLDR «черный», а пишут и так и так
    readonly property string query: input.text.toLowerCase().replace(/ё/g, "е")

    readonly property var lists: [Data.KAOMOJI, Data.EMOJI, Data.SYMBOLS]
    // слова в charms.js уже строчные — без toLowerCase и деструктуризации: по 1900 эмодзи это кадр на каждую букву.
    // Сам символ («Ω», «Ψ») — строчными, но только если слова не совпали
    readonly property var view: query ? lists[tab].filter(e => e[1].includes(query) || e[0].toLowerCase().includes(query)) : lists[tab]
    readonly property var cur: view[sel] ?? null

    property bool shown: false
    property real t: shown ? 1 : 0
    Behavior on t { NumberAnimation { duration: Theme.t; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.glide } }

    function open() {
        input.text = "";
        sel = 0;
        shown = true;
    }
    function close() { shown = false; }
    function toggle() { shown ? close() : open(); }
    function go(i) { if (view.length) sel = Math.max(0, Math.min(i, view.length - 1)); }

    function fire() {
        if (!cur) return;
        Quickshell.execDetached(["wl-copy", "--", cur[0]]);
        close();
    }

    onQueryChanged: sel = 0
    onTabChanged: { sel = 0; grids.itemAt(tab)?.positionViewAtBeginning(); }
    onSelChanged: grids.itemAt(tab)?.positionViewAtIndex(sel, GridView.Contain)
    onVisibleChanged: if (visible) input.forceActiveFocus()

    visible: t > 0
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "rise-charms"

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        opacity: root.t
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Stage {
        id: stage

        Panel {
            id: panel
            x: (stage.width - width) / 2
            y: 130 + 24 * (1 - root.t)
            width: 1120
            height: Math.min(stage.height - 240, 800)
            opacity: root.t
            padding: 0
            crest: true
            MouseArea { anchors.fill: parent }

            // rise · sunbreak: the Charm Pouch header — a crimson brush stroke under 護符 (decoration), the English title beside it
            Item {
                id: board
                x: 34; y: 34
                width: parent.width - 68
                height: 56
                Brush { x: -6; width: 128; height: 50; anchors.verticalCenter: parent.verticalCenter; color: Theme.accent; seed: 7 }
                Text { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "護符"; color: Theme.fg; font { family: Theme.brush; pixelSize: 32 } }
                Column {
                    x: 140
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text { text: "Charm Pouch"; color: Theme.fg; font { family: Theme.dot; pixelSize: 24; weight: Font.Bold } }
                    Lb { text: ["kaomoji — faces of the village", "emoji — trinkets and talismans", "symbols — runes of the smithy"][root.tab]; px: 10; color: Theme.gold }
                }
            }

            Rectangle {
                id: search
                x: 34
                y: board.y + board.height + 18
                width: parent.width - 68
                height: 66
                radius: 33
                color: Theme.s2
                border { width: 1; color: Theme.fade(Theme.gold, input.activeFocus ? 0.55 : 0.25) }
                Behavior on border.color { ColorAnimation { duration: 200 } }

                Icon { id: lens; x: 24; anchors.verticalCenter: parent.verticalCenter; text: "\u{F0349}"; color: Theme.grey; font.pixelSize: 22 }
                TextInput {
                    id: input
                    focus: true
                    anchors { left: lens.right; leftMargin: 16; right: chips.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    font { family: Theme.ui; pixelSize: 22 }
                    color: Theme.fg
                    selectionColor: Theme.s3
                    clip: true
                    cursorDelegate: Rectangle {
                        width: 2
                        color: Theme.accent
                        Timer { running: input.activeFocus; interval: 500; repeat: true; onTriggered: parent.opacity = 1 - parent.opacity }
                    }
                    Text {
                        visible: !input.text
                        x: 6
                        text: "Search charms"
                        font: input.font
                        color: Theme.mute
                    }
                    // ponytail: ←→ ходят по сетке, а не по тексту — запросы тут в одно слово
                    Keys.onPressed: e => {
                        const n = root.cols[root.tab];
                        if (e.key === Qt.Key_Escape) root.close();
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.fire();
                        else if (e.key === Qt.Key_Tab) root.tab = (root.tab + 1) % 3;
                        else if (e.key === Qt.Key_Backtab) root.tab = (root.tab + 2) % 3;
                        else if (e.key === Qt.Key_Left) root.go(root.sel - 1);
                        else if (e.key === Qt.Key_Right) root.go(root.sel + 1);
                        else if (e.key === Qt.Key_Up) root.go(root.sel - n);
                        else if (e.key === Qt.Key_Down) root.go(root.sel + n);
                        else return;
                        e.accepted = true;
                    }
                }
                Row {
                    id: chips
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Repeater {
                        model: root.tabs
                        Rectangle {
                            required property string modelData
                            required property int index
                            width: chip.width + 32
                            height: chip.height + 20
                            radius: height / 2
                            color: root.tab === index ? Theme.accent : "transparent"
                            border { width: 1; color: root.tab === index ? Theme.fade(Theme.gold, 0.5) : "transparent" }
                            Behavior on color { ColorAnimation { duration: 160 } }
                            Lb { id: chip; anchors.centerIn: parent; text: parent.modelData; px: 11; color: root.tab === parent.index ? Theme.fg : Theme.grey }
                            TapHandler { onTapped: { root.tab = parent.index; input.forceActiveFocus(); } }
                        }
                    }
                }
            }

            Row {
                id: head
                x: 42
                y: search.y + search.height + 22
                spacing: 12
                Diamond { anchors.verticalCenter: hlab.verticalCenter; size: 7; color: Theme.gold }
                Num { anchors.baseline: hlab.baseline; text: root.view.length; font.pixelSize: 30; color: Theme.silver }
                Lb { id: hlab; text: root.tabs[root.tab] }
            }

            // по сетке на вкладку, живут все три: Tab только прячет — пересборка плиток стоила кадры. Без запроса у всех
            // полный список и от tab модели не зависят; поиск фильтрует только видимую
            Item {
                id: grid
                anchors { left: parent.left; leftMargin: 34; top: head.bottom; topMargin: 14; bottom: parent.bottom; bottomMargin: 34 }
                width: 620

                Repeater {
                    id: grids
                    model: 3

                    GridView {
                        id: g
                        required property int index
                        anchors.fill: parent
                        visible: root.tab === index
                        clip: true
                        cellWidth: width / root.cols[index]
                        cellHeight: index === 0 ? 76 : cellWidth
                        model: root.query && root.tab === index ? root.view : root.lists[index]
                        boundsBehavior: Flickable.StopAtBounds
                        delegate: Item {
                            id: d
                            required property var modelData
                            required property int index
                            readonly property bool on: root.sel === index
                            width: g.cellWidth
                            height: g.cellHeight

                            Rectangle { // chosen: a soft crimson aura around the plaque
                                visible: d.on
                                anchors { fill: plaque; margins: -3 }
                                radius: plaque.radius + 3
                                color: "transparent"
                                border { width: 3; color: Theme.fade(Theme.glow, 0.22) }
                            }
                            Rectangle {
                                id: plaque
                                anchors { fill: parent; margins: 5 }
                                radius: Math.min(width, height) * 0.32
                                color: Theme.s2
                                border { width: 1; color: Theme.fade(Theme.gold, d.on ? 0.85 : hov.hovered ? 0.4 : 0.16) }
                                Rectangle { // chosen: a crimson wash
                                    anchors { fill: parent; margins: 1 }
                                    radius: parent.radius
                                    opacity: d.on ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: 160 } }
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: Theme.accent }
                                        GradientStop { position: 1; color: Qt.darker(Theme.accent, 1.5) }
                                    }
                                }
                                // Fit — лишние раскладки на каждой плитке; нужен длинным каомодзи и ZWJ-эмодзи: шрифт постарше
                                // не склеит последовательность, и она развалится на 2–4 глифа шире клетки
                                Text {
                                    anchors { fill: parent; margins: 8 }
                                    text: d.modelData[0]
                                    textFormat: Text.PlainText
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    fontSizeMode: g.index === 0 || d.modelData[0].includes("\u200d") ? Text.Fit : Text.FixedSize
                                    minimumPixelSize: 6
                                    font { family: Theme.ui; pixelSize: g.index === 0 ? 20 : 30 }
                                    color: Theme.fg
                                }
                            }
                            // клик — выбрать, по выбранной — скопировать
                            TapHandler { onTapped: d.on ? root.fire() : root.sel = d.index }
                            HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                        }
                    }
                }
            }

            // выбранное крупно
            Rectangle {
                id: card
                anchors { left: grid.right; leftMargin: 24; right: parent.right; rightMargin: 34; top: head.top; bottom: parent.bottom; bottomMargin: 34 }
                radius: 30
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.lighter(Theme.s2, Theme.light ? 1.0 : 1.12) }
                    GradientStop { position: 1; color: Theme.s2 }
                }
                border { width: 1; color: Theme.fade(Theme.gold, 0.22) }
                Rectangle { // inner hairline, like the house panel
                    anchors { fill: parent; margins: 5 }
                    radius: 25
                    color: "transparent"
                    border { width: 1; color: Theme.fade(Theme.gold, 0.08) }
                }

                Title {
                    id: kindLb
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 30; topMargin: 26 }
                    text: root.tabs[root.tab]
                    kanji: ["顔", "絵", "印"][root.tab]
                    px: 12
                }
                Lb {
                    id: meta
                    anchors { horizontalCenter: parent.horizontalCenter; top: kindLb.bottom; topMargin: 10 }
                    text: root.cur ? `${root.sel + 1} of ${root.view.length}` : ""
                    px: 10
                    color: Theme.silver
                }
                Rectangle { // a faint crimson halo behind the chosen charm
                    visible: !!root.cur
                    anchors.centerIn: big
                    width: Math.min(big.width, big.height) * 0.8
                    height: width
                    radius: width / 2
                    color: Theme.fade(Theme.accent, 0.08)
                    border { width: 1; color: Theme.fade(Theme.gold, 0.18) }
                }
                Text {
                    id: big
                    anchors { left: parent.left; right: parent.right; top: meta.bottom; bottom: keys.top; margins: 30 }
                    text: root.cur?.[0] ?? ""
                    textFormat: Text.PlainText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    fontSizeMode: Text.Fit
                    minimumPixelSize: 8
                    font { family: Theme.ui; pixelSize: 140 }
                    color: Theme.fg
                }
                Lb {
                    id: keys
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 30 }
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: root.cur?.[1] ?? ""
                    color: Theme.gold
                }
                Lb { anchors.centerIn: parent; visible: !root.cur; text: "no matches" }
            }

            Row {
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 28 }
                spacing: 34
                Repeater {
                    model: ["←↑↓→ select", "↵ copy", "tab section", "esc close"]
                    Lb { required property string modelData; text: modelData; px: 11; color: Theme.fade(Theme.gold, 0.75) }
                }
            }
        }
    }
}
