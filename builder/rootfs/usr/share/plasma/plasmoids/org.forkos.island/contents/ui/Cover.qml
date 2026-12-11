// Copertina del brano; se manca, il gradiente del mockup.
import QtQuick

Rectangle {
    id: cover
    property string url: ""
    color: "transparent"
    clip: true
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: "#f97316" }
        GradientStop { position: 0.55; color: "#db2777" }
        GradientStop { position: 1.0; color: "#4f46e5" }
    }
    Image {
        anchors.fill: parent
        source: cover.url
        fillMode: Image.PreserveAspectCrop
        visible: status === Image.Ready
        asynchronous: true
        sourceSize.width: 128
        sourceSize.height: 128
    }
}
