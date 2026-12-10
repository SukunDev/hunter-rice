pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// the notification daemon. Toasts (notif/Toasts) show `arrived`; the list stays until dismissed.
Singleton {
    id: root
    readonly property var list: server.trackedNotifications.values
    property bool dnd: false
    signal arrived(var n)

    NotificationServer {
        id: server
        actionsSupported: true
        imageSupported: true
        bodyMarkupSupported: false
        keepOnReload: false
        onNotification: n => {
            n.tracked = true;
            if (!root.dnd || n.urgency === NotificationUrgency.Critical) root.arrived(n);
        }
    }

    function clear() { for (const n of list.slice()) n.dismiss(); }
}
