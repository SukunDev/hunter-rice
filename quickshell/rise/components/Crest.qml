import QtQuick
import qs

// rise · sunbreak: the emblem — a rayed sun eclipsed by a crimson crescent, inside a thin ring. Decoration and the
// launcher mark. sun/moon colours default to brass and crimson
Image {
    id: root
    property real size: 40
    property color sun: Theme.gold
    property color moon: Theme.accent
    property color ring: Theme.gold
    width: size
    height: size
    sourceSize: Qt.size(size * 2, size * 2)
    smooth: true
    readonly property string svg: {
        const s = "#" + Theme.hex(sun), m = "#" + Theme.hex(moon), r = "#" + Theme.hex(ring);
        let rays = "";
        for (let i = 0; i < 16; i++) {
            const a = i / 16 * 2 * Math.PI, w = i % 2 ? 0.07 : 0.11, l = i % 2 ? 38 : 45;
            const p = (ang, rad) => `${(50 + rad * Math.cos(ang)).toFixed(2)},${(50 + rad * Math.sin(ang)).toFixed(2)}`;
            rays += `<polygon fill="${s}" points="${p(a - w, 24)} ${p(a, l)} ${p(a + w, 24)}"/>`;
        }
        return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">`
            + `<circle cx="50" cy="50" r="48" fill="none" stroke="${r}" stroke-width="1.6" opacity="0.7"/>`
            + rays + `<circle cx="50" cy="50" r="23" fill="${s}"/>`
            + `<path fill="${m}" d="M50 29 A21 21 0 1 0 50 71 A27 27 0 0 1 50 29 Z" transform="rotate(-25 50 50)"/>`
            + `</svg>`;
    }
    source: "data:image/svg+xml;utf8," + encodeURIComponent(svg)
}
