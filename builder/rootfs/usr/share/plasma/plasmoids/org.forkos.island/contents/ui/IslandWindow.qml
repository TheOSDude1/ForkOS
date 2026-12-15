// Finestra dell'isola grande senza la cornice di Plasma (solo l'isola nera),
// con apertura e chiusura animate. Caricata con un Loader: se non si carica,
// main.qml usa il popup standard.
import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: dlg
    property var island
    property int edge: 3
    location: edge
    type: PlasmaCore.Dialog.PopupMenu
    backgroundHints: PlasmaCore.Dialog.NoBackground
    // clic fuori dall'isola (desktop, altre finestre): Plasma la nasconde,
    // come fa con il Centro di controllo
    hideOnWindowDeactivate: true
    flags: Qt.WindowStaysOnTopHint
    visible: false

    onActiveChanged: if (!active && island && island.islandOpen) island.islandOpen = false
    onVisibleChanged: if (!visible) { card.open = false; card.reset(); if (island && island.islandOpen) island.islandOpen = false; }

    readonly property bool wantOpen: island ? island.islandOpen : false
    onWantOpenChanged: {
        if (wantOpen) {
            closeTimer.stop();
            dlg.visible = true;
            openTimer.restart();      // prima la finestra, poi l'allargamento
        } else {
            card.open = false;
            closeTimer.restart();     // la finestra sparisce a fine animazione
        }
    }
    // come il Centro di controllo: niente requestActivate, il fuoco lo dà KWin
    // (così il clic sul desktop la toglie dal fuoco e la chiude)
    Timer { id: openTimer; interval: 16; onTriggered: card.open = true }
    Timer { id: closeTimer; interval: 290; onTriggered: if (!dlg.wantOpen) dlg.visible = false }

    mainItem: IslandCard {
        id: card
        island: dlg.island
        fromBottom: dlg.edge === 4     // 4 = bordo inferiore (taskbar)
    }
}
