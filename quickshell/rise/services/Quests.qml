pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "due.js" as Due

// rise · sunbreak — the quest log: your to-dos as quests, and a Hunter Rank that grows from what you finish.
// Kept in ~/.local/state/rice/rise-quests.json. A cleared quest is worth 50 HRP, a finished focus session 25.
// A quest may have a day or an hour (due) and may repeat (every); services/due.js knows the dates. When it is due, a
// notification says so, once. Clearing a repeating one leaves it among the cleared and posts the next.
// HR n needs 100·n·(n+1)/2 points in total (100 for HR 2, 300 for HR 3, 600 for HR 4…).
Singleton {
    id: root

    readonly property var list: store.quests         // [{ id, text, made, done (ms or 0), due, timed, every, dom, told }]
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property real now: clock.date.getTime()
    readonly property var active: Due.order(list.filter(q => !q.done), now)
    readonly property int pressing: active.filter(q => q.due && q.due < Due.plus(Due.midnight(now), 1)).length // due today or late
    function label(q) { return Due.label(q, now); }
    function late(q) { return Due.late(q, now); }
    function on(day) { return active.filter(q => Due.on(q, day.getTime())); } // the quests of a day, repeating ones too
    function parse(text, def) { return Due.parse(text, Date.now(), def); }
    readonly property var cleared: list.filter(q => q.done).sort((a, b) => b.done - a.done)
    readonly property int points: store.points
    readonly property int rank: { let n = 1; while (100 * n * (n + 1) / 2 <= points) n++; return n; }
    readonly property int floor: 100 * (rank - 1) * rank / 2   // points at the start of this rank
    readonly property int ceil: 100 * rank * (rank + 1) / 2    // points for the next
    readonly property real progress: (points - floor) / Math.max(1, ceil - floor)
    signal clearedOne(var q)

    // text may carry its own dates (@tomorrow @18:00 @weekly); def { due, every } — for what it leaves open
    function add(text, def) {
        const p = parse(text, def);
        if (!p.text) return false;
        store.quests = [Object.assign({ id: Date.now() + Math.random(), made: Date.now(), done: 0, told: 0 }, p)].concat(store.quests);
        return true;
    }
    function move(id, due) { store.quests = store.quests.map(x => x.id === id ? Object.assign({}, x, { due, timed: false, told: 0, dom: x.every === "month" && due ? new Date(due).getDate() : x.dom ?? 0 }) : x); }
    property var last: ({ text: "", at: 0 }) // a double click must not clear the next round as well
    function clear(id) {
        const q = store.quests.find(x => x.id === id);
        if (!q || q.done) return;
        const t = Date.now();
        if (q.every && last.text === q.text && t - last.at < 1500) return;
        last = { text: q.text, at: t };
        const again = q.every ? Object.assign({}, q, { id: t + Math.random(), made: t, due: Due.next(q, t), told: 0 }) : null;
        store.quests = (again ? [again] : []).concat(store.quests.map(x => x.id === id ? Object.assign({}, x, { done: t, next: again?.id ?? 0 }) : x));
        // repeating quests would fill the file: the last 100 cleared stay
        if (cleared.length > 100) { const old = cleared.slice(100).map(x => x.id); store.quests = store.quests.filter(x => !old.includes(x.id)); }
        store.points += 50;
        clearedOne(q);
    }
    function reopen(id) {
        const q = store.quests.find(x => x.id === id);
        if (!q || !q.done) return;
        // the round it had posted goes again, unless that one is cleared too
        store.quests = store.quests.filter(x => !(q.next && x.id === q.next && !x.done)).map(x => x.id === id ? Object.assign({}, x, { done: 0, next: 0 }) : x);
        store.points = Math.max(0, store.points - 50);
    }
    function remove(id) { store.quests = store.quests.filter(x => x.id !== id); }
    function sweep() { store.quests = store.quests.filter(x => !x.done); } // forget cleared quests (points stay)

    // due: say so once. Only the shell asks for it (remind), the lock never does
    property bool remind: false
    onNowChanged: ring()
    Timer { running: root.remind; interval: 6000; onTriggered: { ready = true; root.ring(); } property bool ready: false; id: first } // the notification server is up by then
    function ring() {
        if (!first.ready) return;
        const t = Date.now(), due = store.quests.filter(q => !q.done && q.told !== q.due && Due.ring(q, t));
        if (!due.length) return;
        const ids = due.map(q => q.id);
        store.quests = store.quests.map(q => ids.includes(q.id) ? Object.assign({}, q, { told: q.due }) : q);
        const say = (a, b) => Quickshell.execDetached(["notify-send", "-a", "Quest Log", "-i", "appointment-soon-symbolic", "--", a, b]);
        if (due.length > 3) say(`${due.length} quests are due`, due.map(q => q.text).join(" · "));
        else for (const q of due) say(q.text, `due ${Due.label(q, t)}`);
    }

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
