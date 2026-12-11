import QtQuick
import Quickshell

// rise: a popup built on first use and dropped after it has sat closed for `keep` ms, so the ones you rarely open don't
// hold memory. call("open"), call("toggle")… build it first, then call the popup's own function. The popup counts as in
// use while `busy` (if it declares one: several windows, work after closing) or else while its window is visible.
// Its signals: Connections { target: lazy.item }
Scope {
    id: root

    required property Component component
    property int keep: 60000
    readonly property alias item: loader.item
    readonly property bool busy: loader.item ? (loader.item.busy ?? loader.item.visible) : false

    // plain JS on purpose: `item?.[fn](...args)` crashes Qt 6.12's QML compiler
    function call(fn) {
        loader.active = true; // builds synchronously
        const it = loader.item;
        if (it) it[fn]();
        if (!busy) drop.restart(); // a call that left it closed (close on a fresh one) — drop it all the same
    }

    onBusyChanged: busy ? drop.stop() : drop.restart()
    LazyLoader { id: loader; component: root.component }
    Timer { id: drop; interval: root.keep; onTriggered: loader.active = false }
}
