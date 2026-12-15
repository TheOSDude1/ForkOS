/*
 * Impostazioni ForkOS (GPL-3.0-or-later).
 * Anteprima approvata: docs/mockups/forkos-controlli-impostazioni.html
 * La barra a sinistra resta sempre uguale; i sottomenu si aprono nella parte
 * grande con "‹ Indietro". Le opzioni avanzate di KDE: "Altre impostazioni".
 */
import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Dialogs

Window {
    id: win
    title: "Impostazioni"
    visible: true
    width: 980; height: 660
    minimumWidth: 760; minimumHeight: 480

    // ---------- colori ----------
    SystemPalette { id: pal; colorGroup: SystemPalette.Active }
    readonly property bool dark: pal.window.hslLightness < 0.5
    property color accent: pal.highlight
    readonly property color bg: dark ? "#16181e" : "#fcfcfe"
    readonly property color side: dark ? "#1d2027" : "#f1f3f7"
    readonly property color group: dark ? "#1f2229" : "#f3f4f7"
    readonly property color line: dark ? Qt.rgba(1, 1, 1, 0.07) : "#e6e9ef"
    readonly property color ink: dark ? "#eceef3" : "#15171c"
    readonly property color ink2: dark ? "#8a909c" : "#6b7280"
    readonly property color chip: dark ? "#2a2e37" : "#e8ebf1"
    readonly property color card: dark ? "#262a33" : "#ffffff"
    readonly property color tint: Qt.rgba(accent.r, accent.g, accent.b, dark ? 0.26 : 0.16)
    color: bg
    readonly property var accents: ["#2563EB", "#7C3AED", "#DB2777", "#DC2626", "#EA580C", "#CA8A04", "#16A34A", "#0891B2", "#475569"]

    // ---------- stato ----------
    property var info: ({})
    property var prefs: ({})
    property var status: ({})
    property var net: ({ networks: [] })
    property var bt: ({ devices: [] })
    property var screensList: []
    property var sinksList: []
    property var walls: []
    property string message: ""
    property string busyTag: ""

    function refreshPrefs() { prefs = JSON.parse(sys.prefs()); }
    function cmd(tag, args) { sys.call(tag, JSON.stringify(args)); }
    function ask(tag, args) { sys.ask(tag, JSON.stringify(args)); }
    function say(t) { message = t; msgTimer.restart(); }
    Timer { id: msgTimer; interval: 3500; onTriggered: win.message = "" }

    Connections {
        target: sys
        function onResult(tag, out) {
            var r = {};
            try { r = JSON.parse(out); } catch (e) { r = {}; }
            if (tag === "net") win.net = r;
            else if (tag === "bt") win.bt = r;
            else if (tag === "status") win.status = r;
            else if (tag === "screens") win.screensList = r.screens || [];
            else if (tag === "sinks") win.sinksList = r.sinks || [];
            else if (tag === "connect") {
                win.busyTag = "";
                if (r.ok) { win.say("Connesso"); pwSheet.ssid = ""; }
                else if (r.needPassword) { pwSheet.error = "Password errata o mancante"; }
                else win.say("Connessione non riuscita");
                win.cmd("net", ["/usr/libexec/forkos/forkos-bar", "net"]);
            }
            else if (tag === "refreshNet") win.cmd("net", ["/usr/libexec/forkos/forkos-bar", "net"]);
            else if (tag === "refreshBt") win.ask("bt", ["bt"]);
            else if (tag === "refreshStatus") win.cmd("status", ["/usr/libexec/forkos/forkos-qs", "status"]);
            else if (tag === "refreshScreens") win.ask("screens", ["screens"]);
            else if (tag === "refreshSinks") win.ask("sinks", ["sinks"]);
            else if (tag === "style") { win.refreshPrefs(); }
        }
    }

    Component.onCompleted: {
        info = JSON.parse(sys.info());
        refreshPrefs();
        cmd("status", ["/usr/libexec/forkos/forkos-qs", "status"]);
        var p = startPage.toLowerCase();
        for (var i = 0; i < cats.length; i++) if (cats[i] && cats[i].id === p) { go(p); return; }
        go("wifi");
    }

    // ---------- categorie ----------
    readonly property var cats: [
        { id: "wifi", name: "Wi-Fi", color: "#2563EB", glyph: "wifi", keys: "rete internet wireless" },
        { id: "bluetooth", name: "Bluetooth", color: "#2563EB", glyph: "bt", keys: "cuffie mouse tastiera dispositivi" },
        { id: "rete", name: "Rete", color: "#0891B2", glyph: "net", keys: "cavo ethernet vpn proxy aereo" },
        null,
        { id: "schermo", name: "Schermo", color: "#7C3AED", glyph: "screen", keys: "monitor risoluzione luce notturna luminosità disposizione" },
        { id: "suono", name: "Suono", color: "#DB2777", glyph: "sound", keys: "volume audio altoparlanti uscita" },
        { id: "notifiche", name: "Notifiche", color: "#DC2626", glyph: "bell", keys: "non disturbare avvisi" },
        null,
        { id: "aspetto", name: "Aspetto", color: "#475569", glyph: "look", keys: "tema scuro chiaro colore arrotondamento" },
        { id: "sfondo", name: "Sfondo", color: "#0891B2", glyph: "wall", keys: "immagine desktop blocco" },
        { id: "barra", name: "Barra e Dock", color: "#475569", glyph: "bar", keys: "dock taskbar stile mac windows" },
        null,
        { id: "utenti", name: "Utenti", color: "#16A34A", glyph: "user", keys: "account password foto" },
        { id: "privacy", name: "Privacy e sicurezza", color: "#475569", glyph: "lock", keys: "blocco schermo password" },
        { id: "generali", name: "Generali", color: "#6b7280", glyph: "gear", keys: "info lingua data ora energia aggiornamenti" }
    ]
    function catName(id) { for (var i = 0; i < cats.length; i++) if (cats[i] && cats[i].id === id) return cats[i].name; return ""; }

    // pila delle pagine: [categoria, sottopagina, ...]
    property var stack: []
    property string page: stack.length ? stack[stack.length - 1] : ""
    property string cat: stack.length ? stack[0] : ""
    property bool goingBack: false
    function go(id) { goingBack = false; stack = [id]; load(id); }
    function push(id) { goingBack = false; var s = stack.slice(); s.push(id); stack = s; load(id); }
    function back() { if (stack.length < 2) return; goingBack = true; var s = stack.slice(); s.pop(); stack = s; }
    function load(id) {
        if (id === "wifi" || id === "rete") cmd("net", ["/usr/libexec/forkos/forkos-bar", "net"]);
        if (id === "bluetooth") ask("bt", ["bt"]);
        if (id === "schermo" || id === "risoluzione" || id === "disposizione") ask("screens", ["screens"]);
        if (id === "suono") { ask("sinks", ["sinks"]); cmd("status", ["/usr/libexec/forkos/forkos-qs", "status"]); }
        if (id === "sfondo" && walls.length === 0) walls = JSON.parse(sys.wallpapers());
        if (id === "aspetto" || id === "colore" || id === "privacy" || id === "notifiche" || id === "luce") refreshPrefs();
    }
    function kde(kcm) { sys.open("kcmshell6 " + kcm); }
    function gb(n) { return (n / 1073741824).toFixed(n > 100 * 1073741824 ? 0 : 1) + " GB"; }

    // ---------- struttura ----------
    RowLayout {
        anchors.fill: parent
        spacing: 0

        // barra a sinistra: sempre uguale
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 250
            color: win.side
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 12; anchors.topMargin: 14
                spacing: 2
                SearchField { id: search; Layout.fillWidth: true; Layout.bottomMargin: 10; placeholder: "Cerca impostazioni" }
                ListView {
                    id: sideList
                    Layout.fillWidth: true; Layout.fillHeight: true
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: {
                        var q = search.text.trim().toLowerCase(), out = [];
                        for (var i = 0; i < win.cats.length; i++) {
                            var c = win.cats[i];
                            if (!c) { if (q === "" && out.length && out[out.length - 1] !== null) out.push(null); continue; }
                            if (q === "" || (c.name + " " + c.keys).toLowerCase().indexOf(q) >= 0) out.push(c);
                        }
                        return out;
                    }
                    highlightFollowsCurrentItem: false
                    delegate: Item {
                        width: sideList.width
                        height: modelData ? 36 : 17
                        Rectangle { visible: !modelData; anchors.verticalCenter: parent.verticalCenter; x: 8; width: parent.width - 16; height: 1; color: win.line }
                        Rectangle {
                            visible: !!modelData
                            anchors.fill: parent; anchors.topMargin: 1; anchors.bottomMargin: 1
                            radius: 10
                            color: modelData && win.cat === modelData.id ? win.tint : (sideArea.containsMouse ? Qt.rgba(win.ink.r, win.ink.g, win.ink.b, 0.05) : "transparent")
                            Behavior on color { ColorAnimation { duration: 140 } }
                            Rectangle {
                                width: 3; radius: 1.5; height: parent.height - 16; anchors.verticalCenter: parent.verticalCenter; x: -6
                                color: win.accent
                                visible: modelData && win.cat === modelData.id
                            }
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                spacing: 10
                                Rectangle {
                                    Layout.preferredWidth: 24; Layout.preferredHeight: 24; radius: 7
                                    color: modelData ? modelData.color : "transparent"
                                    Glyph { anchors.centerIn: parent; kind: modelData ? modelData.glyph : ""; color: "white"; size: 14 }
                                }
                                Text { Layout.fillWidth: true; text: modelData ? modelData.name : ""; color: win.ink; font.pixelSize: 14; elide: Text.ElideRight }
                            }
                            MouseArea { id: sideArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.go(modelData.id) }
                        }
                    }
                }
            }
        }
        Rectangle { Layout.fillHeight: true; Layout.preferredWidth: 1; color: win.line }

        // parte grande: la pagina (e le sottopagine)
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            Flickable {
                id: flick
                anchors.fill: parent
                contentWidth: width
                contentHeight: pageCol.implicitHeight + 48
                boundsBehavior: Flickable.StopAtBounds
                ColumnLayout {
                    id: pageCol
                    x: 32; y: 18
                    width: Math.min(flick.width - 64, 720)
                    spacing: 0
                    // briciole: ‹ pagina precedente
                    Item {
                        Layout.fillWidth: true; Layout.preferredHeight: 30
                        Rectangle {
                            visible: win.stack.length > 1
                            height: 28; width: backRow.implicitWidth + 14; radius: 9
                            color: backArea.containsMouse ? win.tint : "transparent"
                            Row {
                                id: backRow; anchors.verticalCenter: parent.verticalCenter; x: 4; spacing: 4
                                Glyph { kind: "back"; color: win.accent; size: 14; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: win.stack.length > 1 ? win.titleOf(win.stack[win.stack.length - 2]) : ""; color: win.accent; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea { id: backArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.back() }
                        }
                    }
                    Text { text: win.titleOf(win.page); color: win.ink; font.pixelSize: 26; font.weight: Font.Bold; Layout.bottomMargin: 18 }
                    Loader {
                        id: pageLoader
                        Layout.fillWidth: true
                        sourceComponent: win.pageComponent(win.page)
                        onLoaded: { slideIn.restart(); flick.contentY = 0; }
                        transform: Translate { id: pageT }
                        ParallelAnimation {
                            id: slideIn
                            NumberAnimation { target: pageLoader; property: "opacity"; from: 0; to: 1; duration: 200 }
                            NumberAnimation { target: pageT; property: "x"; from: win.goingBack ? -26 : 26; to: 0; duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                        }
                    }
                }
            }
            // messaggio in basso
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom; anchors.bottomMargin: win.message ? 20 : -50
                Behavior on anchors.bottomMargin { SpringAnimation { spring: 3; damping: 0.3; epsilon: 0.3 } }
                width: msgText.implicitWidth + 32; height: 38; radius: 19
                color: win.dark ? "#eceef3" : "#1f2228"
                Text { id: msgText; anchors.centerIn: parent; text: win.message; color: win.dark ? "#15171c" : "white"; font.pixelSize: 13 }
            }
        }
    }

    function titleOf(id) {
        var t = { risoluzione: "Risoluzione", disposizione: "Disposizione", luce: "Luce notturna", colore: "Colore e forma",
                  uscita: "Uscita audio", info: "Informazioni", bloccoschermo: "Blocco dello schermo" }[id];
        return t || catName(id);
    }
    function pageComponent(id) {
        return ({ wifi: pWifi, bluetooth: pBt, rete: pRete, schermo: pSchermo, risoluzione: pRisoluzione,
                  disposizione: pDisposizione, luce: pLuce, suono: pSuono, uscita: pUscita, notifiche: pNotifiche,
                  aspetto: pAspetto, colore: pColore, sfondo: pSfondo, barra: pBarra, utenti: pUtenti,
                  privacy: pPrivacy, bloccoschermo: pBlocco, generali: pGenerali, info: pInfo })[id] || null;
    }

    // ================================================================ pagine
    Component {
        id: pWifi
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Wi-Fi"; sub: !win.net.wifiDevice ? "Nessuna scheda Wi-Fi" : (win.net.wifiOn ? "Attivo" : "Spento")
                    Switch2 { on: !!win.net.wifiOn; enabled: !!win.net.wifiDevice
                        onToggled: (v) => win.cmd("refreshNet", ["/usr/libexec/forkos/forkos-bar", "wifi", v ? "on" : "off"]) } }
            }
            Label2 { text: "Reti disponibili"; visible: !!win.net.wifiOn }
            Group {
                visible: !!win.net.wifiOn
                Repeater {
                    model: win.net.networks || []
                    Row2 {
                        title: modelData.ssid
                        sub: modelData.active ? "Connessa" : (modelData.known ? "Salvata" : (modelData.secure ? "Protetta" : "Aperta"))
                        WifiBars { level: modelData.signal; locked: modelData.secure }
                        Button2 { text: modelData.active ? "Disconnetti" : "Connetti"; primary: !modelData.active
                            busy: win.busyTag === modelData.ssid
                            onClicked: {
                                if (modelData.active) win.cmd("refreshNet", ["/usr/libexec/forkos/forkos-bar", "disconnect", modelData.ssid]);
                                else if (modelData.secure && !modelData.known) { pwSheet.ssid = modelData.ssid; pwSheet.error = ""; }
                                else { win.busyTag = modelData.ssid; win.cmd("connect", ["/usr/libexec/forkos/forkos-bar", "connect", modelData.ssid]); }
                            } }
                    }
                }
                Row2 { visible: (win.net.networks || []).length === 0; title: "Ricerca delle reti…"; sub: "" }
            }
            More { onClicked: win.kde("kcm_networkmanagement") }
        }
    }
    Component {
        id: pBt
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Bluetooth"; sub: !win.bt.available ? "Nessun adattatore Bluetooth" : (win.bt.on ? "Attivo" : "Spento")
                    Switch2 { on: !!win.bt.on; enabled: !!win.bt.available
                        onToggled: (v) => win.cmd("refreshBt", ["/usr/libexec/forkos/forkos-qs", "bt", v ? "on" : "off"]) } }
            }
            Label2 { text: "I miei dispositivi"; visible: !!win.bt.on }
            Group {
                visible: !!win.bt.on
                Repeater {
                    model: win.bt.devices || []
                    Row2 {
                        title: modelData.name; sub: modelData.connected ? "Connesso" : "Non connesso"
                        Button2 { text: modelData.connected ? "Disconnetti" : "Connetti"
                            onClicked: win.cmd("refreshBt", ["bluetoothctl", modelData.connected ? "disconnect" : "connect", modelData.mac]) }
                    }
                }
                Row2 { visible: (win.bt.devices || []).length === 0; title: "Nessun dispositivo associato"; sub: "" }
                Row2 { title: "Aggiungi dispositivo…"; nav: true; onClicked: sys.open("bluedevil-wizard") }
            }
            More { onClicked: win.kde("kcm_bluetooth") }
        }
    }
    Component {
        id: pRete
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Cavo (Ethernet)"
                    sub: !win.net.ethernet ? "Nessuna porta di rete" : (win.net.ethernet.connected ? "Connesso · " + win.net.ethernet.name : "Non collegato") }
                Row2 { title: "Modalità aereo"; sub: "Spegne Wi-Fi e Bluetooth"
                    Switch2 { on: !!win.net.airplane
                        onToggled: (v) => win.cmd("refreshNet", ["/usr/libexec/forkos/forkos-bar", "airplane", v ? "on" : "off"]) } }
            }
            Group {
                Row2 { title: "VPN"; sub: "Aggiungi o modifica le VPN"; nav: true; onClicked: win.kde("kcm_networkmanagement") }
                Row2 { title: "Proxy"; sub: "Per le reti aziendali"; nav: true; onClicked: win.kde("kcm_proxy") }
            }
            More { onClicked: win.kde("kcm_networkmanagement") }
        }
    }
    Component {
        id: pSchermo
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Disposizione"; sub: win.screensList.length > 1 ? win.screensList.length + " schermi collegati" : "Uno schermo"; nav: true; onClicked: win.push("disposizione") }
                Row2 { title: "Risoluzione e dimensione"; sub: win.screensList.length ? win.screensList[0].current + " · " + Math.round(win.screensList[0].scale * 100) + "%" : ""; nav: true; onClicked: win.push("risoluzione") }
                Row2 { title: "Luce notturna"; sub: "Colori più caldi la sera"; nav: true; onClicked: win.push("luce") }
            }
            Group {
                visible: !!(win.status.brightness && win.status.brightness.available)
                Row2 { title: "Luminosità"
                    Slider2 { value: win.status.brightness ? win.status.brightness.value : 0
                        onMoved: (v) => win.cmd("x", ["/usr/libexec/forkos/forkos-qs", "brightness", String(Math.round(v))]) } }
            }
            More { onClicked: win.kde("kcm_kscreen") }
        }
    }
    Component {
        id: pRisoluzione
        ColumnLayout {
            spacing: 0
            Repeater {
                model: win.screensList
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    readonly property var scr: modelData
                    Label2 { text: win.screensList.length > 1 ? "Schermo " + scr.name : "" ; visible: win.screensList.length > 1 }
                    Group {
                        Row2 { title: "Risoluzione"
                            Combo2 {
                                options: scr.modes.map(m => m.w + " × " + m.h + (String(m.id) === scr.preferred ? " (consigliata)" : ""))
                                current: { for (var i = 0; i < scr.modes.length; i++) if (scr.modes[i].w + "x" + scr.modes[i].h === scr.current) return i; return 0; }
                                onPicked: (i) => win.cmd("refreshScreens", ["kscreen-doctor", "output." + scr.name + ".mode." + scr.modes[i].id])
                            } }
                        Row2 { title: "Dimensione di testi e finestre"
                            Combo2 {
                                readonly property var scales: [1, 1.25, 1.5, 1.75, 2]
                                options: scales.map(s => Math.round(s * 100) + "%")
                                current: Math.max(0, scales.indexOf(Math.round(scr.scale * 4) / 4))
                                onPicked: (i) => win.cmd("refreshScreens", ["kscreen-doctor", "output." + scr.name + ".scale." + scales[i]])
                            } }
                    }
                }
            }
            More { onClicked: win.kde("kcm_kscreen") }
        }
    }
    Component {
        id: pDisposizione
        ColumnLayout {
            spacing: 0
            // disegno degli schermi
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 160; Layout.bottomMargin: 16
                radius: 16; color: win.group
                Row {
                    anchors.centerIn: parent; spacing: 12
                    Repeater {
                        model: win.screensList
                        Rectangle {
                            width: modelData.type === 7 || win.screensList.length === 1 ? 170 : 140
                            height: width * 0.6; radius: 10
                            anchors.verticalCenter: parent.verticalCenter
                            opacity: modelData.enabled ? 1 : 0.4
                            gradient: Gradient {
                                GradientStop { position: 0; color: index === 0 ? "#7aa7ff" : "#94a3b8" }
                                GradientStop { position: 1; color: index === 0 ? "#c78bd6" : "#64748b" }
                            }
                            Text { anchors.centerIn: parent; text: modelData.name; color: "white"; font.pixelSize: 13; font.weight: Font.DemiBold }
                        }
                    }
                }
            }
            Group {
                visible: win.screensList.length > 1
                Row2 { title: "Modalità"
                    Combo2 {
                        readonly property var ids: ["extend", "mirror", "single", "external"]
                        options: ["Estendi", "Duplica", "Solo schermo integrato", "Solo schermo esterno"]
                        current: 0
                        onPicked: (i) => win.cmd("refreshScreens", ["/usr/libexec/forkos/forkos-stato", "screenmode", ids[i]])
                    } }
            }
            Group {
                visible: win.screensList.length <= 1
                Row2 { title: "Collega un secondo schermo"; sub: "Qui potrai scegliere se estendere o duplicare l'immagine" }
            }
            More { onClicked: win.kde("kcm_kscreen") }
        }
    }
    Component {
        id: pLuce
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Luce notturna"; sub: "Riduce la luce blu"
                    Switch2 { on: !!win.prefs.nightActive; onToggled: (v) => { sys.apply("night", v ? "on" : "off"); win.refreshPrefs(); } } }
                Row2 { title: "Quando"; visible: !!win.prefs.nightActive
                    Combo2 {
                        readonly property var ids: ["Automatic", "Constant"]
                        options: ["Dal tramonto all'alba", "Sempre"]
                        current: Math.max(0, ids.indexOf(win.prefs.nightMode))
                        onPicked: (i) => { sys.apply("nightMode", ids[i]); win.refreshPrefs(); }
                    } }
                Row2 { title: "Calore"; visible: !!win.prefs.nightActive
                    Slider2 { from: 6500; to: 2500; value: Number(win.prefs.nightTemp || 4500)
                        onReleased: (v) => sys.apply("nightTemp", String(Math.round(v / 100) * 100)) } }
            }
            More { onClicked: win.kde("kcm_nightlight") }
        }
    }
    Component {
        id: pSuono
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Volume"
                    Slider2 { value: win.status.volume ? win.status.volume.value : 0
                        onMoved: (v) => win.cmd("x", ["/usr/libexec/forkos/forkos-qs", "volume", String(Math.round(v))]) } }
                Row2 { title: "Uscita"; nav: true; onClicked: win.push("uscita")
                    sub: { for (var i = 0; i < win.sinksList.length; i++) if (win.sinksList[i].default) return win.sinksList[i].name; return "—"; } }
            }
            More { onClicked: win.kde("kcm_pulseaudio") }
        }
    }
    Component {
        id: pUscita
        ColumnLayout {
            spacing: 0
            Group {
                Repeater {
                    model: win.sinksList
                    Row2 { title: modelData.name
                        Check2 { on: modelData.default }
                        onClicked: win.cmd("refreshSinks", ["wpctl", "set-default", modelData.id]) }
                }
                Row2 { visible: win.sinksList.length === 0; title: "Nessuna uscita audio trovata" }
            }
            More { onClicked: win.kde("kcm_pulseaudio") }
        }
    }
    Component {
        id: pNotifiche
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Non disturbare"; sub: "Le notifiche arrivano in silenzio, senza comparire"
                    Switch2 { on: !!win.prefs.dnd; onToggled: (v) => { sys.apply("dnd", v ? "on" : "off"); win.refreshPrefs(); } } }
            }
            Group {
                Row2 { title: "Notifiche delle singole app"; sub: "Suoni, avvisi e cosa mostrare"; nav: true; onClicked: win.kde("kcm_notifications") }
            }
        }
    }
    Component {
        id: pAspetto
        ColumnLayout {
            spacing: 0
            // anteprime chiaro / scuro
            RowLayout {
                Layout.bottomMargin: 16; spacing: 14
                Repeater {
                    model: [{ id: "light", name: "Chiaro" }, { id: "dark", name: "Scuro" }]
                    Rectangle {
                        Layout.preferredWidth: 170; Layout.preferredHeight: 128
                        radius: 16; color: "transparent"
                        border.width: 2; border.color: win.prefs.appearance === modelData.id ? win.accent : "transparent"
                        Column {
                            anchors.fill: parent; anchors.margins: 8; spacing: 6
                            Rectangle {
                                width: parent.width; height: 84; radius: 10
                                color: modelData.id === "dark" ? "#1d2027" : "#eef1f6"
                                border.width: 1; border.color: win.line
                                Rectangle { x: 10; y: 10; width: 60; height: 8; radius: 4; color: modelData.id === "dark" ? "#3a3f4b" : "#d4d8e0" }
                                Rectangle { x: 10; y: 26; width: 90; height: 8; radius: 4; color: modelData.id === "dark" ? "#3a3f4b" : "#d4d8e0" }
                                Rectangle { x: 10; y: 54; width: 50; height: 20; radius: 8; color: win.accent }
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; color: win.ink; font.pixelSize: 13 }
                        }
                        MouseArea { anchors.fill: parent; onClicked: win.cmd("style", ["forkos-style", modelData.id]) }
                    }
                }
            }
            Group {
                Row2 { title: "Colore e forma dei controlli"; sub: "Pulsanti, selezioni e caselle"; nav: true; onClicked: win.push("colore")
                    Rectangle { width: 18; height: 18; radius: 9; color: win.prefs.accent || win.accent } }
                Row2 { title: "Icone e puntatore"; sub: "WhiteSur"; nav: true; onClicked: win.kde("kcm_icons") }
                Row2 { title: "Caratteri"; sub: "Inter"; nav: true; onClicked: win.kde("kcm_fonts") }
            }
            More { onClicked: win.kde("kcm_lookandfeel") }
        }
    }
    Component {
        id: pColore
        ColumnLayout {
            spacing: 0
            Label2 { text: "Colore" }
            Group {
                Flow {
                    Layout.fillWidth: true; Layout.margins: 16; spacing: 12
                    Repeater {
                        model: win.accents
                        Rectangle {
                            width: 32; height: 32; radius: 16; color: modelData
                            border.width: (win.prefs.accent || "").toLowerCase() === modelData.toLowerCase() ? 3 : 0
                            border.color: win.bg
                            Rectangle { anchors.centerIn: parent; width: 40; height: 40; radius: 20; color: "transparent"; border.width: 2; border.color: modelData
                                visible: (win.prefs.accent || "").toLowerCase() === modelData.toLowerCase() }
                            scale: swArea.pressed ? 0.88 : (swArea.containsMouse ? 1.08 : 1)
                            Behavior on scale { SpringAnimation { spring: 4; damping: 0.3; epsilon: 0.003 } }
                            MouseArea { id: swArea; anchors.fill: parent; hoverEnabled: true
                                onClicked: { win.accent = modelData; win.cmd("style", ["forkos-style", "accent", modelData]); win.say("Colore applicato: le app lo prendono alla prossima apertura"); } }
                        }
                    }
                }
            }
            Label2 { text: "Arrotondamento" }
            Group {
                Row2 { title: "Angoli di pulsanti e caselle"
                    Segmented {
                        readonly property var ids: ["8", "12", "18"]
                        options: ["Leggero", "Medio", "Ampio"]
                        current: Math.max(0, ids.indexOf(String(win.prefs.radius || "12")))
                        onPicked: (i) => { win.cmd("style", ["forkos-style", "radius", ids[i]]); win.say("Le app lo prendono alla prossima apertura"); }
                    } }
            }
            // anteprima
            Label2 { text: "Anteprima" }
            Group {
                RowLayout {
                    Layout.margins: 16; spacing: 12
                    readonly property int r: Number(win.prefs.radius || 12)
                    Rectangle { Layout.preferredWidth: 100; Layout.preferredHeight: 34; radius: parent.r; color: win.prefs.accent || win.accent
                        Text { anchors.centerIn: parent; text: "Salva"; color: "white"; font.pixelSize: 13; font.weight: Font.DemiBold } }
                    Rectangle { Layout.preferredWidth: 100; Layout.preferredHeight: 34; radius: parent.r; color: win.chip
                        Text { anchors.centerIn: parent; text: "Annulla"; color: win.ink; font.pixelSize: 13 } }
                    Rectangle { Layout.preferredWidth: 200; Layout.preferredHeight: 36; radius: parent.r; color: win.chip
                        Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "Cerca"; color: win.ink2; font.pixelSize: 13 } }
                }
            }
        }
    }
    Component {
        id: pSfondo
        ColumnLayout {
            spacing: 0
            Flow {
                Layout.fillWidth: true; Layout.bottomMargin: 16; spacing: 12
                Repeater {
                    model: win.walls
                    Rectangle {
                        width: 156; height: 100; radius: 12; color: win.group; clip: true
                        border.width: 2; border.color: wa.containsMouse ? win.accent : "transparent"
                        Image { anchors.fill: parent; anchors.margins: 3; source: "file://" + modelData.thumb; fillMode: Image.PreserveAspectCrop; sourceSize.width: 320; asynchronous: true }
                        MouseArea { id: wa; anchors.fill: parent; hoverEnabled: true
                            onClicked: { win.cmd("x", ["plasma-apply-wallpaperimage", modelData.path]); if (lockToo.on) sys.apply("lockWallpaper", modelData.path); win.say("Sfondo cambiato"); } }
                    }
                }
            }
            Group {
                Row2 { title: "Scegli un'immagine…"; nav: true; onClicked: fileDlg.open() }
                Row2 { title: "Usa lo stesso sfondo per il blocco dello schermo"
                    Switch2 { id: lockToo; on: true } }
                Row2 { title: "Sfondo della schermata di accesso"; sub: "Si cambia dalle impostazioni di SDDM"; nav: true; onClicked: win.kde("kcm_sddm") }
            }
        }
    }
    FileDialog {
        id: fileDlg
        title: "Scegli lo sfondo"
        nameFilters: ["Immagini (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: {
            var p = String(selectedFile).replace("file://", "");
            win.cmd("x", ["plasma-apply-wallpaperimage", decodeURIComponent(p)]);
            sys.apply("lockWallpaper", decodeURIComponent(p));
            win.say("Sfondo cambiato");
        }
    }
    Component {
        id: pBarra
        ColumnLayout {
            spacing: 0
            RowLayout {
                Layout.bottomMargin: 16; spacing: 14
                Repeater {
                    model: [{ id: "mac", name: "Barra in alto e Dock" }, { id: "windows", name: "Barra delle applicazioni" }]
                    Rectangle {
                        Layout.preferredWidth: 200; Layout.preferredHeight: 136
                        radius: 16; color: "transparent"
                        border.width: 2; border.color: win.prefs.mode === modelData.id ? win.accent : "transparent"
                        Column {
                            anchors.fill: parent; anchors.margins: 8; spacing: 6
                            Rectangle {
                                width: parent.width; height: 92; radius: 10; clip: true
                                gradient: Gradient { GradientStop { position: 0; color: "#8fb8ff" } GradientStop { position: 1; color: "#ffd9c2" } }
                                Rectangle { visible: modelData.id === "mac"; width: parent.width; height: 8; color: Qt.rgba(1, 1, 1, 0.7) }
                                Rectangle { visible: modelData.id === "mac"; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 5; width: 90; height: 16; radius: 6; color: Qt.rgba(1, 1, 1, 0.75) }
                                Rectangle { visible: modelData.id === "windows"; anchors.bottom: parent.bottom; width: parent.width; height: 14; color: Qt.rgba(1, 1, 1, 0.8) }
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; color: win.ink; font.pixelSize: 13 }
                        }
                        MouseArea { anchors.fill: parent; onClicked: win.cmd("style", ["forkos-style", modelData.id]) }
                    }
                }
            }
        }
    }
    Component {
        id: pUtenti
        ColumnLayout {
            spacing: 0
            Group {
                RowLayout {
                    Layout.margins: 16; spacing: 16
                    Rectangle {
                        Layout.preferredWidth: 64; Layout.preferredHeight: 64; radius: 32; clip: true
                        gradient: Gradient { GradientStop { position: 0; color: "#7aa7ff" } GradientStop { position: 1; color: win.accent } }
                        Text { anchors.centerIn: parent; visible: face.status !== Image.Ready; text: (win.info.realName || win.info.user || "?").charAt(0).toUpperCase(); color: "white"; font.pixelSize: 26; font.weight: Font.DemiBold }
                        Image { id: face; anchors.fill: parent; source: win.info.face ? "file://" + win.info.face : ""; fillMode: Image.PreserveAspectCrop; visible: false }
                    }
                    ColumnLayout {
                        spacing: 2
                        Text { text: win.info.realName || win.info.user || ""; color: win.ink; font.pixelSize: 17; font.weight: Font.DemiBold }
                        Text { text: win.info.user || ""; color: win.ink2; font.pixelSize: 13 }
                    }
                }
            }
            Group {
                Row2 { title: "Nome, foto e password"; nav: true; onClicked: win.kde("kcm_users") }
                Row2 { title: "Aggiungi un utente"; nav: true; onClicked: win.kde("kcm_users") }
            }
        }
    }
    Component {
        id: pPrivacy
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Blocco dello schermo"; sub: win.prefs.autolock ? "Dopo " + win.prefs.lockTimeout + " minuti" : "Mai"; nav: true; onClicked: win.push("bloccoschermo") }
                Row2 { title: "Password e chiavi salvate"; sub: "KWallet"; nav: true; onClicked: win.kde("kcm_kwallet5") }
            }
            Group {
                Row2 { title: "Cronologia dei file recenti"; nav: true; onClicked: win.kde("kcm_recentFiles") }
                Row2 { title: "Permessi delle app (Flatpak)"; nav: true; onClicked: win.kde("kcm_flatpak") }
            }
        }
    }
    Component {
        id: pBlocco
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Blocca automaticamente"
                    Switch2 { on: !!win.prefs.autolock; onToggled: (v) => { sys.apply("autolock", v ? "on" : "off"); win.refreshPrefs(); } } }
                Row2 { title: "Dopo"; visible: !!win.prefs.autolock
                    Combo2 {
                        readonly property var ids: ["1", "2", "5", "10", "15", "30"]
                        options: ["1 minuto", "2 minuti", "5 minuti", "10 minuti", "15 minuti", "30 minuti"]
                        current: Math.max(0, ids.indexOf(String(win.prefs.lockTimeout)))
                        onPicked: (i) => { sys.apply("lockTimeout", ids[i]); win.refreshPrefs(); }
                    } }
                Row2 { title: "Blocca quando il computer si risveglia"
                    Switch2 { on: !!win.prefs.lockOnResume; onToggled: (v) => { sys.apply("lockOnResume", v ? "on" : "off"); win.refreshPrefs(); } } }
            }
            More { onClicked: win.kde("kcm_screenlocker") }
        }
    }
    Component {
        id: pGenerali
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Informazioni"; sub: (win.info.pretty || "ForkOS"); nav: true; onClicked: win.push("info") }
                Row2 { title: "Aggiornamenti"; sub: "Sistema e app"; nav: true; onClicked: sys.open("plasma-discover --mode update") }
            }
            Group {
                Row2 { title: "Lingua e zona"; nav: true; onClicked: win.kde("kcm_regionandlang") }
                Row2 { title: "Data e ora"; nav: true; onClicked: win.kde("kcm_clock") }
                Row2 { title: "Tastiera"; nav: true; onClicked: win.kde("kcm_keyboard") }
                Row2 { title: "Mouse e touchpad"; nav: true; onClicked: win.kde("kcm_mouse") }
            }
            Group {
                Row2 { title: "Energia e batteria"; nav: true; onClicked: win.kde("kcm_powerdevilprofilesconfig") }
                Row2 { title: "App all'avvio"; nav: true; onClicked: win.kde("kcm_autostart") }
                Row2 { title: "App predefinite"; nav: true; onClicked: win.kde("kcm_componentchooser") }
            }
            Group {
                Row2 { title: "Tutte le impostazioni di KDE"; sub: "Le opzioni avanzate"; nav: true; onClicked: sys.open("systemsettings") }
            }
        }
    }
    Component {
        id: pInfo
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Sistema"; Value { text: win.info.pretty || "" } }
                Row2 { title: "Nome del computer"; Value { text: win.info.host || "" } }
                Row2 { title: "Processore"; Value { text: (win.info.cpu || "") + (win.info.cores ? " · " + win.info.cores + " core" : "") } }
                Row2 { title: "Memoria"; Value { text: win.info.memory ? win.gb(win.info.memory) : "" } }
                Row2 { title: "Disco"; Value { text: win.info.diskTotal ? win.gb(win.info.diskUsed) + " usati su " + win.gb(win.info.diskTotal) : "" } }
                Row2 { title: "Kernel"; Value { text: win.info.kernel || "" } }
            }
            More { onClicked: win.kde("kcm_about-distro") }
        }
    }

    // ---------- password Wi-Fi ----------
    Rectangle {
        id: pwSheet
        property string ssid: ""
        property string error: ""
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, ssid ? 0.35 : 0)
        visible: ssid !== "" || opacity > 0
        opacity: ssid ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
        MouseArea { anchors.fill: parent; onClicked: pwSheet.ssid = "" }
        Rectangle {
            anchors.centerIn: parent
            width: 360; height: pwCol.implicitHeight + 40; radius: 22
            color: win.card
            scale: pwSheet.ssid ? 1 : 0.92
            Behavior on scale { SpringAnimation { spring: 4; damping: 0.3; epsilon: 0.003 } }
            MouseArea { anchors.fill: parent }
            ColumnLayout {
                id: pwCol
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 20
                spacing: 12
                Text { text: "Password per “" + pwSheet.ssid + "”"; color: win.ink; font.pixelSize: 16; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                SearchField { id: pwField; Layout.fillWidth: true; placeholder: "Password"; password: true; glyph: ""
                    onAccepted: connectBtn.clicked() }
                Text { visible: pwSheet.error !== ""; text: pwSheet.error; color: "#ef4444"; font.pixelSize: 12 }
                RowLayout {
                    Layout.alignment: Qt.AlignRight; spacing: 8
                    Button2 { text: "Annulla"; onClicked: pwSheet.ssid = "" }
                    Button2 { id: connectBtn; text: "Connetti"; primary: true; busy: win.busyTag === pwSheet.ssid
                        onClicked: { win.busyTag = pwSheet.ssid; win.cmd("connect", ["/usr/libexec/forkos/forkos-bar", "connect", pwSheet.ssid, pwField.text]); } }
                }
            }
        }
        onSsidChanged: if (ssid) { pwField.text = ""; pwField.focusField(); }
    }

    // ================================================================ componenti
    component Group: Rectangle {
        default property alias content: gcol.data
        Layout.fillWidth: true
        Layout.bottomMargin: 16
        implicitHeight: gcol.implicitHeight
        radius: 16
        color: win.group
        ColumnLayout { id: gcol; anchors.left: parent.left; anchors.right: parent.right; spacing: 0 }
    }
    component Label2: Text {
        color: win.ink2; font.pixelSize: 12; font.weight: Font.DemiBold
        Layout.leftMargin: 6; Layout.bottomMargin: 8
    }
    component Row2: Rectangle {
        id: row
        property string title
        property string sub
        property bool nav: false
        property bool hoverAll: false
        default property alias controls: ctl.data
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: Math.max(48, tcol.implicitHeight + 22)
        color: rowArea.containsMouse && (row.nav || row.hoverAll) ? Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.07) : "transparent"
        radius: 16
        Rectangle { anchors.top: parent.top; x: 16; width: parent.width - 16; height: 1; color: win.line; visible: row.y > 1 }
        MouseArea {
            id: rowArea
            anchors.fill: parent; hoverEnabled: true
            onClicked: row.clicked()
        }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 14
            spacing: 12
            ColumnLayout {
                id: tcol
                Layout.fillWidth: true; spacing: 2
                Text { Layout.fillWidth: true; text: row.title; color: win.ink; font.pixelSize: 14; elide: Text.ElideRight }
                Text { Layout.fillWidth: true; visible: row.sub !== ""; text: row.sub; color: win.ink2; font.pixelSize: 12; elide: Text.ElideRight }
            }
            Row { id: ctl; spacing: 10; Layout.alignment: Qt.AlignVCenter }
            Glyph { visible: row.nav; kind: "next"; color: win.ink2; size: 14 }
        }
    }
    component More: Row2 {
        title: "Altre impostazioni"
        sub: "Le opzioni avanzate di KDE, in una finestra a parte"
        Layout.topMargin: 4
        hoverAll: true
        Glyph { kind: "out"; color: win.ink2; size: 14 }
    }
    component Value: Text {
        color: win.ink2; font.pixelSize: 13
        horizontalAlignment: Text.AlignRight
        width: Math.min(implicitWidth, 360); elide: Text.ElideRight
    }
    component Switch2: Rectangle {
        id: sw
        property bool on: false
        signal toggled(bool v)
        width: 46; height: 28; radius: 14
        color: on ? win.accent : win.chip
        opacity: enabled ? 1 : 0.5
        Behavior on color { ColorAnimation { duration: 160 } }
        Rectangle {
            width: 20; height: 20; radius: 10; y: 4
            x: sw.on ? sw.width - width - 4 : 4
            color: "white"
            Behavior on x { SpringAnimation { spring: 4.5; damping: 0.32; epsilon: 0.3 } }
        }
        MouseArea { anchors.fill: parent; onClicked: { sw.on = !sw.on; sw.toggled(sw.on); } }
    }
    component Check2: Rectangle {
        property bool on: false
        width: 22; height: 22; radius: 11
        color: on ? win.accent : "transparent"
        border.width: on ? 0 : 2; border.color: win.ink2
        Glyph { anchors.centerIn: parent; visible: parent.on; kind: "check"; color: "white"; size: 12 }
    }
    component Button2: Rectangle {
        id: btn
        property string text
        property bool primary: false
        property bool busy: false
        signal clicked()
        width: Math.max(84, bt.implicitWidth + 28); height: 32
        radius: Number(win.prefs.radius || 12)
        color: primary ? win.accent : win.chip
        scale: ba.pressed ? 0.96 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        Text { id: bt; anchors.centerIn: parent; text: btn.busy ? "…" : btn.text; color: btn.primary ? "white" : win.ink; font.pixelSize: 13; font.weight: Font.Medium }
        MouseArea { id: ba; anchors.fill: parent; onClicked: btn.clicked() }
    }
    component Slider2: Item {
        id: sl
        property real from: 0
        property real to: 100
        property real value: 0
        signal moved(real v)
        signal released(real v)
        width: 220; height: 28
        readonly property real frac: Math.max(0, Math.min(1, (value - from) / (to - from)))
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: win.chip }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: sl.frac * parent.width; height: 6; radius: 3; color: win.accent }
        Rectangle {
            width: 20; height: 20; radius: 10; anchors.verticalCenter: parent.verticalCenter
            x: sl.frac * (parent.width - width)
            color: win.accent; border.width: 4; border.color: "white"
        }
        MouseArea {
            anchors.fill: parent
            function at(mx) { var f = Math.max(0, Math.min(1, mx / width)); sl.value = sl.from + f * (sl.to - sl.from); sl.moved(sl.value); }
            onPressed: (m) => at(m.x)
            onPositionChanged: (m) => at(m.x)
            onReleased: sl.released(sl.value)
        }
    }
    component Segmented: Rectangle {
        id: seg
        property var options: []
        property int current: 0
        signal picked(int i)
        width: segRow.implicitWidth + 6; height: 32; radius: 12
        color: win.chip
        Rectangle {
            id: segPill
            y: 3; height: parent.height - 6; radius: 9
            color: win.card
            x: segRow.children[seg.current] ? segRow.children[seg.current].x + 3 : 3
            width: segRow.children[seg.current] ? segRow.children[seg.current].width : 0
            Behavior on x { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
            Behavior on width { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
        }
        Row {
            id: segRow; x: 3; anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: seg.options
                Item {
                    width: segT.implicitWidth + 24; height: 26
                    Text { id: segT; anchors.centerIn: parent; text: modelData; color: win.ink; font.pixelSize: 13 }
                    MouseArea { anchors.fill: parent; onClicked: { seg.current = index; seg.picked(index); } }
                }
            }
        }
    }
    component Combo2: Rectangle {
        id: combo
        property var options: []
        property int current: 0
        signal picked(int i)
        width: Math.max(170, ct.implicitWidth + 44); height: 32
        radius: Number(win.prefs.radius || 12)
        color: ca.containsMouse ? Qt.darker(win.chip, win.dark ? 0.85 : 1.04) : win.chip
        Text { id: ct; x: 12; anchors.verticalCenter: parent.verticalCenter; text: combo.options[combo.current] || ""; color: win.ink; font.pixelSize: 13 }
        Glyph { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; kind: "down"; color: win.ink2; size: 12 }
        MouseArea { id: ca; anchors.fill: parent; hoverEnabled: true
            onClicked: { var p = combo.mapToItem(win.contentItem, 0, combo.height + 4); menu.show(combo, p.x, p.y); } }
    }
    // menu a comparsa dei Combo2
    Item {
        id: menu
        anchors.fill: parent
        visible: menuBox.opacity > 0
        property var combo: null
        function show(c, x, y) {
            combo = c; menuBox.x = Math.min(x, win.width - menuBox.width - 10);
            menuBox.y = Math.min(y, win.height - menuBox.height - 10);
            open = true;
        }
        property bool open: false
        MouseArea { anchors.fill: parent; enabled: menu.open; onClicked: menu.open = false }
        Rectangle {
            id: menuBox
            width: Math.max(menu.combo ? menu.combo.width : 180, 180)
            height: mcol.implicitHeight + 12
            radius: 14; color: win.card
            border.width: 1; border.color: win.line
            opacity: menu.open ? 1 : 0
            scale: menu.open ? 1 : 0.94
            transformOrigin: Item.Top
            Behavior on opacity { NumberAnimation { duration: 120 } }
            Behavior on scale { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.003 } }
            Column {
                id: mcol; x: 6; y: 6; width: parent.width - 12
                Repeater {
                    model: menu.combo ? menu.combo.options : []
                    Rectangle {
                        width: mcol.width; height: 32; radius: 9
                        color: ma.containsMouse ? win.tint : "transparent"
                        Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData; color: win.ink; font.pixelSize: 13 }
                        Glyph { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                            visible: menu.combo && index === menu.combo.current; kind: "check"; color: win.accent; size: 12 }
                        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true
                            onClicked: { var c = menu.combo; menu.open = false; c.current = index; c.picked(index); } }
                    }
                }
            }
        }
    }
    component SearchField: Rectangle {
        id: sf
        property alias text: sfi.text
        property string placeholder
        property bool password: false
        property string glyph: "search"
        signal accepted()
        function focusField() { sfi.forceActiveFocus(); }
        height: 36; radius: Number(win.prefs.radius || 12)
        color: sfi.activeFocus ? win.card : win.chip
        border.width: sfi.activeFocus ? 2 : 0; border.color: win.accent
        Behavior on color { ColorAnimation { duration: 150 } }
        Glyph { id: sg; visible: sf.glyph !== ""; x: 11; anchors.verticalCenter: parent.verticalCenter; kind: sf.glyph; color: win.ink2; size: 14 }
        TextInput {
            id: sfi
            anchors.left: sg.visible ? sg.right : parent.left; anchors.leftMargin: sg.visible ? 8 : 12
            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
            color: win.ink; font.pixelSize: 13; clip: true
            echoMode: sf.password ? TextInput.Password : TextInput.Normal
            selectByMouse: true; selectionColor: win.tint; selectedTextColor: win.ink
            onAccepted: sf.accepted()
            Text { visible: !parent.text; anchors.verticalCenter: parent.verticalCenter; text: sf.placeholder; color: win.ink2; font: parent.font }
        }
    }
    component WifiBars: Item {
        property int level: 0
        property bool locked: false
        width: 34; height: 16
        Row {
            anchors.verticalCenter: parent.verticalCenter; spacing: 2
            Repeater {
                model: 4
                Rectangle { width: 3; height: 4 + index * 3; radius: 1.5; anchors.bottom: parent.bottom
                    color: parent.parent.level > index * 25 ? win.ink : Qt.rgba(win.ink.r, win.ink.g, win.ink.b, 0.2) }
            }
        }
        Glyph { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; visible: parent.locked; kind: "lock"; color: win.ink2; size: 11 }
    }
    // piccoli disegni (niente font di icone: sempre uguali)
    component Glyph: Canvas {
        id: g
        property string kind
        property color color: "black"
        property int size: 14
        width: size; height: size
        onKindChanged: requestPaint()
        onColorChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset();
            var s = size; c.strokeStyle = color; c.fillStyle = color; c.lineWidth = Math.max(1.4, s / 9);
            c.lineCap = "round"; c.lineJoin = "round";
            function L(a) { c.beginPath(); c.moveTo(a[0] * s, a[1] * s); for (var i = 2; i < a.length; i += 2) c.lineTo(a[i] * s, a[i + 1] * s); c.stroke(); }
            switch (kind) {
            case "next": L([0.38, 0.2, 0.68, 0.5, 0.38, 0.8]); break;
            case "back": L([0.62, 0.2, 0.32, 0.5, 0.62, 0.8]); break;
            case "down": L([0.2, 0.38, 0.5, 0.68, 0.8, 0.38]); break;
            case "check": L([0.18, 0.52, 0.42, 0.75, 0.84, 0.28]); break;
            case "out": L([0.42, 0.18, 0.82, 0.18, 0.82, 0.58]); L([0.82, 0.18, 0.3, 0.7]); break;
            case "search": c.beginPath(); c.arc(0.42 * s, 0.42 * s, 0.27 * s, 0, 2 * Math.PI); c.stroke(); L([0.63, 0.63, 0.86, 0.86]); break;
            case "lock": c.fillRect(0.2 * s, 0.45 * s, 0.6 * s, 0.45 * s); c.beginPath(); c.arc(0.5 * s, 0.42 * s, 0.2 * s, Math.PI, 0); c.stroke(); break;
            case "wifi":
                for (var r = 1; r <= 3; r++) { c.beginPath(); c.arc(0.5 * s, 0.82 * s, r * 0.22 * s, 1.25 * Math.PI, 1.75 * Math.PI); c.stroke(); }
                c.beginPath(); c.arc(0.5 * s, 0.8 * s, 0.06 * s, 0, 2 * Math.PI); c.fill(); break;
            case "bt": L([0.3, 0.3, 0.7, 0.68, 0.5, 0.86, 0.5, 0.14, 0.7, 0.32, 0.3, 0.7]); break;
            case "net": L([0.3, 0.15, 0.3, 0.85]); L([0.15, 0.32, 0.3, 0.15, 0.45, 0.32]); L([0.7, 0.85, 0.7, 0.15]); L([0.55, 0.68, 0.7, 0.85, 0.85, 0.68]); break;
            case "screen": c.strokeRect(0.12 * s, 0.18 * s, 0.76 * s, 0.5 * s); L([0.35, 0.85, 0.65, 0.85]); L([0.5, 0.68, 0.5, 0.85]); break;
            case "sound": L([0.15, 0.4, 0.3, 0.4, 0.5, 0.2, 0.5, 0.8, 0.3, 0.6, 0.15, 0.6, 0.15, 0.4]); c.beginPath(); c.arc(0.55 * s, 0.5 * s, 0.25 * s, -0.3 * Math.PI, 0.3 * Math.PI); c.stroke(); break;
            case "bell": c.beginPath(); c.moveTo(0.2 * s, 0.7 * s); c.lineTo(0.8 * s, 0.7 * s); c.lineTo(0.7 * s, 0.55 * s); c.lineTo(0.7 * s, 0.4 * s); c.arc(0.5 * s, 0.4 * s, 0.2 * s, 0, Math.PI, true); c.lineTo(0.3 * s, 0.55 * s); c.closePath(); c.stroke(); L([0.42, 0.85, 0.58, 0.85]); break;
            case "look": c.beginPath(); c.arc(0.5 * s, 0.5 * s, 0.34 * s, 0, 2 * Math.PI); c.stroke(); c.beginPath(); c.arc(0.5 * s, 0.5 * s, 0.34 * s, -0.5 * Math.PI, 0.5 * Math.PI); c.fill(); break;
            case "wall": c.strokeRect(0.14 * s, 0.2 * s, 0.72 * s, 0.6 * s); L([0.2, 0.72, 0.42, 0.48, 0.58, 0.62, 0.68, 0.52, 0.8, 0.72]); break;
            case "bar": c.strokeRect(0.12 * s, 0.18 * s, 0.76 * s, 0.64 * s); L([0.12, 0.32, 0.88, 0.32]); L([0.35, 0.7, 0.65, 0.7]); break;
            case "user": c.beginPath(); c.arc(0.5 * s, 0.36 * s, 0.17 * s, 0, 2 * Math.PI); c.stroke(); c.beginPath(); c.arc(0.5 * s, 0.95 * s, 0.32 * s, 1.15 * Math.PI, 1.85 * Math.PI); c.stroke(); break;
            case "gear": c.beginPath(); c.arc(0.5 * s, 0.5 * s, 0.16 * s, 0, 2 * Math.PI); c.stroke();
                for (var k = 0; k < 8; k++) { var a = k * Math.PI / 4; L([0.5 + Math.cos(a) * 0.26, 0.5 + Math.sin(a) * 0.26, 0.5 + Math.cos(a) * 0.38, 0.5 + Math.sin(a) * 0.38]); } break;
            }
        }
    }
}
