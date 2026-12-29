/*
 * ForkOS: caricamento dopo la password (KSplash, GPL-3.0-or-later).
 * Continua la schermata di accesso: sfondo del desktop sfocato, utente e barra.
 * Lo sfondo è già sfocato (forkos-lockscreen-sync): nessun lavoro per la scheda
 * grafica proprio mentre il desktop si avvia. Al primo accesso c'è quello di ForkOS.
 * Anteprima approvata: docs/mockups/forkos-fase3-4.html
 */
import QtQuick
import QtCore

Rectangle {
    id: root
    color: "#101a33"
    property int stage                 // da 0 a 6, lo cambia KSplash

    Image {
        anchors.fill: parent
        source: "images/sfondo.png"
        fillMode: Image.PreserveAspectCrop
        visible: wall.status !== Image.Ready
    }
    Image {
        id: wall
        anchors.fill: parent
        source: String(StandardPaths.writableLocation(StandardPaths.GenericDataLocation)) + "/forkos/sfondo-sfocato.jpg"
        fillMode: Image.PreserveAspectCrop
        cache: false
    }
    Rectangle { anchors.fill: parent; color: "#0a0e18"; opacity: 0.28 }

    Loader { id: user; source: "User.qml" }
    readonly property string userName: user.item ? (user.item.fullName || user.item.loginName || "") : ""
    readonly property real s: Math.max(0.75, Math.min(1.4, height / 900))

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.326
        spacing: Math.round(12 * root.s)
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(96 * root.s); height: width
            Rectangle {
                anchors.fill: parent; radius: width / 2
                gradient: Gradient { GradientStop { position: 0; color: "#7aa7ff" } GradientStop { position: 1; color: "#2563EB" } }
                Text {
                    anchors.centerIn: parent
                    text: (root.userName || "F").charAt(0).toUpperCase()
                    color: "white"; font.family: "Inter"; font.pixelSize: Math.round(parent.width * 0.42); font.weight: Font.DemiBold
                }
            }
            Loader {
                anchors.fill: parent
                active: GraphicsInfo.api !== GraphicsInfo.Software && !!user.item && String(user.item.faceIconUrl) !== ""
                source: "Face.qml"
                onLoaded: item.source = user.item.faceIconUrl
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.userName || "Benvenuto"
            color: "white"; font.family: "Inter"; font.pixelSize: Math.round(19 * root.s); font.weight: Font.DemiBold
        }
    }

    // La barra segue i passaggi di KSplash; tra uno e l'altro avanza piano,
    // senza mai superare il passaggio successivo.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.611
        width: 220; height: 6; radius: 3
        color: Qt.rgba(1, 1, 1, 0.22)
        Rectangle {
            id: bar
            property real done: 0
            readonly property real goal: Math.min(1, root.stage / 6)
            height: parent.height; radius: 3; color: "white"
            width: Math.max(height, parent.width * done)
            visible: done > 0
            Timer {
                interval: 16; repeat: true; running: bar.done < 1
                onTriggered: bar.done = bar.done < bar.goal ? Math.min(bar.goal, bar.done + Math.max(0.004, (bar.goal - bar.done) * 0.12))
                                                           : Math.min(0.96, bar.done + (Math.min(1, bar.goal + 0.15) - bar.done) * 0.006)
            }
        }
    }
}
