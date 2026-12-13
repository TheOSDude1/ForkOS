// "Non disturbare" di Plasma (caricato a parte: se il modulo manca, la tessera sparisce).
import QtQuick
import org.kde.notificationmanager as NotificationManager

Item {
    id: dnd
    property bool active: false
    NotificationManager.Settings { id: settings }
    function refresh() {
        var until = settings.notificationsInhibitedUntil;
        active = !!until && !isNaN(until) && until > new Date();
    }
    function set(on) {
        if (on) {
            var d = new Date();
            d.setFullYear(d.getFullYear() + 1);
            settings.notificationsInhibitedUntil = d;
        } else {
            settings.notificationsInhibitedUntil = undefined;
            settings.revokeApplicationInhibitions();
        }
        settings.save();
        refresh();
    }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: dnd.refresh() }
}
