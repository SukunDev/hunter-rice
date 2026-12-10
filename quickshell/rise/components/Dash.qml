import QtQuick
import qs

// rise · sunbreak: the dashed rule that separates rows in the Monster Hunter menus
Image {
    property color color: Theme.fade(Theme.fg, 0.22)
    height: 2
    fillMode: Image.TileHorizontally
    source: "data:image/svg+xml;utf8," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="8" height="2"><rect width="5" height="1" y="0.5" fill="#${Theme.hex(Qt.rgba(color.r, color.g, color.b, 1))}" fill-opacity="${color.a}"/></svg>`)
}
