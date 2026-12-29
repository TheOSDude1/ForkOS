// Senza il modulo di layer-shell: finestra normale a schermo intero.
import QtQuick
import QtQuick.Window

Window {
    width: Screen.width; height: Screen.height
    color: "black"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    visibility: Window.FullScreen
    Modifica { anchors.fill: parent; onClosed: Qt.quit() }
}
