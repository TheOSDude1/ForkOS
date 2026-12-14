// Sfondo sfocato (caricato solo con la grafica accelerata; senza, resta l'immagine).
import QtQuick
import QtQuick.Effects

MultiEffect {
    property real amount: 1
    blurEnabled: true
    blurMax: 64
    blur: amount
    saturation: 0.15 * amount
    Behavior on amount { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
}
