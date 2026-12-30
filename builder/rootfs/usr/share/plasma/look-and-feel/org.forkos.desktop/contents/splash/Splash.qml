/*
 * ForkOS: caricamento dopo la password (KSplash, GPL-3.0-or-later).
 * Continua la schermata di accesso: stesso sfondo sfocato, stesso utente, e la
 * barra al posto della password.
 * Anteprima approvata: docs/mockups/forkos-fase3-4.html
 */
import QtQuick

Rectangle {
    id: root
    color: "#101a33"
    property int stage                 // da 0 a 6, lo cambia KSplash

    // Stessa immagine, stessa sfocatura e stesso velo della schermata di accesso
    // (sddm/themes/forkos/Main.qml): passando dall'una all'altra non cambia niente.
    Image {
        id: wall
        anchors.fill: parent
        source: "file:///var/lib/forkos/schermata/sfondo.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: false
        sourceSize.width: Math.min(3840, root.width * 1.2)
        sourceSize.height: Math.min(2160, root.height * 1.2)
        // mai cambiato lo sfondo: quello di serie, come nell'accesso
        onStatusChanged: if (status === Image.Error && String(source).indexOf("/ForkOS/") < 0) source = "file:///usr/share/wallpapers/ForkOS/contents/images_dark/3840x2160.png"
        visible: false
    }
    Loader {
        id: blur
        anchors.fill: parent
        active: GraphicsInfo.api !== GraphicsInfo.Software && wall.status === Image.Ready
        source: "Blur.qml"
        layer.enabled: true              // calcolata una volta sola
        onLoaded: item.source = wall
    }
    // senza grafica accelerata: immagine già sfocata
    Image {
        anchors.fill: parent
        source: "images/sfondo.png"
        fillMode: Image.PreserveAspectCrop
        visible: blur.status !== Loader.Ready
    }
    Rectangle { anchors.fill: parent; color: Qt.rgba(0.04, 0.06, 0.1, 0.22) }

    Loader { id: user; source: "User.qml" }
    readonly property string userName: user.item ? (user.item.fullName || user.item.loginName || "") : ""

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.5
        spacing: 12
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 92; height: 92
            Rectangle {
                anchors.fill: parent; radius: width / 2
                gradient: Gradient { GradientStop { position: 0; color: "#7aa7ff" } GradientStop { position: 1; color: "#2563EB" } }
                border.width: 3; border.color: Qt.rgba(1, 1, 1, 0.35)
                Text {
                    anchors.centerIn: parent
                    text: (root.userName || "F").charAt(0).toUpperCase()
                    color: "white"; font.family: "Inter"; font.pixelSize: 36; font.weight: Font.DemiBold
                }
            }
            Loader {
                anchors.fill: parent; anchors.margins: 3
                active: GraphicsInfo.api !== GraphicsInfo.Software && !!user.item && String(user.item.faceIconUrl) !== ""
                source: "Face.qml"
                onLoaded: item.source = user.item.faceIconUrl
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.userName || "Benvenuto"
            color: "white"; font.family: "Inter"; font.pixelSize: 18; font.weight: Font.DemiBold
        }
        Item {                          // al posto della password
            anchors.horizontalCenter: parent.horizontalCenter
            width: 260; height: 40
            // La barra segue i passaggi di KSplash; tra uno e l'altro avanza piano,
            // senza mai superare il passaggio successivo.
            Rectangle {
                anchors.centerIn: parent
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
    }
}
