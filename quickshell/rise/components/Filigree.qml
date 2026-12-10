import QtQuick
import qs

// rise · sunbreak: the corner hook from the Monster Hunter menus — an L-shaped bracket with a square stud and a small
// scroll curl. Placed top-left by default; rotate 90/180/270 for the other corners
Image {
    property real size: 18
    property color color: Theme.gold
    width: size
    height: size
    sourceSize: Qt.size(size * 3, size * 3)
    smooth: true
    source: "data:image/svg+xml;utf8," + encodeURIComponent((() => {
        const c = "#" + Theme.hex(Qt.rgba(color.r, color.g, color.b, 1));
        return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g fill="none" stroke="${c}" stroke-linecap="square">`
            + `<path stroke-width="1.6" d="M1.5 22 V1.5 H22"/>`
            + `<path stroke-width="1" d="M5 14 V5 H14"/>`
            + `<path stroke-width="1" d="M8 22 C8 15 10 10 15 9" opacity="0.8"/>`
            + `</g><rect x="0" y="0" width="5" height="5" fill="${c}"/>`
            + `<rect x="7" y="7" width="3" height="3" fill="${c}" transform="rotate(45 8.5 8.5)"/></svg>`;
    })())
}
