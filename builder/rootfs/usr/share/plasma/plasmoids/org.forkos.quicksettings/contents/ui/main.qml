/*
 * Pannello rapido ForkOS (GPL-3.0-or-later): le icone di stato nella barra
 * aprono le tessere del mockup (Wi-Fi, Bluetooth, Non disturbare, Tema scuro,
 * Stile desktop, Risparmio energia) e i cursori di luminosità e volume.
 * I comandi passano da /usr/libexec/forkos/forkos-qs.
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    toolTipMainText: "Pannello rapido"
    toolTipSubText: "Wi‑Fi, Bluetooth, tema, volume e luminosità"

    property var st: ({})
    property bool panelOpen: false
    property double lastClosed: 0
    onPanelOpenChanged: { if (!panelOpen) { lastClosed = Date.now(); page = "main"; } else refresh(); }

    readonly property string helper: "/usr/libexec/forkos/forkos-qs"
    Loader { id: runner; source: "Runner.qml" }
    Connections {
        target: runner.item
        function onOutput(cmd, out) {
            if (cmd === root.helper + " status") {
                try {
                    var n = JSON.parse(out);
                    // finché il cambio richiesto non è applicato, la tessera resta come l'hai messa
                    for (var k in root.pending) {
                        if (Date.now() > root.pending[k].until || root.valueOf(n, k) === root.pending[k].value) delete root.pending[k];
                        else root.setValue(n, k, root.pending[k].value);
                    }
                    root.st = n;
                } catch (e) { console.warn("ForkOS: stato non valido", e); }
            } else if (cmd === root.batteryCmd) {
                var p = out.trim();
                root.batteryPercent = p === "no" || p === "out" ? p : "in";
            } else if (cmd.indexOf(root.barHelper + " ") === 0) {
                root.handleNet(cmd.substring(root.barHelper.length + 1), out);
            }
        }
    }
    // stile dell'icona della batteria, scelto in Impostazioni > Sfondo e stili
    readonly property bool hasBattery: !!(st.battery && st.battery.available)
    property string batteryPercent: "in"
    readonly property string batteryCmd: "sed -n 's/^BatteryPercent=//p' \"$HOME/.config/forkosrc\" 2>/dev/null; echo"
    Timer { interval: 3000; running: root.hasBattery; repeat: true; triggeredOnStart: true; onTriggered: root.run(root.batteryCmd) }
    function run(cmd) { if (runner.item) runner.item.run(cmd); }
    function refresh() { run(helper + " status"); }
    Timer { interval: (root.panelOpen || root.expanded) ? 2500 : 15000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Timer { id: later; interval: 1200; onTriggered: root.refresh() }

    property var pending: ({})
    function valueOf(s, what) { return what === "dark" ? !!s.dark : !!(s[what] && s[what].on); }
    function setValue(s, what, v) { if (what === "dark") s.dark = v; else if (s[what]) s[what].on = v; }
    function toggle(what, on) {
        // aggiorna subito la tessera, poi chiede lo stato vero
        var s = JSON.parse(JSON.stringify(st));
        setValue(s, what, on);
        pending[what] = { value: on, until: Date.now() + 10000 };
        st = s;
        run(helper + " " + what + " " + (on ? "on" : "off"));
        later.restart();
    }
    function setStyle(mode) {
        var s = JSON.parse(JSON.stringify(st)); s.mode = mode; st = s;
        panelOpen = false;
        run(helper + " style " + mode);
    }
    property string pendingKind: ""
    property int pendingValue: 0
    Timer { id: levelTimer; interval: 120; onTriggered: root.run(root.helper + " " + root.pendingKind + " " + root.pendingValue) }
    function setLevel(kind, v) {
        if (pendingKind !== "" && pendingKind !== kind) levelTimer.triggered();
        pendingKind = kind; pendingValue = Math.round(v);
        if (!levelTimer.running) levelTimer.start();
    }
    // ---------- pagina Wi-Fi (tenendo premuto la tessera) ----------
    readonly property string barHelper: "/usr/libexec/forkos/forkos-bar"
    property string page: "main"
    property var net: ({})
    property string netMessage: ""
    property string busy: ""
    property string askFor: ""
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function bar(args) { run(barHelper + " " + args); }
    function refreshNet() { bar("net"); }
    function openWifiPage() { page = "wifi"; netMessage = ""; askFor = ""; refreshNet(); }
    Timer { interval: 3000; running: root.page === "wifi" && (root.panelOpen || root.expanded); repeat: true; onTriggered: root.refreshNet() }
    function handleNet(a, out) {
        var r = null;
        try { r = JSON.parse(out); } catch (e) {}
        if (a === "net") { if (r) net = r; return; }
        if (a.indexOf("connect ") === 0) {
            busy = "";
            if (r && r.ok) { netMessage = ""; askFor = ""; }
            else if (r && r.needPassword) netMessage = "Password errata o mancante.";
            else netMessage = "Connessione non riuscita.";
        }
        refreshNet(); refresh();
    }
    function setWifi(on) {
        var n = JSON.parse(JSON.stringify(net)); n.wifiOn = on; if (!on) n.networks = []; net = n;
        toggle("wifi", on); later2.restart();
    }
    Timer { id: later2; interval: 2500; onTriggered: root.refreshNet() }
    function setAirplane(on) { var n = JSON.parse(JSON.stringify(net)); n.airplane = on; net = n; bar("airplane " + (on ? "on" : "off")); }
    function connectTo(n, password) {
        netMessage = "";
        if (n.active) { bar("disconnect " + q(n.ssid)); return; }
        if (n.secure && !n.known && (password === undefined || password === "")) { askFor = n.ssid; return; }
        busy = n.ssid;
        bar("connect " + q(n.ssid) + (password ? " " + q(password) : ""));
    }
    function openApp(cmd) { panelOpen = false; root.expanded = false; run(cmd); }

    function openSettings() { panelOpen = false; root.expanded = false; run("forkos-impostazioni"); }

    // Non disturbare
    Loader { id: dnd; source: "Dnd.qml" }
    readonly property bool dndReady: dnd.status === Loader.Ready
    readonly property bool dndOn: dndReady && dnd.item.active
    function setDnd(on) { if (dndReady) dnd.item.set(on); }

    // finestra propria (senza alone sulla barra); se non si carica, popup standard
    Loader {
        id: win
        source: "QSWindow.qml"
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

    compactRepresentation: MouseArea {
        id: btn
        Layout.minimumWidth: icons.implicitWidth + 14
        Layout.preferredWidth: Layout.minimumWidth
        hoverEnabled: true
        cursorShape: Qt.ArrowCursor
        onClicked: root.togglePanel()
        Rectangle {
            anchors.fill: parent; anchors.topMargin: 3; anchors.bottomMargin: 3
            radius: height / 2
            color: Kirigami.Theme.textColor
            opacity: root.panelOpen ? 0.12 : (btn.containsMouse ? 0.06 : 0)
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Row {
            id: icons
            anchors.centerIn: parent
            spacing: 8
            readonly property int s: Math.min(16, Math.round(btn.height * 0.6))
            Kirigami.Icon {
                width: icons.s; height: icons.s
                source: root.st.wifi && root.st.wifi.name !== "" ? (root.st.wifi.name.indexOf("Cavo") === 0 ? "network-wired-symbolic" : "network-wireless-symbolic")
                        : "network-wireless-disconnected-symbolic"
            }
            Kirigami.Icon {
                width: icons.s; height: icons.s
                source: !root.st.volume ? "audio-volume-medium-symbolic"
                        : root.st.volume.muted || root.st.volume.value === 0 ? "audio-volume-muted-symbolic"
                        : root.st.volume.value < 34 ? "audio-volume-low-symbolic"
                        : root.st.volume.value < 67 ? "audio-volume-medium-symbolic" : "audio-volume-high-symbolic"
            }
            BatteryIcon {
                visible: root.hasBattery
                anchors.verticalCenter: parent.verticalCenter
                size: icons.s
                level: root.hasBattery ? root.st.battery.value : 0
                charging: root.hasBattery && root.st.battery.charging
                percent: root.batteryPercent
                ink: Kirigami.Theme.textColor
            }
        }
    }

    fullRepresentation: QSPanel {
        ctl: root
        framed: false
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight
        Layout.minimumWidth: implicitWidth
        Layout.minimumHeight: implicitHeight
    }
}
