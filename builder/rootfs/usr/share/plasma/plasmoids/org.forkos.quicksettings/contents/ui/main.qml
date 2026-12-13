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
    onPanelOpenChanged: { if (!panelOpen) lastClosed = Date.now(); else refresh(); }

    readonly property string helper: "/usr/libexec/forkos/forkos-qs"
    Loader { id: runner; source: "Runner.qml" }
    Connections {
        target: runner.item
        function onOutput(cmd, out) {
            if (cmd === root.helper + " status") {
                try { root.st = JSON.parse(out); } catch (e) { console.warn("ForkOS: stato non valido", e); }
            }
        }
    }
    function run(cmd) { if (runner.item) runner.item.run(cmd); }
    function refresh() { run(helper + " status"); }
    Timer { interval: (root.panelOpen || root.expanded) ? 2500 : 15000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Timer { id: later; interval: 1200; onTriggered: root.refresh() }

    function toggle(what, on) {
        // aggiorna subito la tessera, poi chiede lo stato vero
        var s = JSON.parse(JSON.stringify(st));
        if (what === "dark") s.dark = on;
        else if (s[what]) s[what].on = on;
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
    function openSettings() { panelOpen = false; root.expanded = false; run("systemsettings"); }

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
        cursorShape: Qt.PointingHandCursor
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
            Kirigami.Icon {
                visible: !!(root.st.battery && root.st.battery.available)
                width: icons.s; height: icons.s
                source: !root.st.battery ? "" : root.st.battery.charging ? "battery-good-charging-symbolic"
                        : root.st.battery.value < 15 ? "battery-caution-symbolic"
                        : root.st.battery.value < 50 ? "battery-low-symbolic" : "battery-good-symbolic"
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
