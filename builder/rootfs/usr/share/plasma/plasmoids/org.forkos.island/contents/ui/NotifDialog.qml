// Riserva di NotifLayer.qml (senza layer-shell): finestra di Plasma per le
// notifiche della Fork Island, posizionata sopra la pillola se Plasma lo consente.
import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: dlg
    property var nt
    readonly property Item card: nt ? nt.cardItem : null
    readonly property Item pill: nt ? nt.pill : null
    type: nt && nt.cur && nt.cur.critical ? PlasmaCore.Dialog.CriticalNotification : PlasmaCore.Dialog.Notification
    backgroundHints: PlasmaCore.Dialog.NoBackground
    flags: Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
    location: PlasmaCore.Types.Floating
    visible: false
    function place() {
        if (!pill || !card) return;
        var g = pill.mapToGlobal(0, 0);
        var W = card.width, H = card.height;
        var a = nt.anchorItem;
        var sx = a && a.scrX !== undefined ? a.scrX : 0;
        var sw = a && a.scrW ? a.scrW : 100000;
        var nx = Math.round(Math.max(sx, Math.min(sx + sw - W, g.x + pill.width + card.pad - W)));
        var ny = Math.round(nt.edge === 4 ? g.y + pill.height + card.pad - H : g.y - card.pad);
        if (x !== nx) x = nx;
        if (y !== ny) y = ny;
        follow();
    }
    function follow() {
        if (!pill || !card) return;
        var g = pill.mapToGlobal(0, 0);
        card.pillRect = Qt.rect(g.x - x, g.y - y, pill.width, pill.height);
    }
}
