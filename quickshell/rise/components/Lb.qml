import QtQuick
import qs

// rise: label — soft rounded caps (Zen Maru Gothic), gently tracked, grey. Size is px (tracking follows it)
Text {
    property real px: 12
    font { family: Theme.mono; pixelSize: px; weight: Font.Bold; letterSpacing: px * 0.08; capitalization: Font.AllUppercase }
    color: Theme.grey
}
