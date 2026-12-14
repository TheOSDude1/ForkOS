// Finestra dell'isola grande senza la cornice di Plasma (solo l'isola nera),
// con apertura e chiusura animate. Caricata con un Loader: se non si carica,
// main.qml usa il popup standard.
import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: dlg
    property var island
    property int edge: 3
    property bool shown: false
    location: edge
    type: PlasmaCore.Dialog.PopupMenu
    backgroundHints: PlasmaCore.Dialog.NoBackground
    hideOnWindowDeactivate: false
    flags: Qt.WindowStaysOnTopHint
    visible: shown

    // clic fuori dall'isola: si chiude (con l'animazione)
    onActiveChanged: if (!active && island && island.islandOpen) island.islandOpen = false
    onVisibleChanged: if (!visible && island && island.islandOpen) island.islandOpen = false

    readonly property bool wantOpen: island ? island.islandOpen : false
    onWantOpenChanged: {
        if (wantOpen) {
            closeTimer.stop();
            dlg.shown = true;
            openTimer.restart();      // prima la finestra, poi l'allargamento
        } else {
            card.open = false;
            closeTimer.restart();     // la finestra sparisce a fine animazione
        }
    }
    Timer { id: openTimer; interval: 16; onTriggered: { card.open = true; dlg.requestActivate(); } }
    Timer { id: closeTimer; interval: 500; onTriggered: if (!dlg.wantOpen) dlg.shown = false }

    mainItem: IslandCard {
        id: card
        island: dlg.island
        fromBottom: dlg.edge === 4     // 4 = bordo inferiore (taskbar)
    }
}
