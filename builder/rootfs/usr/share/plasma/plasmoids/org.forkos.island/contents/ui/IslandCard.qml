// L'isola grande: card nera con la vista giusta (sistema, musica o timer).
// Apertura come il Centro di controllo: compare con una dissolvenza veloce e
// si ingrandisce appena (da 0,94 a 1) con una molla morbida, ancorata alla barra.
// Chiusura: dissolvenza rapida e leggero rimpicciolimento, senza rimbalzi.
import QtQuick
import QtQuick.Layouts

Item {
    id: card
    property var island
    property bool open: false
    property bool fromBottom: false        // isola nella taskbar in basso
    readonly property string view: !island ? "info" : island.mode === "timer" ? "timer" : (island.mode === "music" ? "music" : "info")
    readonly property real fullW: view === "music" ? 390 : view === "timer" ? 340 : 380
    readonly property real fullH: view === "music" ? 190 : view === "timer" ? 176 : 232
    readonly property real pillW: view === "music" ? 232 : view === "timer" ? 150 : 40
    width: fullW
    height: fullH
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
        transformOrigin: card.fromBottom ? Item.Bottom : Item.Top
        opacity: card.open ? 1 : 0
        scale: card.open ? 1 : 0.94
        Behavior on opacity { NumberAnimation { duration: card.open ? 150 : 130; easing.type: Easing.OutCubic } }
        Behavior on scale { SpringAnimation { spring: 3.5; damping: 0.32; epsilon: 0.002 } }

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
                    source: card.view === "music" ? "MusicView.qml" : card.view === "timer" ? "TimerView.qml" : "InfoView.qml"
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
