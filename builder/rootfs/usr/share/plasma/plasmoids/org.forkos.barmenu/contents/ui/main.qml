/*
 * Menu della barra ForkOS (GPL-3.0-or-later), nello stile del Centro di
 * controllo (anteprima approvata: docs/mockups/forkos-menu-barra-b.html).
 * Un solo pacchetto, quattro tipi scelti con la voce "kind":
 *   calendar      orologio nella barra + calendario e promemoria
 *   network       icona di rete + Wi-Fi, reti, Ethernet, modalità aereo
 *   devices       icona dei dischi (solo se ce ne sono) + espelli / apri
 *   notifications campanella + elenco notifiche e Non disturbare
 * I comandi passano da /usr/libexec/forkos/forkos-bar; i moduli di Plasma più
 * delicati sono caricati con Loader, così il widget resta sempre visibile.
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    readonly property string kind: Plasmoid.configuration.kind || "calendar"
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    toolTipMainText: kind === "calendar" ? Qt.formatDate(now, "dddd d MMMM yyyy")
                   : kind === "network" ? "Reti" : kind === "devices" ? "Dischi e dispositivi" : "Notifiche"
    toolTipSubText: kind === "network" ? netSummary
                  : kind === "notifications" ? (notifCount > 0 ? notifCount + " notifiche" : "Nessuna notifica nuova") : ""

    // ---------- comandi ----------
    readonly property string helper: "/usr/libexec/forkos/forkos-bar"
    Loader { id: runner; source: "Runner.qml" }
    Connections {
        target: runner.item
        function onOutput(cmd, out) { root.handle(cmd, out); }
    }
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function run(cmd) { if (runner.item) runner.item.run(cmd); }
    function bar(args) { run(helper + " " + args); }
    function parse(out) { try { return JSON.parse(out); } catch (e) { return null; } }

    property var net: ({})
    property var devs: []
    property var reminders: []
    property string netMessage: ""
    property string devMessage: ""
    property string busy: ""            // SSID o disco su cui si sta lavorando

    function handle(cmd, out) {
        var r = parse(out);
        var a = cmd.substring(helper.length + 1);
        if (a === "net") { if (r) net = r; }
        else if (a === "devices") { if (r) devs = r.devices || []; }
        else if (a === "reminders") { if (r) reminders = r.reminders || []; }
        else if (a.indexOf("connect ") === 0) {
            busy = "";
            if (r && r.ok) { netMessage = ""; askFor = ""; }
            else if (r && r.needPassword) netMessage = "Password errata o mancante.";
            else netMessage = "Connessione non riuscita.";
            refreshNet();
        } else if (a.indexOf("disconnect ") === 0 || a.indexOf("wifi ") === 0 || a.indexOf("airplane ") === 0) {
            refreshNet();
        } else if (a.indexOf("mount ") === 0) {
            busy = "";
            if (r && r.ok) run("xdg-open " + q(r.mountpoint)); else devMessage = "Impossibile aprire il dispositivo.";
            refreshDevs();
        } else if (a.indexOf("eject ") === 0) {
            busy = "";
            devMessage = r && r.ok ? "Ora puoi scollegare il dispositivo." : (r && r.error ? r.error : "Espulsione non riuscita.");
            refreshDevs();
        }
    }

    // ---------- reti ----------
    property string askFor: ""          // rete per cui si chiede la password
    function refreshNet() { bar("net"); }
    function setWifi(on) { var n = JSON.parse(JSON.stringify(net)); n.wifiOn = on; if (!on) n.networks = []; net = n; bar("wifi " + (on ? "on" : "off")); }
    function setAirplane(on) { var n = JSON.parse(JSON.stringify(net)); n.airplane = on; net = n; bar("airplane " + (on ? "on" : "off")); }
    function connectTo(n, password) {
        netMessage = "";
        if (n.active) { bar("disconnect " + q(n.ssid)); return; }
        if (n.secure && !n.known && (password === undefined || password === "")) { askFor = n.ssid; return; }
        busy = n.ssid;
        bar("connect " + q(n.ssid) + (password ? " " + q(password) : ""));
    }
    readonly property string netSummary: {
        if (!net.wifiDevice && !net.ethernet) return "";
        if (net.ethernet && net.ethernet.connected) return "Ethernet collegata";
        var act = (net.networks || []).filter(n => n.active);
        return act.length ? "Wi‑Fi: " + act[0].ssid : (net.wifiOn ? "Non connesso" : "Wi‑Fi disattivo");
    }
    readonly property string netIcon: {
        if (net.airplane) return "network-flightmode-on-symbolic";
        if (net.ethernet && net.ethernet.connected) return "network-wired-symbolic";
        var act = (net.networks || []).filter(n => n.active);
        if (!act.length) return net.wifiDevice ? "network-wireless-disconnected-symbolic" : "network-wired-disconnected-symbolic";
        var s = act[0].signal;
        return s > 75 ? "network-wireless-signal-excellent-symbolic" : s > 50 ? "network-wireless-signal-good-symbolic"
             : s > 25 ? "network-wireless-signal-ok-symbolic" : "network-wireless-signal-weak-symbolic";
    }

    // ---------- dispositivi ----------
    function refreshDevs() { bar("devices"); }
    function openDev(d) {
        devMessage = "";
        if (d.mounted) { run("xdg-open " + q(d.mountpoint)); panelOpen = false; return; }
        busy = d.path; bar("mount " + q(d.path));
    }
    function ejectDev(d) { devMessage = ""; busy = d.disk; bar("eject " + q(d.disk)); }

    // ---------- notifiche ----------
    Loader { id: notif; source: root.kind === "notifications" ? "Notif.qml" : "" }
    readonly property var notifItem: notif.item
    readonly property var notifModel: notif.item ? notif.item.model : null
    readonly property int notifCount: notif.item ? notif.item.count : 0
    readonly property bool dndOn: notif.item ? notif.item.dnd : false
    function setDnd(on) { if (notif.item) notif.item.setDnd(on); }

    // ---------- tempo ----------
    property date now: new Date()
    Timer { interval: 1000; running: root.kind === "calendar" || (root.kind === "notifications" && root.panelOpen); repeat: true; onTriggered: root.now = new Date() }

    // aggiornamenti: veloci a menu aperto, lenti a menu chiuso
    Timer {
        interval: root.panelOpen ? 3000 : (root.kind === "devices" ? 4000 : 20000)
        running: root.kind === "network" || root.kind === "devices"
        repeat: true; triggeredOnStart: true
        onTriggered: root.kind === "network" ? root.refreshNet() : root.refreshDevs()
    }

    // ---------- apertura del menu ----------
    property bool panelOpen: false
    property double lastClosed: 0
    onPanelOpenChanged: {
        if (!panelOpen) { lastClosed = Date.now(); askFor = ""; netMessage = ""; devMessage = ""; return; }
        if (kind === "network") refreshNet();
        else if (kind === "devices") refreshDevs();
        else if (kind === "calendar") bar("reminders");
    }
    function closePanel() { panelOpen = false; root.expanded = false; }
    function openApp(cmd) { closePanel(); run(cmd); }

    Loader {
        id: win
        source: "BMWindow.qml"
        onLoaded: {
            item.root = root;
            item.edge = Qt.binding(() => Plasmoid.location);
            item.visualParent = Qt.binding(() => root.compactRepresentationItem);
        }
    }
    function togglePanel() {
        if (win.status !== Loader.Ready) { root.expanded = !root.expanded; return; }
        if (!panelOpen && Date.now() - lastClosed < 300) return;
        panelOpen = !panelOpen;
    }

    // ---------- nella barra ----------
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool bottomBar: Plasmoid.location === PlasmaCore.Types.BottomEdge

    compactRepresentation: MouseArea {
        id: btn
        readonly property bool hide: root.kind === "devices" && root.devs.length === 0 && !root.panelOpen
        visible: !hide
        Layout.minimumWidth: hide ? 0 : content.implicitWidth + 14
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePanel()
        Rectangle {
            anchors.fill: parent; anchors.topMargin: 3; anchors.bottomMargin: 3
            radius: Math.min(height / 2, 10)
            color: Kirigami.Theme.textColor
            opacity: root.panelOpen ? 0.12 : (btn.containsMouse ? 0.06 : 0)
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Item {
            id: content
            anchors.centerIn: parent
            readonly property int s: Math.min(16, Math.round(btn.height * 0.6))
            implicitWidth: root.kind === "calendar" ? clock.implicitWidth : s + (badge.visible ? 4 : 0)
            implicitHeight: btn.height
            // orologio: una riga nella barra in alto, ora e data su due righe nella taskbar alta
            Column {
                id: clock
                visible: root.kind === "calendar"
                anchors.centerIn: parent
                readonly property bool twoLines: root.bottomBar && btn.height >= 36
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: clock.twoLines ? Qt.formatTime(root.now, "HH:mm")
                                         : Qt.formatDate(root.now, "ddd d MMM") + "  " + Qt.formatTime(root.now, "HH:mm")
                    font.family: "Inter"; font.pixelSize: clock.twoLines ? 13 : 13; font.weight: Font.Medium
                    color: Kirigami.Theme.textColor
                }
                Text {
                    visible: clock.twoLines
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDate(root.now, "dd/MM/yyyy")
                    font.family: "Inter"; font.pixelSize: 11
                    color: Kirigami.Theme.textColor; opacity: 0.8
                }
            }
            Kirigami.Icon {
                visible: root.kind !== "calendar"
                anchors.centerIn: parent
                width: content.s; height: content.s
                source: root.kind === "network" ? root.netIcon
                      : root.kind === "devices" ? "drive-removable-media-symbolic"
                      : root.dndOn ? "notifications-disabled-symbolic" : "notification-inactive-symbolic"
            }
            Rectangle {
                id: badge
                visible: root.kind === "notifications" && root.notifCount > 0 && !root.dndOn
                width: 7; height: 7; radius: 3.5
                color: Kirigami.Theme.highlightColor
                x: content.width / 2 + content.s / 2 - 5
                y: content.height / 2 - content.s / 2 - 1
            }
        }
    }

    fullRepresentation: Panel {
        ctl: root
        framed: false
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight
        Layout.minimumWidth: implicitWidth
        Layout.minimumHeight: implicitHeight
    }
}
