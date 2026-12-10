import QtQuick
import qs

// rise · sunbreak: the house panel, after the Monster Hunter menus — a dark translucent slab with softly rounded corners,
// a thin pale frame and a fainter inner frame, brass corner hooks, and (optionally) the crest set into the top edge.
// Content goes in `content`
Item {
    id: root
    property real radius: Theme.corner(8) // Options → WINDOWS → panels scales it (0 square … 100 as drawn)
    property color fill: Theme.light ? Theme.s1 : Qt.rgba(0.07, 0.07, 0.085, 0.86) // neutral charcoal, as in the MH menus; Hyprland blurs behind it
    property bool crest: false
    property bool ornate: true
    property real padding: 24
    property real glowing: 0 // 0…1: a qurio aura, for the focused / urgent panel
    property string tab: ""      // a title tab set into the top edge: "◆ TAB 漢字 ◆" (replaces the crest when set)
    property string tabKanji: ""
    default property alias content: holder.data

    Rectangle { // aura
        visible: root.glowing > 0
        anchors { fill: parent; margins: -8 }
        radius: root.radius + 8
        color: "transparent"
        border { width: 8; color: Theme.fade(Theme.glow, 0.1 * root.glowing) }
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(root.fill, Theme.light ? 1.0 : 1.12) }
            GradientStop { position: 1; color: root.fill }
        }
        border { width: 1; color: Theme.fade(Theme.silver, 0.38) }
    }
    Rectangle {
        visible: root.ornate
        anchors { fill: parent; margins: 4 }
        radius: Math.max(0, root.radius - 3)
        color: "transparent"
        border { width: 1; color: Theme.fade(Theme.silver, 0.12) }
    }
    Repeater {
        model: root.ornate ? 4 : 0
        Filigree {
            required property int index
            size: 18
            x: index % 2 ? root.width - width - 2 : 2
            y: index < 2 ? 2 : root.height - height - 2
            rotation: [0, 90, 270, 180][index]
            opacity: 0.9
        }
    }
    Item { // the title tab, as on Hunter Status
        visible: !!root.tab
        z: 5
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.top }
        width: tabRow.implicitWidth + 64
        height: 36
        Rectangle {
            anchors.fill: parent
            radius: 6
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(Theme.s1, Theme.light ? 1 : 1.35) }
                GradientStop { position: 1; color: Theme.s1 }
            }
            border { width: 1; color: Theme.fade(Theme.gold, 0.6) }
        }
        Row {
            id: tabRow
            anchors.centerIn: parent
            spacing: 10
            Diamond { anchors.verticalCenter: parent.verticalCenter; size: 8; color: Theme.hilite }
            Text { anchors.verticalCenter: parent.verticalCenter; text: root.tab.toUpperCase(); color: Theme.fg; font { family: Theme.dot; pixelSize: 15; weight: Font.Bold; letterSpacing: 3 } }
            Text { visible: !!root.tabKanji; anchors.verticalCenter: parent.verticalCenter; text: root.tabKanji; color: Theme.fade(Theme.hilite, 0.75); font { family: Theme.brush; pixelSize: 16 } }
            Diamond { anchors.verticalCenter: parent.verticalCenter; size: 8; color: Theme.hilite }
        }
    }
    Item {
        visible: root.crest && !root.tab
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.top }
        width: 42; height: 42
        Rectangle { anchors.fill: parent; radius: 21; color: Theme.s1; border { width: 1; color: Theme.fade(Theme.gold, 0.6) } }
        Crest { anchors.centerIn: parent; size: 32 }
    }
    Item {
        id: holder
        anchors { fill: parent; margins: root.padding }
    }
}
