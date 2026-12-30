// Foto dell'utente in un cerchio, o la sua iniziale su un cerchio colorato:
// stesse misure della schermata di blocco (92 px, bordo chiaro di 3 px).
import QtQuick

Item {
    id: av
    property string imagePath
    property string letter: "?"
    readonly property bool masked: GraphicsInfo.api !== GraphicsInfo.Software
    width: 92; height: 92

    Rectangle {
        anchors.fill: parent; radius: width / 2
        gradient: Gradient { GradientStop { position: 0; color: "#7aa7ff" } GradientStop { position: 1; color: "#2563EB" } }
        border.width: 3; border.color: Qt.rgba(1, 1, 1, 0.35)
        Text {
            anchors.centerIn: parent
            visible: face.status !== Image.Ready || !av.masked
            text: av.letter; color: "white"; font.pixelSize: 36; font.weight: Font.DemiBold; font.family: "Inter"
        }
    }
    Image {
        id: face
        anchors.fill: parent; anchors.margins: 3
        source: av.imagePath === "" ? "" : (av.imagePath.indexOf("/") === 0 ? "file://" + av.imagePath : av.imagePath)
        fillMode: Image.PreserveAspectCrop; sourceSize.width: 184; visible: false
    }
    // con la grafica accelerata la foto è ritagliata a cerchio (FaceMask.qml);
    // senza, resta l'iniziale (la foto quadrata starebbe male)
    Loader {
        anchors.fill: face
        active: av.masked && face.status === Image.Ready
        source: "FaceMask.qml"
        onLoaded: item.source = face
    }
}
