// Strato sopra tutto lo schermo (layer-shell), come la Fork Island aperta.
import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell

Window {
    id: w
    width: Screen.width; height: Screen.height
    color: "transparent"
    flags: Qt.FramelessWindowHint
    visible: false
    LayerShell.Window.scope: "forkos-modifica"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityExclusive
    Modifica { anchors.fill: parent; onClosed: Qt.quit() }
    Component.onCompleted: visible = true
}
