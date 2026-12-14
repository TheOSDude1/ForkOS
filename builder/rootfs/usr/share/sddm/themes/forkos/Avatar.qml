// Foto dell'utente in un cerchio (o la sua iniziale su un cerchio colorato),
// con un alone che "respira" quando è l'utente scelto.
import QtQuick

Item {
    id: av
    property int size: 96
    property string imagePath
    property string letter: "?"
    property bool glow: false
    width: size; height: size

    // alone
    Rectangle {
        anchors.centerIn: parent
        width: av.size + 10; height: width; radius: width / 2
        color: "transparent"
        border.width: 3
        border.color: Qt.rgba(1, 1, 1, 0.35)
        opacity: av.glow ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 300 } }
        SequentialAnimation on scale {
            running: av.glow
            loops: Animation.Infinite
            NumberAnimation { from: 1; to: 1.06; duration: 1600; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.06; to: 1; duration: 1600; easing.type: Easing.InOutSine }
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        gradient: Gradient {
            GradientStop { position: 0; color: "#7aa7ff" }
            GradientStop { position: 1; color: "#2563EB" }
        }
        Text {
            anchors.centerIn: parent
            visible: face.status !== Image.Ready || GraphicsInfo.api === GraphicsInfo.Software
            text: av.letter
            color: "white"; font.family: "Inter"; font.pixelSize: Math.round(av.size * 0.42); font.weight: Font.DemiBold
        }
    }
    // la foto, ritagliata a cerchio (senza effetti grafici: va anche senza accelerazione)
    Item {
        anchors.fill: parent
        visible: face.status === Image.Ready && GraphicsInfo.api !== GraphicsInfo.Software
        Image {
            id: face
            anchors.fill: parent
            source: av.imagePath !== "" ? (av.imagePath.indexOf("/") === 0 ? "file://" + av.imagePath : av.imagePath) : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 256; sourceSize.height: 256
            visible: false
        }
        // con la grafica accelerata la foto è ritagliata a cerchio (FaceMask.qml);
        // senza, si vede l'iniziale (la foto quadrata starebbe male)
        Loader {
            anchors.fill: parent
            active: GraphicsInfo.api !== GraphicsInfo.Software
            source: "FaceMask.qml"
            onLoaded: item.source = face
        }
    }
}
