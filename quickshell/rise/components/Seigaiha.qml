import QtQuick
import qs

// rise: seigaiha (青海波, "blue ocean waves") as a faint tiled pattern — the backdrop where glyph had a dot grid.
// r — wave radius px; line — stroke colour; bg — the colour each wave is filled with (must match what's behind)
Image {
    property real r: 20
    property color line: Theme.s2
    property color bg: Theme.bg
    fillMode: Image.Tile
    opacity: 0.85
    source: "data:image/svg+xml," + encodeURIComponent((() => {
        const b = "#" + Theme.hex(bg), l = "#" + Theme.hex(line), w = Math.max(0.6, r / 16);
        const wave = (x, y) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${b}"/>` + [0.95, 0.7, 0.45, 0.2].map(k => `<circle cx="${x}" cy="${y}" r="${r * k}" fill="none" stroke="${l}" stroke-width="${w}"/>`).join("");
        const pts = [[0, 0], [2, 0], [4, 0], [1, 1], [3, 1], [0, 2], [2, 2], [4, 2]];
        return `<svg xmlns="http://www.w3.org/2000/svg" width="${4 * r}" height="${2 * r}">` + pts.map(([x, y]) => wave(x * r, y * r)).join("") + `</svg>`;
    })())
}
