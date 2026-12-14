// L'isola grande: card nera con la vista giusta (sistema, musica o timer).
// Apertura tipo Dynamic Island: la pillola si allunga e si allarga con una
// molla (leggero rimbalzo), poi il contenuto compare sfocato e si mette a fuoco.
// Chiusura: il contenuto sparisce subito, la card torna pillola con un piccolo
// rimbalzo e solo alla fine svanisce.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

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
        width: card.open ? card.fullW : card.pillW
        height: card.open ? card.fullH : 28
        radius: card.open ? 28 : 14
        opacity: card.open ? 1 : 0
        color: "#0a0b0e"
        antialiasing: true
        // apertura: molla morbida con rimbalzo; chiusura: rapida, senza rimbalzo
        Behavior on width { SpringAnimation { spring: card.open ? 3.0 : 4.2; damping: card.open ? 0.17 : 0.3; epsilon: 0.25 } }
        Behavior on height { SpringAnimation { spring: card.open ? 2.6 : 4.2; damping: card.open ? 0.19 : 0.3; epsilon: 0.25 } }
        Behavior on radius { NumberAnimation { duration: card.open ? 260 : 200; easing.type: Easing.OutCubic } }
        Behavior on opacity { SequentialAnimation {
            PauseAnimation { duration: card.open ? 0 : 300 }       // prima il rimbalzo, poi la dissolvenza
            NumberAnimation { duration: card.open ? 60 : 160; easing.type: card.open ? Easing.Linear : Easing.InCubic }
        } }

        Item {
            id: clipper
            anchors.fill: parent
            clip: true
            Item {
                id: content
                x: (shape.width - card.fullW) / 2
                y: card.fromBottom ? shape.height - card.fullH : 0
                width: card.fullW; height: card.fullH
                opacity: card.open ? 1 : 0
                scale: card.open ? 1 : 0.86
                Behavior on opacity { SequentialAnimation {
                    PauseAnimation { duration: card.open ? 110 : 0 }
                    NumberAnimation { duration: card.open ? 260 : 90; easing.type: Easing.OutCubic }
                } }
                Behavior on scale { NumberAnimation { duration: card.open ? 460 : 120; easing.type: card.open ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.1 } }

                // Ogni vista è caricata a parte: se una non si carica, le altre funzionano
                // e al suo posto compare il motivo (utile per segnalare l'errore).
                Loader {
                    id: viewLoader
                    anchors.fill: parent; anchors.margins: 18
                    active: !!card.island
                    source: card.view === "music" ? "MusicView.qml" : card.view === "timer" ? "TimerView.qml" : "InfoView.qml"
                    onLoaded: item.island = card.island
                    // sfocatura in entrata (messa a fuoco)
                    layer.enabled: blurAmount > 0.01
                    layer.effect: MultiEffect { blurEnabled: true; blur: viewLoader.blurAmount; blurMax: 24 }
                    property real blurAmount: card.open ? 0 : 1
                    Behavior on blurAmount { NumberAnimation { duration: card.open ? 420 : 0; easing.type: Easing.OutCubic } }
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
