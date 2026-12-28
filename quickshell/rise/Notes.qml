pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.settings

// уведомления: новое — остров сверху и вспышка Glyph, история — карточками в быстрых настройках
Singleton {
    id: root

    readonly property var list: server.trackedNotifications.values
    readonly property var times: JSON.parse(kept.times) // id → когда пришло: у Notification своего времени нет
    PersistentProperties { id: kept; reloadableId: "notes"; property string times: "{}" } // a string: objects don't survive a reload
    signal arrived(var n)
    // game mode: toasts wait in the list; afterwards one says how many came
    property int held: 0
    signal caughtUp(int n)
    Connections {
        target: Rules
        function onGamingChanged() { if (!Rules.gaming && root.held) { if (!Theme.state.dnd) root.caughtUp(root.held); root.held = 0; } }
    }

    // прогресс долгих задач — hint value (notify-send -h int:value:64 …): нижняя полоса Glyph
    readonly property var task: list.slice().reverse().find(n => n.hints?.value !== undefined) ?? null

    NotificationServer {
        id: server
        actionsSupported: true
        inlineReplySupported: true
        imageSupported: true
        keepOnReload: true // a shell reload (an update, a saved file) hands the list over
        onNotification: n => {
            n.tracked = true;
            if (n.lastGeneration) return; // carried over a reload: already seen, no toast
            // only what is still listed: the string would grow for ever
            const kept0 = {};
            for (const o of list) if (times[o.id]) kept0[o.id] = times[o.id];
            kept.times = JSON.stringify(Object.assign(kept0, { [n.id]: Date.now() }));
            if (n.urgency === NotificationUrgency.Critical) root.arrived(n);
            else if (Rules.gaming) root.held++;
            else if (!Theme.state.dnd) root.arrived(n);
        }
    }

    // by app, the app heard from last first; inside, newest first: [{ app, notes }]
    readonly property var groups: {
        const g = [], at = {};
        for (const n of list.slice().reverse()) {
            const app = n.appName || "app";
            if (at[app] === undefined) { at[app] = g.length; g.push({ app, notes: [] }); }
            g[at[app]].notes.push(n);
        }
        return g;
    }
    function clear() { for (const n of list.slice()) n.dismiss(); }
    function ago(n, now) {
        const m = Math.floor((now - (times[n.id] ?? now)) / 60000);
        return m < 1 ? "now" : m < 60 ? `${m} min` : `${Math.floor(m / 60)} h`;
    }

    // счёт — в состояние: лок пишет «3 notifications»
    onListChanged: if (Theme.state.unread !== list.length) Theme.state.unread = list.length
}
