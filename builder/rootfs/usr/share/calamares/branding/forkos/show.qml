/* ForkOS: schede mostrate durante la copia dei file (slideshowAPI 2) */
import QtQuick 2.5
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Timer {
        interval: 6000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    function onActivate() { presentation.currentSlide = 0; }
    function onLeave() { }

    Slide {
        Rectangle {
            anchors.fill: parent
            radius: 16
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#2563EB" }
                GradientStop { position: 1.0; color: "#22D3EE" }
            }
            Column {
                anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 32
                width: parent.width - 64; spacing: 8
                Text { text: "Due stili, un clic"; color: "white"; font.pixelSize: 28; font.bold: true; font.family: "Inter" }
                Text { width: parent.width; wrapMode: Text.WordWrap; color: "#e8f1ff"; font.pixelSize: 15; font.family: "Inter"
                       text: "Barra in alto e dock come su macOS, oppure taskbar e Start come su Windows: si cambia all'istante, senza riavviare." }
            }
        }
    }
    Slide {
        Rectangle {
            anchors.fill: parent
            radius: 16
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#0f1115" }
                GradientStop { position: 1.0; color: "#1d4ed8" }
            }
            Column {
                anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 32
                width: parent.width - 64; spacing: 8
                Text { text: "Le tue app di sempre"; color: "white"; font.pixelSize: 28; font.bold: true; font.family: "Inter" }
                Text { width: parent.width; wrapMode: Text.WordWrap; color: "#e8f1ff"; font.pixelSize: 15; font.family: "Inter"
                       text: "Firefox, VLC, macchine virtuali e i programmi Windows: tutto pronto dal primo avvio." }
            }
        }
    }
    Slide {
        Rectangle {
            anchors.fill: parent
            radius: 16
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#7c3aed" }
                GradientStop { position: 1.0; color: "#22D3EE" }
            }
            Column {
                anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 32
                width: parent.width - 64; spacing: 8
                Text { text: "Fatto per i tuoi colori"; color: "white"; font.pixelSize: 28; font.bold: true; font.family: "Inter" }
                Text { width: parent.width; wrapMode: Text.WordWrap; color: "#e8f1ff"; font.pixelSize: 15; font.family: "Inter"
                       text: "Scegli chiaro o scuro e il colore d'accento, anche preso dallo sfondo." }
            }
        }
    }
}
