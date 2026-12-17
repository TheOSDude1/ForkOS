// Contenitore delle notifiche della Fork Island: superficie layer-shell sopra la
// barra, grande quanto la notifica, messa esattamente sopra la pillola
// (la notifica nasce dalla pillola e ci rientra). Non riceve il fuoco.
// Caricato da IslandNotifs.qml; se il modulo manca si usa NotifDialog.qml.
import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell

Window {
    id: w
    property var nt
    readonly property Item card: nt ? nt.cardItem : null
    readonly property Item pill: nt ? nt.pill : null
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
    visible: false
    width: card ? card.width : 400
    height: card ? card.height : 200
    LayerShell.Window.scope: "forkos-island-notification"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: (nt && nt.edge === 4 ? LayerShell.Window.AnchorBottom : LayerShell.Window.AnchorTop) | LayerShell.Window.AnchorLeft
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.activateOnShow: false

    property real leftPx: 0
    property real topPx: 0
    function place() {
        if (!pill || !card) return;
        var pw = pill.Window ? pill.Window.window : null;
        if (pw && pw.screen && screen !== pw.screen) screen = pw.screen;
        var s = screen;
        var sx = s ? s.virtualX : 0, sy = s ? s.virtualY : 0, sw = s ? s.width : 100000, sh = s ? s.height : 100000;
        var g = pill.mapToGlobal(0, 0);
        var gx = g.x - sx, gy = g.y - sy;
        leftPx = Math.round(Math.max(0, Math.min(sw - width, gx + pill.width + card.pad - width)));
        if (nt.edge === 4) {
            topPx = Math.round(gy + pill.height + card.pad - height);
            LayerShell.Window.margins.bottom = Math.max(0, Math.round(sh - (gy + pill.height + card.pad)));
        } else {
            topPx = Math.round(gy - card.pad);
            LayerShell.Window.margins.top = Math.max(0, topPx);
        }
        LayerShell.Window.margins.left = leftPx;
        follow();
    }
    function follow() {
        if (!pill || !card) return;
        var s = screen;
        var g = pill.mapToGlobal(0, 0);
        card.pillRect = Qt.rect(g.x - (s ? s.virtualX : 0) - leftPx, g.y - (s ? s.virtualY : 0) - topPx, pill.width, pill.height);
    }
}
