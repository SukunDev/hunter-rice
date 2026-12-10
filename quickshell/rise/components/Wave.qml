import QtQuick
import QtQuick.Shapes
import qs

// rise: a history as a flowing ink wave — a smooth Catmull-Rom line over a soft wash that fades to nothing.
// values 0…1, newest last, padded with zeros on the left to `count`. down — hangs from the top (upload under download)
Item {
    id: root

    property var values: []
    property int count: 34
    property color line: Theme.fg
    property color wash: line
    property bool down: false
    property real lineWidth: 2

    readonly property var pts: {
        const n = Math.max(2, count), v = values.slice(-n);
        while (v.length < n) v.unshift(0);
        const w = width, h = height - lineWidth;
        const P = v.map((y, i) => { const c = Math.max(0, Math.min(1, y)); return [i / (n - 1) * w, lineWidth / 2 + (down ? c : 1 - c) * h]; });
        // Catmull-Rom through the samples, 6 steps per segment
        const out = [];
        for (let i = 0; i < P.length - 1; i++) {
            const p0 = P[Math.max(0, i - 1)], p1 = P[i], p2 = P[i + 1], p3 = P[Math.min(P.length - 1, i + 2)];
            for (let s = 0; s < 6; s++) {
                const t = s / 6, t2 = t * t, t3 = t2 * t;
                const f = (a, b, c, d) => 0.5 * (2 * b + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3);
                const y = f(p0[1], p1[1], p2[1], p3[1]);
                out.push(Qt.point(f(p0[0], p1[0], p2[0], p3[0]), Math.max(lineWidth / 2, Math.min(height - lineWidth / 2, y))));
            }
        }
        out.push(Qt.point(P[P.length - 1][0], P[P.length - 1][1]));
        return out;
    }
    readonly property real edge: down ? 0 : height

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; y1: root.down ? 0 : root.height
                x2: 0; y2: root.down ? root.height : 0
                GradientStop { position: 0; color: Theme.fade(root.wash, 0.02) }
                GradientStop { position: 1; color: Theme.fade(root.wash, 0.32) }
            }
            PathPolyline { path: [Qt.point(0, root.edge)].concat(root.pts, [Qt.point(root.width, root.edge)]) }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.line
            strokeWidth: root.lineWidth
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: root.pts }
        }
    }
}
