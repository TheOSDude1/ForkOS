// Finestra del pannello rapido (card arrotondata come nel mockup), con animazione.
import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: dlg
    property var root
    property int edge: 3
    location: edge
    // AppletPopup (non PopupMenu): con "sempre in primo piano" libplasma
    // trasformerebbe una PopupMenu in un pannello, che non prende mai il fuoco.
    // Così la finestra riceve il fuoco e un clic fuori (desktop, finestre,
    // barra) la chiude; e il primo clic su una voce funziona subito.
    type: PlasmaCore.Dialog.AppletPopup
    backgroundHints: PlasmaCore.Dialog.NoBackground
    hideOnWindowDeactivate: true
    flags: Qt.WindowStaysOnTopHint
    visible: root ? root.panelOpen : false
    onVisibleChanged: {
        if (visible) Qt.callLater(requestActivate);
        else if (root) root.panelOpen = false;
    }
    mainItem: QSPanel {
        ctl: dlg.root
        transformOrigin: dlg.edge === 4 ? Item.BottomRight : Item.TopRight
        scale: dlg.visible ? 1 : 0.94
        opacity: dlg.visible ? 1 : 0
        Behavior on scale { SpringAnimation { spring: 3.5; damping: 0.32; epsilon: 0.002 } }
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }
}
