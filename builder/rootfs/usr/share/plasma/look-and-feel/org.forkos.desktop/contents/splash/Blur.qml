// Sfondo sfocato (caricato solo con la grafica accelerata; senza, resta l'immagine).
import QtQuick
import QtQuick.Effects

MultiEffect {
    property real amount: 1
    blurEnabled: true
    autoPaddingEnabled: false
    blurMax: 64
    blur: amount
    brightness: -0.08 * amount
    Behavior on amount { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
}
