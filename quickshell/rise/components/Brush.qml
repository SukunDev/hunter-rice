import QtQuick
import qs

// a sumi brush stroke: thick, tapered, dry-brush streaks at the tail. Drawn as SVG so it scales cleanly and takes any colour.
// variant 0 — a horizontal swipe (selection highlight, headings); 1 — an ensō ring (active workspace, seals)
Image {
    id: root
    property color color: Theme.red
    property int variant: 0
    property real seed: 0 // nudges the shape so neighbours don't look identical

    readonly property string col: "#" + Theme.hex(Qt.rgba(color.r, color.g, color.b, 1)) // opaque rgb; alpha goes to fill-opacity
    readonly property real alpha: color.a
    readonly property string stroke: `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 60" preserveAspectRatio="none">`
        + `<g fill-opacity="${alpha}"><path fill="${col}" d="M6 34 C 20 ${16 + seed} 70 12 140 13 C 220 14 300 9 372 15 C 388 17 397 24 394 31 C 391 40 380 44 360 45 `
        + `C 290 50 210 47 140 49 C 90 51 40 54 18 50 C 8 48 2 42 6 34 Z"/>`
        + `<path fill="${col}" opacity="0.55" d="M300 47 C 330 46 360 48 392 44 L 396 47 C 360 53 330 53 300 51 Z"/>`
        + `<path fill="${col}" opacity="0.45" d="M250 8 C 290 6 330 6 368 9 L 366 11 C 330 9 290 10 252 11 Z"/>`
        + `<path fill="${col}" opacity="0.35" d="M120 53 C 160 52 200 53 236 52 L 236 55 C 200 56 160 56 120 56 Z"/></g>`
        + `</svg>`
    readonly property string enso: `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><g stroke-opacity="${alpha}">`
        + `<path fill="none" stroke="${col}" stroke-width="9" stroke-linecap="round" d="M62 12 C 30 6 8 30 12 56 C 16 82 44 94 68 86 C 88 79 96 56 88 36 C 84 26 78 20 70 17"/>`
        + `<path fill="none" stroke="${col}" stroke-width="3" stroke-linecap="round" opacity="0.6" d="M60 18 C 34 14 16 34 19 56"/></g>`
        + `</svg>`

    source: "data:image/svg+xml;utf8," + encodeURIComponent(variant === 1 ? enso : stroke)
    sourceSize: Qt.size(Math.max(1, width * 2), Math.max(1, height * 2))
    fillMode: Image.Stretch
    smooth: true
    cache: true
}
