import QtQuick
import qs

// rise · sunbreak — a section card, as in Hunter Status: a faint slab with a hairline frame, a "◆ Title · kanji" heading
// over a dashed rule, and the content below it (default property, laid out inside `body`, `padding` from the edges).
// title "" — no heading (content starts at the top)
Item {
    id: root
    property string title
    property string kanji: ""
    property real padding: 16
    property real px: 11
    property bool framed: true
    default property alias content: body.data
    readonly property real headH: title ? 30 : 0
    implicitHeight: body.childrenRect.height + headH + 2 * padding

    Rectangle {
        visible: root.framed
        anchors.fill: parent
        radius: 6
        color: Theme.light ? Theme.fade(Theme.s2, 0.7) : Qt.rgba(1, 1, 1, 0.025)
        border { width: 1; color: Theme.fade(Theme.silver, 0.14) }
    }
    Title {
        visible: !!root.title
        x: root.padding; y: root.padding - 2
        width: parent.width - 2 * root.padding
        text: root.title
        kanji: root.kanji
        px: root.px
    }
    Item {
        id: body
        x: root.padding
        y: root.padding + root.headH
        width: parent.width - 2 * root.padding
        height: Math.max(0, parent.height - y - root.padding)
    }
}
