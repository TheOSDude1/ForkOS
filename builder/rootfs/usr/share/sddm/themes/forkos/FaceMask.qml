// Foto ritagliata a cerchio (caricato solo con la grafica accelerata).
import QtQuick
import QtQuick.Effects

Item {
    property alias source: fx.source
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: width / 2
        layer.enabled: true
        visible: false
    }
    MultiEffect {
        id: fx
        anchors.fill: parent
        maskEnabled: true
        maskSource: mask
    }
}
