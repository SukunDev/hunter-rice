import QtQuick
import qs

// rise: instead of glyph's halftone orb — a huge, faint ensō that breathes and turns very slowly (phase, s)
Item {
    id: root
    property real phase: 0

    width: 1100
    height: 1100
    opacity: 0.10 + 0.04 * Math.sin(phase * 2 * Math.PI / 8)

    Brush {
        anchors.centerIn: parent
        width: 900; height: 900
        variant: 1
        color: Theme.fg
        rotation: root.phase * 2
    }
    Brush {
        anchors.centerIn: parent
        width: 620; height: 620
        variant: 1
        color: Theme.accent
        opacity: 0.6
        rotation: 140 - root.phase * 3
    }
}
