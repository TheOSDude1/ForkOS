// La forma nera che passa dalla pillola all'isola (approvato:
// docs/mockups/forkos-island-morph.html). "from" è il rettangolo della pillola,
// "to" quello dell'isola, entrambi nelle coordinate del genitore; "t" va da 0
// (pillola) a 1 (isola) e può superare 1 per il rimbalzo. Il contenuto va messo
// in un figlio con x/y = contentX/contentY e opacità = contentOpacity.
import QtQuick

Rectangle {
    id: m
    property rect from: Qt.rect(0, 0, 40, 24)
    property rect to: Qt.rect(0, 0, 340, 150)
    property real t: 0
    property real fullRadius: 30
    readonly property real k: Math.max(0, t)
    readonly property real k1: Math.min(1, k)

    x: from.x + (to.x - from.x) * k
    y: from.y + (to.y - from.y) * k
    width: Math.max(1, from.width + (to.width - from.width) * k)
    height: Math.max(1, from.height + (to.height - from.height) * k)
    radius: Math.min(height / 2, from.height / 2 + (fullRadius - from.height / 2) * k1)
    antialiasing: true
    clip: true
    // all'inizio la forma compare sopra la pillola sfumando: il contenuto della
    // pillola si dissolve invece di sparire di colpo (e al contrario in chiusura)
    opacity: Math.min(1, k * 7)
    visible: k > 0.001

    // dove sta il contenuto dell'isola, dentro la forma
    readonly property real contentX: to.x - x
    readonly property real contentY: to.y - y
    // il contenuto compare quando la forma è già grande, e sparisce per primo
    readonly property real contentOpacity: Math.max(0, Math.min(1, (k - 0.55) / 0.35))
}
