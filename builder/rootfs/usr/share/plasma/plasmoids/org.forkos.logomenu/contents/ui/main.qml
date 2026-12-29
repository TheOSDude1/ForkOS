/*
 * Menu ForkOS (GPL-3.0-or-later): il logo nella barra in alto apre un piccolo
 * menu come nel design system (Informazioni, Impostazioni, Centro software,
 * Sospendi, Riavvia, Spegni, Termina sessione).
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    toolTipMainText: "ForkOS"
    toolTipSubText: "Informazioni, impostazioni e spegnimento"

    Loader { id: runner; source: "Runner.qml" }
    function run(cmd) {
        root.expanded = false;
        root.menuOpen = false;
        if (runner.item) runner.item.run(cmd);
    }
    // tasto destro sulla barra: "Modifica barra e dock" al posto delle voci di KDE
    Loader {
        source: "EditHook.qml"
        onLoaded: item.run.connect((c) => { if (runner.item) runner.item.run(c); })
        onStatusChanged: if (status === Loader.Error) console.warn("forkos-logomenu: menu ForkOS non caricato")
    }
    // Riavvia/Spegni/Termina: schermata di Plasma con le opzioni (org.kde.LogoutPrompt).
    // Al primo clic il servizio non è ancora avviato e la richiesta andava persa
    // (serviva un secondo clic): prima lo si avvia e si aspetta la chiusura del menu.
    function prompt(what) {
        return "sh -c 'sleep 0.25; "
             + "dbus-send --session --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.StartServiceByName string:org.kde.LogoutPrompt uint32:0 >/dev/null 2>&1; "
             + "for i in 1 2 3 4 5 6 7 8 9 10; do "
             + "dbus-send --session --print-reply --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt." + what + " >/dev/null 2>&1 && exit 0; sleep 0.3; done; "
             + "exit 1' # " + what
    }

    compactRepresentation: MouseArea {
        Layout.minimumWidth: height * 1.3
        Layout.preferredWidth: Layout.minimumWidth
        hoverEnabled: true
        cursorShape: Qt.ArrowCursor
        onClicked: root.toggleMenu()
        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: 6
            color: Kirigami.Theme.textColor
            opacity: root.menuOpen || root.expanded ? 0.12 : (parent.containsMouse ? 0.06 : 0)
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(parent.height * 0.62); height: width
            source: "forkos-symbolic"
        }
    }

    // Il menu si apre in una finestra propria (MenuWindow.qml): così la barra non
    // evidenzia il logo con l'alone blu dei widget aperti. Se non si carica,
    // si usa il popup standard di Plasma.
    property bool menuOpen: false
    property double lastClosed: 0
    onMenuOpenChanged: if (!menuOpen) lastClosed = Date.now()
    Loader {
        id: menuWindow
        source: "MenuWindow.qml"
        onLoaded: {
            item.menuRoot = root;
            item.edge = Qt.binding(() => Plasmoid.location);
            item.visualParent = Qt.binding(() => root.compactRepresentationItem);
        }
    }
    function toggleMenu() {
        if (menuWindow.status !== Loader.Ready) { root.expanded = !root.expanded; return; }
        if (!menuOpen && Date.now() - lastClosed < 300) return;
        menuOpen = !menuOpen;
    }

    fullRepresentation: MenuContent { menuRoot: root }
}
