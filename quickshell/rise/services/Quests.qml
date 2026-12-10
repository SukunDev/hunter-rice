pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// rise · sunbreak — the quest log: your to-dos as quests, and a Hunter Rank that grows from what you finish.
// Kept in ~/.local/state/rice/rise-quests.json. A cleared quest is worth 50 HRP, a finished focus session 25.
// HR n needs 100·n·(n+1)/2 points in total (100 for HR 2, 300 for HR 3, 600 for HR 4…).
Singleton {
    id: root

    readonly property var list: store.quests         // [{ id, text, made, done (ms or 0) }]
    readonly property var active: list.filter(q => !q.done)
    readonly property var cleared: list.filter(q => q.done).sort((a, b) => b.done - a.done)
    readonly property int points: store.points
    readonly property int rank: { let n = 1; while (100 * n * (n + 1) / 2 <= points) n++; return n; }
    readonly property int floor: 100 * (rank - 1) * rank / 2   // points at the start of this rank
    readonly property int ceil: 100 * rank * (rank + 1) / 2    // points for the next
    readonly property real progress: (points - floor) / Math.max(1, ceil - floor)
    signal clearedOne(var q)

    function add(text) {
        text = text.trim();
        if (!text) return;
        store.quests = [{ id: Date.now() + Math.random(), text, made: Date.now(), done: 0 }].concat(store.quests);
    }
    function clear(id) {
        const q = store.quests.find(x => x.id === id);
        if (!q || q.done) return;
        store.quests = store.quests.map(x => x.id === id ? Object.assign({}, x, { done: Date.now() }) : x);
        store.points += 50;
        clearedOne(q);
    }
    function reopen(id) {
        const q = store.quests.find(x => x.id === id);
        if (!q || !q.done) return;
        store.quests = store.quests.map(x => x.id === id ? Object.assign({}, x, { done: 0 }) : x);
        store.points = Math.max(0, store.points - 50);
    }
    function remove(id) { store.quests = store.quests.filter(x => x.id !== id); }
    function sweep() { store.quests = store.quests.filter(x => !x.done); } // forget cleared quests (points stay)

    Connections {
        target: Focus
        function onDone() { store.points += 25; }
    }

    FileView {
        path: Theme.riceState + "/rise-quests.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: Qt.callLater(writeAdapter)
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter(); }
        JsonAdapter {
            id: store
            property var quests: []
            property int points: 0
        }
    }
}
