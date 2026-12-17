// Finestra dell'isola grande senza la cornice di Plasma (solo l'isola nera).
// Sta esattamente sopra la pillola: la pillola si trasforma nell'isola e in
// chiusura ci rientra (IslandCard.qml). Caricata con un Loader: se non si
// carica, main.qml usa IslandPopup.qml.
import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: dlg
    property var island
    property int edge: 3                 // 3 = barra in alto, 4 = barra in basso
    property Item anchorItem             // la rappresentazione compatta (pillola e palline)
    readonly property Item pill: anchorItem ? (anchorItem.pillItem || anchorItem) : null
    // posizionata da noi sopra la pillola, non sotto la barra come un popup
    location: PlasmaCore.Types.Floating
    // AppletPopup: la finestra riceve il fuoco, come il Centro di controllo.
    type: PlasmaCore.Dialog.AppletPopup
    backgroundHints: PlasmaCore.Dialog.NoBackground
    // Chiusura col clic sul desktop come il Centro di controllo: è Plasma a
    // nasconderla quando perde il fuoco. Subito dopo la ri-mostriamo, senza
    // fuoco, giusto il tempo di farla rientrare nella pillola.
    hideOnWindowDeactivate: true
    property bool closing: false
    flags: closing ? (Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus) : Qt.WindowStaysOnTopHint
    visible: false

    readonly property bool wantOpen: island ? island.islandOpen : false
    onWantOpenChanged: wantOpen ? openNow() : closeNow()

    function openNow() {
        closing = false;
        if (!visible) {                  // riaperta mentre rientrava: riparte da dov'è
            card.reset();
            place();
            visible = true;
        }
        card.openUp();
    }
    function closeNow() {
        if (!visible) return;
        closing = true;
        card.closeDown();
    }
    // la finestra si mette sopra la pillola, centrata su di lei e dentro lo schermo
    function place() {
        if (!pill) return;
        var g = pill.mapToGlobal(0, 0);
        var W = card.width, H = card.height;
        var sx = anchorItem && anchorItem.scrX !== undefined ? anchorItem.scrX : 0;
        var sw = anchorItem && anchorItem.scrW ? anchorItem.scrW : 100000;
        var nx = Math.round(Math.max(sx, Math.min(sx + sw - W, g.x + pill.width + card.pad - W)));   // isola allineata a destra della pillola
        var ny = Math.round(edge === 4 ? g.y + pill.height + card.pad - H : g.y - card.pad);
        if (x !== nx) x = nx;
        if (y !== ny) y = ny;
        follow();
    }
    // posizione della pillola nella finestra (cambia mentre la pillola si anima)
    function follow() {
        if (!pill) return;
        var g = pill.mapToGlobal(0, 0);
        card.pillRect = Qt.rect(g.x - x, g.y - y, pill.width, pill.height);
    }
    Timer { interval: 16; repeat: true; running: dlg.visible && card.animating; onTriggered: dlg.follow() }
    Connections {
        target: card
        function onHeightChanged() { if (dlg.visible && !dlg.closing) dlg.place(); }
    }

    onActiveChanged: console.log("forkos-island: isola", active ? "con il fuoco" : "senza fuoco")
    onVisibleChanged: {
        if (visible) {
            if (!closing) Qt.callLater(requestActivate);
            return;
        }
        if (closing) return;
        if (wantOpen) {
            // nascosta da Plasma: clic sul desktop o su un'altra finestra
            console.log("forkos-island: clic fuori, l'isola rientra nella pillola");
            closing = true;
            island.islandOpen = false;
            Qt.callLater(function () { if (dlg.closing) { dlg.visible = true; card.closeDown(); } });
        } else {
            card.reset();
        }
    }

    // riserva: superficie trasparente sopra il desktop (vedi Catcher.qml)
    Loader {
        id: catcher
        active: dlg.wantOpen
        source: "Catcher.qml"
        onLoaded: { item.clicked.connect(function () { if (dlg.island) dlg.island.islandOpen = false; }); item.visible = true; }
        onStatusChanged: if (status === Loader.Error) console.log("forkos-island: niente superficie sul desktop (layer-shell non disponibile)")
    }

    mainItem: IslandCard {
        id: card
        island: dlg.island
        fromBottom: dlg.edge === 4
        fromRight: true
        onOutsideClicked: if (dlg.island) dlg.island.islandOpen = false
        onClosed: {
            if (dlg.wantOpen) return;
            dlg.visible = false;
            dlg.closing = false;
        }
    }
}
