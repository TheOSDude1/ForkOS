// Finestra del menu ForkOS (sfondo vetro del tema Plasma), staccata dalla barra e
// dal bordo dello schermo come su macOS. L'animazione la fa KWin (forkos_spring,
// che la riconosce dal titolo).
import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: dlg
    property var menuRoot
    property int edge: 3
    property Item anchorItem                 // il logo nella barra
    readonly property int gap: 8
    title: "forkos-menu"
    // "Floating" e niente visualParent: la posizione la decidiamo noi
    location: PlasmaCore.Types.Floating
    function place() {
        var w = anchorItem && anchorItem.Window ? anchorItem.Window.window : null;
        if (!w) return;
        var g = anchorItem.mapToGlobal(0, 0), s = w.screen;
        var sx = s ? s.virtualX : 0;
        x = Math.max(sx + gap, Math.round(g.x));
        y = edge === 4 ? Math.round(g.y) - height - gap : Math.round(anchorItem.mapToGlobal(0, anchorItem.height).y) + gap;
    }
    onHeightChanged: place()
    // AppletPopup (non PopupMenu): con "sempre in primo piano" libplasma
    // trasformerebbe una PopupMenu in un pannello, che non prende mai il fuoco.
    // Così la finestra riceve il fuoco e un clic fuori (desktop, finestre,
    // barra) la chiude; e il primo clic su una voce funziona subito.
    type: PlasmaCore.Dialog.AppletPopup
    hideOnWindowDeactivate: true
    flags: Qt.WindowStaysOnTopHint
    visible: menuRoot ? menuRoot.menuOpen : false
    onVisibleChanged: {
        if (visible) { place(); Qt.callLater(requestActivate); }
        else if (menuRoot) menuRoot.menuOpen = false;
    }
    mainItem: MenuContent {
        menuRoot: dlg.menuRoot
        width: 240
        height: implicitHeight
    }
}
