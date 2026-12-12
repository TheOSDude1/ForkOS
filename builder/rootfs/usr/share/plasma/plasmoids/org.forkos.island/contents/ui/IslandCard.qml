// L'isola grande: card nera con la vista giusta (sistema, musica o timer).
// Con "open" falso si restringe alla forma della pillola; aprendo si allarga
// con una molla, come la Dynamic Island, e il contenuto compare dopo.
import QtQuick
import QtQuick.Layouts

Item {
    id: card
    property var island
    property bool open: false
    property bool fromBottom: false        // isola nella taskbar in basso
    readonly property string view: !island ? "info" : island.mode === "timer" ? "timer" : (island.mode === "music" ? "music" : "info")
    readonly property real fullW: view === "music" ? 390 : view === "timer" ? 340 : 380
    readonly property real fullH: view === "music" ? 190 : view === "timer" ? 176 : 280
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
        radius: card.open ? 26 : 14
        opacity: card.open ? 1 : 0
        color: "#0a0b0e"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.06)
        clip: true
        Behavior on width { SpringAnimation { spring: card.open ? 2.6 : 4.5; damping: card.open ? 0.26 : 0.5; epsilon: 0.25 } }
        Behavior on height { SpringAnimation { spring: card.open ? 2.6 : 4.5; damping: card.open ? 0.26 : 0.5; epsilon: 0.25 } }
        Behavior on radius { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: card.open ? 90 : 260; easing.type: Easing.InQuad } }

        // Ogni vista è caricata a parte: se una non si carica, le altre funzionano
        // e al suo posto compare il motivo (utile per segnalare l'errore).
        Item {
            id: content
            x: (shape.width - card.fullW) / 2
            y: card.fromBottom ? shape.height - card.fullH : 0
            width: card.fullW; height: card.fullH
            opacity: card.open ? 1 : 0
            scale: card.open ? 1 : 0.92
            Behavior on opacity { SequentialAnimation {
                PauseAnimation { duration: card.open ? 140 : 0 }
                NumberAnimation { duration: card.open ? 220 : 120 }
            } }
            Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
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
                text: "Questa vista di Fork Island non si è caricata.\nApri Konsole e scrivi: forkos-diagnostica"
                color: "#a3a9b6"; wrapMode: Text.Wrap; font.pixelSize: 12
            }
        }
    }
}
