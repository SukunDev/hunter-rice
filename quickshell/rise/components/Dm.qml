import QtQuick
import qs

// rise: ink-wash mask for layer.effect: `layer.enabled: true; layer.effect: Dm { step: 6 }` — covers, weather, the orb.
// The element becomes a sumi-e wash between ink and paper with fibre grain (shaders/dots.frag). step — grain scale
ShaderEffect {
    property real step: 5
    readonly property real pitch: step // shader uniform: `step` is taken in GLSL
    property bool circle: false        // a circle with a brushed edge
    readonly property real circ: circle ? 1 : 0
    readonly property size size: Qt.size(width, height)
    property color ink: Theme.light ? Theme.fg : Theme.bg
    property color paper: Theme.light ? Theme.bg : Theme.fg
    fragmentShader: Qt.resolvedUrl("shaders/dots.frag.qsb")
}
