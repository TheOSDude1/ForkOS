// Cronologia delle notifiche e "Non disturbare" di Plasma (caricato a parte:
// se il modulo manca, la campanella resta ma senza elenco).
import QtQuick
import org.kde.notificationmanager as NotificationManager

Item {
    id: nt
    property alias model: history
    readonly property int count: history.unreadNotificationsCount
    readonly property int total: history.count
    property bool dnd: false

    NotificationManager.Settings { id: settings }
    NotificationManager.Notifications {
        id: history
        showExpired: true
        showDismissed: true
        showJobs: false
        limit: 40
        sortMode: NotificationManager.Notifications.SortByDate
        groupMode: NotificationManager.Notifications.GroupDisabled
    }
    function markRead() { history.lastRead = new Date(); }
    function closeAt(i) { history.close(history.index(i, 0)); }
    // chiamato solo per le notifiche con un'azione predefinita
    function activate(i) { history.invokeDefaultAction(history.index(i, 0), NotificationManager.Notifications.Close); }
    function clearAll() {
        for (var i = history.count - 1; i >= 0; i--) history.close(history.index(i, 0));
        history.clear(NotificationManager.Notifications.ClearExpired);
    }
    function refreshDnd() {
        var until = settings.notificationsInhibitedUntil;
        dnd = !!until && !isNaN(until) && until > new Date();
    }
    function setDnd(on) {
        if (on) {
            var d = new Date();
            d.setFullYear(d.getFullYear() + 1);
            settings.notificationsInhibitedUntil = d;
        } else {
            settings.notificationsInhibitedUntil = undefined;
            settings.revokeApplicationInhibitions();
        }
        settings.save();
        refreshDnd();
    }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: nt.refreshDnd() }
}
