// L'isola grande: card nera con la vista giusta (sistema, musica o timer).
// Apertura come il Centro di controllo, con un rimbalzino in stile Pixel:
// compare con una dissolvenza veloce e cresce oltre la misura, poi si assesta.
// Chiusura: prima un piccolo "respiro" in fuori, poi si rimpicciolisce e svanisce.
import QtQuick
import QtQuick.Layouts

Item {
    id: card
    property var island
    property bool open: false
    property bool fromBottom: false        // isola nella taskbar in basso
    readonly property string shown: !island ? "rest" : (island.openView !== "" ? island.openView : island.mode)
    readonly property string view: shown === "timer" ? "timer" : shown === "claude" ? "claude" : shown === "music" ? "music" : "info"
    readonly property real fullW: view === "music" ? 390 : view === "timer" || view === "claude" ? 340 : 380
    readonly property real fullH: view === "music" ? 190 : view === "timer" ? 176 : view === "claude" ? 150 : 232
    readonly property real pillW: view === "music" ? 232 : view === "timer" ? 150 : view === "claude" ? 172 : 40
    width: fullW
    height: fullH
    // finestra nascosta di colpo (clic fuori): la prossima apertura riparte piccola
    function reset() { openAnim.stop(); closeAnim.stop(); shape.opacity = 0; shape.scale = 0.9; }
    implicitWidth: fullW
    implicitHeight: fullH

    Rectangle {
        id: shape
        anchors.horizontalCenter: parent.horizontalCenter
        y: card.fromBottom ? card.height - height : 0
        width: card.fullW
        height: card.fullH
        radius: 28
        color: "#0a0b0e"
        antialiasing: true
        border.width: card.island && card.island.borderStyle !== "none" ? 1.5 : 0
        border.color: card.island ? Qt.rgba(card.island.borderColor.r, card.island.borderColor.g, card.island.borderColor.b, 0.55) : "transparent"
        transformOrigin: card.fromBottom ? Item.Bottom : Item.Top
        opacity: 0
        scale: 0.9

        ParallelAnimation {
            id: openAnim
            NumberAnimation { target: shape; property: "opacity"; to: 1; duration: 150; easing.type: Easing.OutCubic }
            NumberAnimation { target: shape; property: "scale"; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: card.island && !card.island.bounce ? 0 : 2.2 }
        }
        SequentialAnimation {
            id: closeAnim
            NumberAnimation { target: shape; property: "scale"; to: card.island && !card.island.bounce ? 1 : 1.03; duration: 90; easing.type: Easing.OutQuad }
            ParallelAnimation {
                NumberAnimation { target: shape; property: "scale"; to: 0.3; duration: 200; easing.type: Easing.InCubic }
                NumberAnimation { target: shape; property: "opacity"; to: 0; duration: 200; easing.type: Easing.InQuart }
            }
        }
        Connections {
            target: card
            function onOpenChanged() {
                if (card.open) { closeAnim.stop(); openAnim.restart(); }
                else { openAnim.stop(); closeAnim.restart(); }
            }
        }

        Item {
            id: clipper
            anchors.fill: parent
            clip: true
            Item {
                id: content
                x: (shape.width - card.fullW) / 2
                y: card.fromBottom ? shape.height - card.fullH : 0
                width: card.fullW; height: card.fullH
                // Ogni vista è caricata a parte: se una non si carica, le altre funzionano
                // e al suo posto compare il motivo (utile per segnalare l'errore).
                Loader {
                    id: viewLoader
                    anchors.fill: parent; anchors.margins: 18
                    active: !!card.island
                    source: card.view === "music" ? "MusicView.qml" : card.view === "timer" ? "TimerView.qml" : card.view === "claude" ? "ClaudeView.qml" : "InfoView.qml"
                    onLoaded: item.island = card.island
                }
                Text {
                    anchors.fill: parent; anchors.margins: 18
                    visible: viewLoader.status === Loader.Error
                    text: "Questa vista di Fork Island non si è caricata.\nApri il menu Applicazioni → Diagnostica ForkOS"
                    color: "#a3a9b6"; wrapMode: Text.Wrap; font.pixelSize: 12
                }
            }
        }
    }
}
