// Finestra del menu ForkOS (sfondo vetro del tema Plasma).
import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: dlg
    property var menuRoot
    property int edge: 3
    location: edge
    // AppletPopup (non PopupMenu): con "sempre in primo piano" libplasma
    // trasformerebbe una PopupMenu in un pannello, che non prende mai il fuoco.
    // Così la finestra riceve il fuoco e un clic fuori (desktop, finestre,
    // barra) la chiude; e il primo clic su una voce funziona subito.
    type: PlasmaCore.Dialog.AppletPopup
    hideOnWindowDeactivate: true
    flags: Qt.WindowStaysOnTopHint
    visible: menuRoot ? menuRoot.menuOpen : false
    onVisibleChanged: {
        if (visible) Qt.callLater(requestActivate);
        else if (menuRoot) menuRoot.menuOpen = false;
    }
    mainItem: MenuContent {
        menuRoot: dlg.menuRoot
        width: 240
        height: implicitHeight
    }
}
