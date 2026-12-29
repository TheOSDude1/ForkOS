// Foto ritagliata a cerchio (caricato solo con la grafica accelerata).
import QtQuick
import QtQuick.Effects

Item {
    property alias source: face.source
    readonly property bool ready: face.status === Image.Ready
    Image { id: face; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize.width: 256; visible: false }
    Rectangle { id: mask; anchors.fill: parent; radius: width / 2; layer.enabled: true; visible: false }
    MultiEffect { anchors.fill: parent; source: face; maskEnabled: true; maskSource: mask; visible: parent.ready }
}
