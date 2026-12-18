// Fork Island aperta: una superficie trasparente grande quanto lo schermo, sopra
// tutto (layer-shell, strato "overlay"), con l'isola disegnata esattamente sopra
// la pillola. La pillola si trasforma nell'isola (IslandCard.qml); un clic in
// qualsiasi altro punto (desktop, finestre, barra) la fa rientrare nella pillola.
// Non dipende dal fuoco della finestra. Serve il modulo QML di layer-shell-qt
// (pacchetto qml6-module-org-kde-layershell): se manca, main.qml usa
// IslandWindow.qml.
import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell

Window {
    id: ov
    property var island
    property int edge: 3                 // 3 = barra in alto, 4 = barra in basso
    property Item anchorItem             // la rappresentazione compatta (pillola e palline)
    readonly property Item pill: anchorItem ? (anchorItem.pillItem || anchorItem) : null

    color: "transparent"
    flags: Qt.FramelessWindowHint
    visible: false
    LayerShell.Window.scope: "forkos-island"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityOnDemand

    property bool closing: false
    readonly property bool wantOpen: island ? island.islandOpen : false
    onWantOpenChanged: wantOpen ? openNow() : closeNow()

    function panelScreen() {
        var w = pill && pill.Window ? pill.Window.window : null;
        return w ? w.screen : Qt.application.screens[0];
    }
    function openNow() {
        closing = false;
        if (!visible) {
            var s = panelScreen();
            if (s) { screen = s; width = s.width; height = s.height; }
            card.reset();
            follow();
            visible = true;
            console.log("forkos-island: isola aperta (sopra la barra)");
        }
        card.openUp();
        keys.forceActiveFocus();
    }
    function closeNow() {
        if (!visible) return;
        closing = true;
        card.closeDown();
    }
    // posizione della pillola nello schermo (cambia mentre la pillola si anima)
    function follow() {
        if (!pill) return;
        var g = pill.mapToGlobal(0, 0);
        var s = screen;
        var sx = s ? s.virtualX : 0, sy = s ? s.virtualY : 0;
        card.pillRect = Qt.rect(g.x - sx, g.y - sy, pill.width, pill.height);
    }
    // la pillola vera sparisce sotto l'isola e ricompare quando l'isola ci rientra
    Binding { target: ov.island; property: "pillCovered"; value: ov.visible && card.covering; when: !!ov.island }
    Timer { interval: 16; repeat: true; running: ov.visible && card.animating; onTriggered: ov.follow() }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: if (ov.island) ov.island.islandOpen = false

        IslandCard {
            id: card
            anchors.fill: parent
            island: ov.island
            fromBottom: ov.edge === 4
            fromRight: true
            onOutsideClicked: (x, y) => {
                // clic su una pallina: l'isola passa a quella vista invece di chiudersi
                var sx = ov.screen ? ov.screen.virtualX : 0, sy = ov.screen ? ov.screen.virtualY : 0;
                var hit = ov.anchorItem && ov.anchorItem.viewAt ? ov.anchorItem.viewAt(x + sx, y + sy) : "";
                if (hit !== "" && hit !== "pill" && ov.island) { ov.island.toggleIsland(hit); return; }
                console.log("forkos-island: clic fuori, l'isola rientra nella pillola");
                if (ov.island) ov.island.islandOpen = false;
            }
            onClosed: {
                if (ov.wantOpen) return;
                ov.visible = false;
                ov.closing = false;
            }
        }
    }
}
