pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Widgdows is the notification server: notifications appear in the Pulse Island and the bell in the PulseBar
Singleton {
    id: n
    property var latest: null
    property int unread: 0
    readonly property var list: server.trackedNotifications ? server.trackedNotifications.values : []
    signal arrived(var notification)
    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: x => { x.tracked = true; n.latest = x; n.unread++; n.arrived(x) }
    }
    function clearAll() { for (const x of list.slice()) x.dismiss(); unread = 0 }
}
