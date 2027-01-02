/*
 * Menu della barra ForkOS (GPL-3.0-or-later), nello stile del Centro di
 * controllo (anteprima approvata: docs/mockups/forkos-menu-barra-b.html).
 * Un solo pacchetto, quattro tipi scelti con la voce "kind":
 *   calendar      orologio nella barra + calendario e promemoria
 *   network       icona di rete + Wi-Fi, reti, Ethernet, modalità aereo
 *   devices       icona dei dischi (solo se ce ne sono) + espelli / apri
 *   notifications campanella + elenco notifiche e Non disturbare
 *                 (e le notifiche a comparsa ForkOS, vedi Popups.qml)
 *   stato         freccetta + app in background, Schermi e KDE Connect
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
    // nessun disco collegato: il pannello nasconde del tutto l'icona
    readonly property bool hideMe: !panelOpen && (kind === "devices" ? devs.length === 0 : kind === "battery" ? !batt.available : false)
    Plasmoid.status: hideMe ? PlasmaCore.Types.HiddenStatus : PlasmaCore.Types.ActiveStatus

    toolTipMainText: kind === "calendar" ? now.toLocaleDateString(Qt.locale("it_IT"), "dddd d MMMM yyyy")
                   : kind === "network" ? "Reti" : kind === "devices" ? "Dischi e dispositivi"
                   : kind === "stato" ? "Stato" : kind === "battery" ? "Batteria" : kind === "weather" ? "Meteo" : "Notifiche"
    toolTipSubText: kind === "network" ? netSummary : kind === "battery" ? batteryText
                  : kind === "weather" ? (wx.temp !== undefined ? wx.city + ", " + wx.temp + "° " + wx.text : "")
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

    // ---------- stato (app in background, schermi, KDE Connect) ----------
    readonly property string statoHelper: "/usr/libexec/forkos/forkos-stato"
    function stato(args) { run(statoHelper + " " + args); }
    property var apps: []
    property var screens: ({ outputs: [], mode: "" })
    property var phones: []
    property string statoPage: "main"
    property string statoMessage: ""
    property var menuApp: null
    property var menuStack: []          // pila dei sottomenu aperti
    readonly property var menuItems: menuStack.length ? menuStack[menuStack.length - 1] : []
    property bool menuLoading: false
    function refreshStato(all) { stato("apps"); stato("phones"); if (all) stato("screens"); }
    function activateApp(a) { closePanel(); stato("activate " + q(a.service) + " " + q(a.path)); }
    function openAppMenu(a) {
        menuApp = a; menuStack = []; statoPage = "menu";
        if (a.menu === "") return;
        menuLoading = true;
        stato("menu " + q(a.service) + " " + q(a.menu));
    }
    function menuBack() {
        if (menuStack.length > 1) { var m = menuStack.slice(); m.pop(); menuStack = m; return; }
        statoPage = "main";
    }
    function menuPick(it) {
        if (it.children) { var m = menuStack.slice(); m.push(it.children); menuStack = m; return; }
        stato("event " + q(menuApp.service) + " " + q(menuApp.menu) + " " + it.id);
        closePanel();
    }
    function openScreens() { statoPage = "screens"; stato("screens"); }
    function setScreenMode(m) {
        var s = JSON.parse(JSON.stringify(screens)); s.mode = m; screens = s;      // subito acceso, poi conferma
        stato("screenmode " + m);
    }
    // uno schermo lasciato nello schema: si attacca al bordo più vicino dell'altro
    function dropScreen(outs, i, x, y) {
        var me = outs[i], best = null, bd = 1e12;
        for (var j = 0; j < outs.length; j++) {
            if (j === i) continue;
            var o = outs[j];
            var cands = [[o.x - me.w, y], [o.x + o.w, y], [x, o.y - me.h], [x, o.y + o.h]];
            for (var k = 0; k < cands.length; k++) {
                var c = cands[k];
                // lungo il bordo resta dov'è, ma senza staccarsi dall'altro schermo
                if (k < 2) c[1] = Math.max(o.y - me.h + 40, Math.min(o.y + o.h - 40, c[1]));
                else c[0] = Math.max(o.x - me.w + 40, Math.min(o.x + o.w - 40, c[0]));
                var d = Math.pow(c[0] - x, 2) + Math.pow(c[1] - y, 2);
                if (d < bd) { bd = d; best = c; }
            }
        }
        if (!best) return;
        // vicino all'allineamento in alto/a sinistra: si allinea
        var ref = outs[i === 0 ? 1 : 0];
        if (Math.abs(best[1] - ref.y) < 120) best[1] = ref.y;
        if (Math.abs(best[0] - ref.x) < 120) best[0] = ref.x;
        var s = JSON.parse(JSON.stringify(screens)), args = [];
        for (var n = 0; n < s.outputs.length; n++) {
            var oo = s.outputs[n];
            if (oo.name === me.name) { oo.x = Math.round(best[0]); oo.y = Math.round(best[1]); }
            if (oo.enabled) args.push(q(oo.name + ":" + oo.x + ":" + oo.y));
        }
        screens = s;
        stato("arrange " + args.join(" "));
    }
    function phoneAction(id, action) {
        statoMessage = "";
        if (action === "app" || action === "sms" || action === "share") closePanel();
        stato("phone " + q(id) + " " + action);
    }

    // ---------- batteria e meteo (elementi facoltativi della barra) ----------
    property var batt: ({ available: false, value: 0, charging: false })
    property string battPercent: "in"
    readonly property string batteryText: !batt.available ? "Nessuna batteria" : batt.value + "%" + (batt.charging ? ", in carica" : "")
    readonly property string battCmd: "/usr/libexec/forkos/forkos-qs status"
    property var wx: ({})
    property string city: ""
    readonly property string prefCmd: "sed -n '/^\\[\\(Widgets\\|Style\\)\\]/,/^\\[/p' \"$HOME/.config/forkosrc\" 2>/dev/null; echo"
    function refreshWeather() { run("/usr/libexec/forkos/forkos-meteo " + q(city || "Roma")); }
    onCityChanged: if (kind === "weather") refreshWeather()
    Timer { interval: 5000; repeat: true; triggeredOnStart: true; running: root.kind === "battery" || root.kind === "weather"; onTriggered: root.run(root.prefCmd) }
    Timer { interval: 20000; repeat: true; triggeredOnStart: true; running: root.kind === "battery"; onTriggered: root.run(root.battCmd) }
    Timer { interval: 20 * 60 * 1000; repeat: true; running: root.kind === "weather"; onTriggered: root.refreshWeather() }

    function handle(cmd, out) {
        if (cmd === prefCmd) {
            var m = out.match(/^BatteryPercent=(no|in|out)$/m), c = out.match(/^City=(.+)$/m);
            battPercent = m ? m[1] : "in";
            city = c ? c[1].trim() : "Roma";
            return;
        }
        var r = parse(out);
        if (cmd === battCmd) { if (r && r.battery) batt = r.battery; return; }
        if (cmd.indexOf("forkos-meteo") >= 0) { if (r) wx = r; return; }
        if (cmd.indexOf(statoHelper) === 0) { handleStato(cmd.substring(statoHelper.length + 1), r); return; }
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

    function handleStato(a, r) {
        if (a === "apps") { if (r) apps = r.apps || []; }
        else if (a === "screens") { if (r) screens = r; }
        else if (a === "phones") { if (r) phones = r.phones || []; }
        else if (a.indexOf("menu ") === 0) { menuLoading = false; menuStack = r && r.items ? [r.items] : []; }
        else if (a.indexOf("screenmode ") === 0 || a.indexOf("arrange ") === 0) {
            statoMessage = r && r.ok ? "" : "Impossibile cambiare gli schermi.";
            stato("screens");
        } else if (a.indexOf("phone ") === 0) {
            if (r && !r.ok && !r.cancelled) statoMessage = "Il telefono non risponde.";
            else if (a.endsWith(" ring")) statoMessage = "Il telefono sta squillando.";
            else if (a.endsWith(" clip")) statoMessage = "Appunti inviati al telefono.";
        } else if (a.indexOf("activate ") === 0 && r && !r.ok) {
            statoMessage = "L'app non risponde.";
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
    // "Apri nel file manager": il disco, non la Home
    function openDevs() {
        var on = devs.filter(d => d.mounted);
        if (devs.length === 1 || on.length === 0) { if (devs.length) openDev(devs[0]); else openApp("dolphin"); return; }
        openApp("dolphin " + on.map(d => q(d.mountpoint)).join(" "));      // più dischi: una scheda per ciascuno
    }
    function ejectDev(d) { devMessage = ""; busy = d.disk; bar("eject " + q(d.disk)); }

    // ---------- notifiche ----------
    Loader { id: notif; source: root.kind === "notifications" ? "Notif.qml" : "" }
    Loader {
        id: popups
        source: root.kind === "notifications" ? "Popups.qml" : ""
        onLoaded: item.containment = Qt.binding(() => Plasmoid.containment)
        onStatusChanged: if (status === Loader.Error) console.warn("forkos-barmenu: notifiche a comparsa non caricate")
    }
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
        running: root.kind === "network" || root.kind === "devices" || (root.kind === "stato" && root.panelOpen)
        repeat: true; triggeredOnStart: true
        onTriggered: root.kind === "network" ? root.refreshNet() : root.kind === "stato" ? root.refreshStato() : root.refreshDevs()
    }

    // ---------- apertura del menu ----------
    property bool panelOpen: false
    property double lastClosed: 0
    onPanelOpenChanged: {
        if (!panelOpen) { lastClosed = Date.now(); askFor = ""; netMessage = ""; devMessage = ""; statoMessage = ""; statoPage = "main"; return; }
        if (kind === "stato") refreshStato(true);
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
        readonly property bool hide: root.hideMe
        // Plasma ignora "visible" qui: larghezza 0 e icona trasparente
        enabled: !hide
        opacity: hide ? 0 : 1
        clip: hide
        Layout.minimumWidth: hide ? 0 : content.implicitWidth + 14
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        hoverEnabled: true
        cursorShape: Qt.ArrowCursor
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
            implicitWidth: root.kind === "calendar" ? clock.implicitWidth : root.kind === "battery" ? battIcon.implicitWidth
                         : root.kind === "weather" ? s + 5 + wxText.implicitWidth : s + (badge.visible ? 4 : 0)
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
                                         : root.now.toLocaleDateString(Qt.locale("it_IT"), "ddd d MMM") + "  " + Qt.formatTime(root.now, "HH:mm")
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
            // stato: una freccetta che si gira quando il pannello è aperto
            Canvas {
                id: chevron
                visible: root.kind === "stato"
                anchors.centerIn: parent
                width: 12; height: 12
                rotation: root.panelOpen ? 180 : 0
                Behavior on rotation { SpringAnimation { spring: 4; damping: 0.35 } }
                property color ink: Kirigami.Theme.textColor
                onInkChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d");
                    c.reset();
                    c.strokeStyle = ink; c.lineWidth = 1.8; c.lineCap = "round"; c.lineJoin = "round";
                    c.beginPath(); c.moveTo(2, 4.5); c.lineTo(6, 8.5); c.lineTo(10, 4.5); c.stroke();
                }
            }
            BatteryIcon {
                id: battIcon
                visible: root.kind === "battery"
                anchors.centerIn: parent
                level: root.batt.value; charging: root.batt.charging; percent: root.battPercent
                ink: Kirigami.Theme.textColor; size: 14
            }
            Kirigami.Icon {
                visible: root.kind === "weather"
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                width: content.s; height: content.s
                source: root.wx.icon || "weather-none-available"
            }
            Text {
                id: wxText
                visible: root.kind === "weather"
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                text: root.wx.temp !== undefined ? root.wx.temp + "°" : "—"
                font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Medium; color: Kirigami.Theme.textColor
            }
            Kirigami.Icon {
                visible: ["network", "devices", "notifications"].indexOf(root.kind) >= 0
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
