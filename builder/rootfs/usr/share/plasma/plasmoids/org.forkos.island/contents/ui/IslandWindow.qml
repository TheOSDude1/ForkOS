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
    // AppletPopup (non PopupMenu): con "sempre in primo piano" libplasma
    // trasformerebbe una PopupMenu in un pannello, che non prende mai il fuoco.
    // Così la finestra riceve il fuoco e un clic fuori (desktop, finestre,
    // barra) la chiude; e il primo clic su una voce funziona subito.
    type: PlasmaCore.Dialog.AppletPopup
    backgroundHints: PlasmaCore.Dialog.NoBackground
    // Come il Centro di controllo: la finestra chiede il fuoco appena compare, così
    // un clic sul desktop (o su un'altra finestra) glielo toglie e l'isola si chiude.
    // Non "hideOnWindowDeactivate": la finestra sparirebbe di colpo; invece l'isola
    // rientra nella pillola con l'animazione e poi la finestra si nasconde.
    hideOnWindowDeactivate: false
    flags: Qt.WindowStaysOnTopHint
    visible: false

    property bool wasActive: false
    onActiveChanged: {
        if (active) wasActive = true;
        else if (wasActive && island && island.islandOpen) island.islandOpen = false;
    }
    onVisibleChanged: {
        if (visible) Qt.callLater(requestActivate);
        else { wasActive = false; card.open = false; card.reset(); if (island && island.islandOpen) island.islandOpen = false; }
    }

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
    // l'isola prende il fuoco: un clic fuori la toglie dal fuoco e la chiude
    Timer { id: openTimer; interval: 16; onTriggered: { card.open = true; if (!dlg.active) dlg.requestActivate(); } }
    Timer { id: closeTimer; interval: 290; onTriggered: if (!dlg.wantOpen) dlg.visible = false }

    // clic sul desktop: chiude l'isola (vedi Catcher.qml)
    Loader {
        id: catcher
        active: dlg.wantOpen
        source: "Catcher.qml"
        onLoaded: { item.clicked.connect(function () { if (dlg.island) dlg.island.islandOpen = false; }); item.visible = true; }
        onStatusChanged: if (status === Loader.Error) console.warn("forkos-island: niente chiusura col clic sul desktop (layer-shell non disponibile)")
    }

    mainItem: IslandCard {
        id: card
        island: dlg.island
        fromBottom: dlg.edge === 4     // 4 = bordo inferiore (taskbar)
    }
}
