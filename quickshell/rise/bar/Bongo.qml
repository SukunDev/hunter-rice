import QtQuick
import Quickshell.Io
import qs

// bongo-кот вместо RunCat: на каждое нажатие стучит лапой — левая половина клавиатуры левой лапой, правая правой.
// Картинки — спрайты с bongo.cat (github.com/Externalizable/bongo.cat), слоями: кот, рот, лапы вверх/вниз;
// -w с белой линией для тёмной темы, -b с чёрной для светлой. Клавиши читает keys.py из /dev/input, пока кот в трее
Item {
    id: root
    width: 54
    height: 34

    readonly property string tone: Theme.light ? "b" : "w"
    property bool leftDown: false
    property bool rightDown: false

    // лапа внизу, пока на её половине зажата клавиша; поднимается на отпускание, но не раньше чем через 70 мс
    // после удара — иначе быстрый тап не видно
    property real leftAt: 0
    property real rightAt: 0
    function key(msg) {
        const left = msg[0] === "l", down = msg[1] === "1", t = left ? lt : rt;
        if (down) {
            t.stop();
            if (left) { leftDown = true; leftAt = Date.now(); } else { rightDown = true; rightAt = Date.now(); }
        } else {
            t.interval = Math.max(1, 70 - (Date.now() - (left ? leftAt : rightAt)));
            t.restart();
        }
    }
    Timer { id: lt; onTriggered: root.leftDown = false }
    Timer { id: rt; onTriggered: root.rightDown = false }

    // упал или убит (например, после правки keys.py) — через 2 с снова
    Process {
        id: keys
        running: true
        command: ["python3", "-u", Qt.resolvedUrl("keys.py").toString().replace("file://", "")]
        stdout: SplitParser { onRead: line => root.key(line.trim()) }
        onRunningChanged: if (!running) { root.leftDown = false; root.rightDown = false; again.start(); }
    }
    Timer { id: again; interval: 2000; onTriggered: keys.running = true }

    // спрайты отражены (-flop) и сделаны ровно 54×34 — показываются 1:1, без масштабирования, иначе мыло
    Repeater {
        model: ["cat", "mouth", root.leftDown ? "left-down" : "left-up", root.rightDown ? "right-down" : "right-up"]
        Image {
            required property string modelData
            source: `bongo/${modelData}-${root.tone}.png`
            width: 54
            height: 34
            sourceSize: Qt.size(54, 34)
            smooth: false
        }
    }
}
