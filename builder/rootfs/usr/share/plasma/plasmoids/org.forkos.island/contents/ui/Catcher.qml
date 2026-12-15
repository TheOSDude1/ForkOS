// Superficie trasparente sopra il desktop e sotto le finestre (layer-shell,
// strato "bottom"), presente solo mentre l'isola è aperta: un clic sul desktop
// la chiude. Il clic su un'altra finestra la chiude già togliendole il fuoco.
// Caricata con un Loader: se il modulo di layer-shell manca non succede nulla.
import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell

Window {
    id: w
    signal clicked()
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
    width: Screen.width
    height: Screen.height
    visible: false
    LayerShell.Window.scope: "forkos-island-catcher"
    LayerShell.Window.layer: LayerShell.Window.LayerBottom
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.activateOnShow: false
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: w.clicked()
    }
}
