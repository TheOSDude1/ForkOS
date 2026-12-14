// Riserva di IslandWindow.qml: una finestra "popup" di Qt senza cornice e
// trasparente, agganciata alla pillola. Mai il popup di Plasma con la cornice.
import QtQuick
import QtQuick.Window

Window {
    id: pop
    property var island
    property int edge: 3
    property var visualParent
    property bool shown: false
    flags: Qt.Popup | Qt.FramelessWindowHint | Qt.NoDropShadowWindowHint
    color: "transparent"
    width: card.width
    height: card.height
    transientParent: visualParent && visualParent.Window ? visualParent.Window.window : null
    visible: shown

    function place() {
        if (!visualParent) return;
        var p = visualParent.mapToGlobal(visualParent.width / 2, edge === 4 ? 0 : visualParent.height);
        x = Math.round(p.x - width / 2);
        y = Math.round(edge === 4 ? p.y - height - 6 : p.y + 6);
    }
    onVisibleChanged: if (!visible && island && island.islandOpen) island.islandOpen = false
    onActiveChanged: if (!active && visible && island && island.islandOpen) island.islandOpen = false

    readonly property bool wantOpen: island ? island.islandOpen : false
    onWantOpenChanged: {
        if (wantOpen) {
            closeTimer.stop();
            place();
            pop.shown = true;
            openTimer.restart();
        } else {
            card.open = false;
            closeTimer.restart();
        }
    }
    Timer { id: openTimer; interval: 16; onTriggered: { card.open = true; pop.requestActivate(); } }
    Timer { id: closeTimer; interval: 320; onTriggered: if (!pop.wantOpen) pop.shown = false }

    IslandCard {
        id: card
        island: pop.island
        fromBottom: pop.edge === 4
    }
}
