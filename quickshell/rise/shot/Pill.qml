import QtQuick
import qs

// rise · sunbreak: a small Elgado plate over the frame — midnight lacquer, a brass rim and a fainter inner rim, fully
// rounded; content sits side by side in the middle. Clicks on it don't fall through to the frame below
Rectangle {
    id: pill
    default property alias content: row.data
    property alias spacing: row.spacing
    property real pad: 10

    width: row.width + pad * 2
    height: 56
    radius: height / 2
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.lighter(Theme.s1, Theme.light ? 1.0 : 1.2) }
        GradientStop { position: 1; color: Theme.s1 }
    }
    border { width: 1; color: Theme.fade(Theme.gold, 0.45) }

    Rectangle {
        anchors { fill: parent; margins: 4 }
        radius: height / 2
        color: "transparent"
        border { width: 1; color: Theme.fade(Theme.gold, 0.14) }
    }
    MouseArea { anchors.fill: parent }
    Row { id: row; anchors.centerIn: parent }
}
