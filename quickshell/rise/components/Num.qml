import QtQuick
import qs

// rise: numerals and short words in Cinzel — Sunbreak gothic capitals.
// The frame stays tight like glyph's (negative padding trims the font's tall line box), so layouts keep their rhythm
Text {
    readonly property real lead: -0.17 * font.pixelSize
    font { family: Theme.dot; pixelSize: 44 }
    topPadding: lead
    bottomPadding: lead
    color: Theme.fg
}
