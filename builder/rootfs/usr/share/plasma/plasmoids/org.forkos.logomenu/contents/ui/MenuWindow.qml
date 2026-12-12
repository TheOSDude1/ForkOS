// Finestra del menu ForkOS (sfondo vetro del tema Plasma).
import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: dlg
    property var menuRoot
    property int edge: 3
    location: edge
    type: PlasmaCore.Dialog.PopupMenu
    hideOnWindowDeactivate: true
    flags: Qt.WindowStaysOnTopHint
    visible: menuRoot ? menuRoot.menuOpen : false
    onVisibleChanged: if (!visible && menuRoot) menuRoot.menuOpen = false
    mainItem: MenuContent {
        menuRoot: dlg.menuRoot
        width: 240
        height: implicitHeight
    }
}
