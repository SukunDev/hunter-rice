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
            tab: "Charm Pouch"
            tabKanji: "護符"
            MouseArea { anchors.fill: parent }

            Rectangle {
                id: search
                x: 28
                y: 34 // clear of the title tab
                width: parent.width - 56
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
                            Lb { id: chip; anchors.centerIn: parent; text: parent.modelData; px: 11; color: root.tab === parent.index ? Theme.accentText : Theme.grey }
                            TapHandler { onTapped: { root.tab = parent.index; input.forceActiveFocus(); } }
                        }
                    }
                }
            }

            // what the section holds (was the pouch's subtitle)
            Row {
                id: head
                x: 30
                y: search.y + search.height + 10
                height: 14
                spacing: 8
                Diamond { anchors.verticalCenter: parent.verticalCenter; size: 6; color: Theme.hilite }
                Lb { anchors.verticalCenter: parent.verticalCenter; text: ["kaomoji — faces of the village", "emoji — trinkets and talismans", "symbols — runes of the smithy"][root.tab]; px: 10; color: Theme.gold }
            }

            // по сетке на вкладку, живут все три: Tab только прячет — пересборка плиток стоила кадры. Без запроса у всех
            // полный список и от tab модели не зависят; поиск фильтрует только видимую
            Card {
                id: grid
                implicitHeight: 0 // sized by its anchors
                anchors { left: parent.left; leftMargin: 24; top: head.bottom; topMargin: 14; bottom: parent.bottom; bottomMargin: 24 }
                width: 652
                title: `${root.tabs[root.tab]} · ${root.view.length}`
                kanji: "袋"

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
            Card {
                id: card
                implicitHeight: 0 // sized by its anchors
                anchors { left: grid.right; leftMargin: 14; right: parent.right; rightMargin: 24; top: grid.top; bottom: grid.bottom }
                padding: 20
                title: root.cur ? `charm · ${root.sel + 1} of ${root.view.length}` : "charm"
                kanji: ["顔", "絵", "印"][root.tab]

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
                    anchors { left: parent.left; right: parent.right; top: parent.top; bottom: rule.top; margins: 20 }
                    text: root.cur?.[0] ?? ""
                    textFormat: Text.PlainText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    fontSizeMode: Text.Fit
                    minimumPixelSize: 8
                    font { family: Theme.ui; pixelSize: 140 }
                    color: Theme.fg
                }
                Dash { id: rule; visible: !!root.cur; anchors { left: parent.left; right: parent.right; bottom: keys.top; bottomMargin: 10 } }
                // an Anomaly-Research row: "◆ Name ........ U+1F600"
                Item {
                    id: keys
                    visible: !!root.cur
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 18
                    Diamond { id: kd; anchors.verticalCenter: parent.verticalCenter; size: 6; color: Theme.fg }
                    Text {
                        anchors { left: kd.right; leftMargin: 8; right: code.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        elide: Text.ElideRight
                        text: root.cur?.[1] ?? ""
                        color: Theme.fg
                        font { family: Theme.ui; pixelSize: 13; weight: Font.Bold; capitalization: Font.Capitalize }
                    }
                    Text {
                        id: code
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        text: root.cur ? [...root.cur[0]].length === 1 ? "U+" + root.cur[0].codePointAt(0).toString(16).toUpperCase() : `${[...root.cur[0]].length} glyphs` : ""
                        color: Theme.hilite
                        font { family: Theme.ui; pixelSize: 13; weight: Font.Bold }
                    }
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
