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
    readonly property bool infoMode: typeof appMode !== "undefined" && appMode === "info"
    title: infoMode ? "Informazioni sul sistema" : "Impostazioni"
    visible: true
    width: 980; height: 660
    minimumWidth: 760; minimumHeight: 480

    // ---------- colori ----------
    SystemPalette { id: pal; colorGroup: SystemPalette.Active }
    readonly property bool dark: pal.window.hslLightness < 0.5
    property color accent: pal.highlight
    readonly property color bg: dark ? "#16181e" : "#fcfcfe"
    readonly property color side: dark ? "#1d2027" : "#f1f3f7"
    readonly property color group: dark ? "#1f2229" : "#eef0f4"
    readonly property color line: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0.06, 0.08, 0.12, 0.10)
    readonly property color ink: dark ? "#eceef3" : "#15171c"
    readonly property color ink2: dark ? "#8a909c" : "#6b7280"
    readonly property color chip: dark ? "#3a404d" : Qt.rgba(0.28, 0.33, 0.45, 0.19)    // velo grigio: più scuro di qualunque sfondo
    readonly property color card: dark ? "#262a33" : "#ffffff"
    readonly property color pop: dark ? "#262a33" : "#eceff4"     // menu e riquadri a comparsa
    readonly property color tint: Qt.rgba(accent.r, accent.g, accent.b, dark ? 0.26 : 0.16)
    // finestra trasparente con lo sfondo sfocato (vedi python/forkos_vetro.py):
    // cambia insieme a tutte le altre, quando si lascia il cursore
    readonly property bool canGlass: typeof glassAvailable !== "undefined" && glassAvailable
    readonly property int transparency: prefs.transparency === undefined ? 20 : prefs.transparency
    readonly property real glassK: canGlass ? glass : 1
    color: glassK < 1 ? "transparent" : bg
    // trasparente è solo la colonna a sinistra, come su macOS: il resto è pieno
    Rectangle { z: -1; x: sideBar.width; width: win.width - x; height: win.height; color: win.bg }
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
            else if (tag === "style") { win.refreshPrefs(); win.loadDesk(); }
            else if (tag === "sysinfo") win.sysData = r;
            else if (tag === "upd") { if (win.updPhase === "cerco") win.updPhase = ""; if (r.versione !== undefined) win.upd = r; }
            else if (tag === "updApps") win.updApps = r.debs === undefined ? -1 : r.debs.length + (r.flatpaks || []).length;
            else if (tag === "desk") { if (r.bar) { win.desk = r; win.deskReady = true; } }
            else if (tag === "deskDone") {
                win.deskBusy = false;
                if (!r.ok) win.say(r.full ? "Non c'è più posto sul desktop" : "Modifica non riuscita");
                win.loadDesk();
            }
        }
    }

    // ---------- aggiornamenti di ForkOS (forkos-aggiorna) ----------
    readonly property string updHelper: "/usr/libexec/forkos/forkos-aggiorna"
    property var upd: ({})              // versione, nuova, novita, byte, quando, precedente, riavvio, errore
    property string updPhase: ""        // "", cerco, password, preparo, scarico, controllo, salvo, installo
    property int updPct: 0
    property string updError: ""
    property string updDone: ""         // versione appena messa
    property bool updBack: false        // ripristino invece di aggiornamento
    property int updApps: -1
    property bool updAsk: false         // "Ripristina…" chiede conferma
    onPageChanged: updAsk = false
    readonly property bool updBusy: updPhase !== "" && updPhase !== "cerco"
    function updCheck() { if (updPhase !== "") return; updPhase = "cerco"; updError = ""; cmd("upd", [updHelper, "controlla"]); }
    function updRun(back) {
        if (updPhase !== "") return;
        updBack = back; updError = ""; updDone = ""; updPct = 0; updPhase = "password";
        sys.stream("updRun", JSON.stringify(["pkexec", updHelper, back ? "ripristina" : "installa"]));
    }
    Connections {
        target: sys
        function onLine(tag, text) {
            if (tag !== "updRun") return;
            var r = {};
            try { r = JSON.parse(text); } catch (e) { return; }
            if (r.fase) { win.updPhase = r.fase; win.updPct = Math.max(win.updPct, r.pct); }
            else if (r.ok) win.updDone = r.versione;
            else if (r.errore) win.updError = r.errore;
        }
        function onEnded(tag, code) {
            if (tag !== "updRun") return;
            // 126 = finestra della password chiusa: non è un errore
            if (code !== 0 && code !== 126 && win.updError === "")
                win.updError = code === 127 ? "Password non accettata, oppure questo utente non è amministratore." : "L'aggiornamento si è interrotto. Riprova.";
            win.updPhase = "";
            win.cmd("upd", [win.updHelper, "stato"]);
        }
    }
    // non si chiude la finestra a metà del lavoro
    onClosing: (e) => { if (updBusy && updPhase !== "password") { e.accepted = false; say("Aggiornamento in corso: aspetta che finisca"); } }

    Component.onCompleted: {
        info = JSON.parse(sys.info());
        refreshPrefs();
        cmd("status", ["/usr/libexec/forkos/forkos-qs", "status"]);
        var p = startPage.toLowerCase();
        if (infoMode) {
            ask("sysinfo", ["sysinfo"]);
            if (p && p.indexOf("sys_") !== 0) p = "sys_" + p;
            for (var j = 0; j < cats.length; j++) if (cats[j] && cats[j].id === p) { go(p); return; }
            go("sys_info"); return;
        }
        cmd("upd", [updHelper, "stato"]);
        if (p === "aggiornamenti") { stack = ["generali", p]; load(p); return; }
        for (var i = 0; i < cats.length; i++) if (cats[i] && cats[i].id === p) { go(p); return; }
        go("wifi");
    }

    // ---------- widget, barra e dock (forkos-desktop) ----------
    readonly property string deskHelper: "/usr/libexec/forkos/forkos-desktop"
    property var desk: ({ bar: [], winbar: [], widgets: [], sensors: ["cpu", "ram", "disk", "net"], dockPos: "bottom", trash: true, winAlign: "center" })
    property bool deskReady: false
    property bool deskBusy: false
    function loadDesk() { cmd("desk", [deskHelper, "state"]); }
    function deskRun(args) { if (deskBusy) return; deskBusy = true; cmd("deskDone", [deskHelper].concat(args)); }
    function deskSet(o) { var d = Object.assign({}, desk, o); desk = d; deskRun(["set", JSON.stringify(o)]); }
    readonly property var barNames: ({ appmenu: "Menu dell'app", stato: "App in background", devices: "Dischi collegati", notifications: "Notifiche",
        control: "Centro di controllo", network: "Wi-Fi", battery: "Batteria", weather: "Meteo", calendar: "Orologio", island: "Fork Island" })
    readonly property var barSubs: ({ appmenu: "File, Modifica, Vista… dell'app in primo piano", devices: "Compare solo con un disco inserito",
        battery: "Anche fuori dal Centro di controllo", weather: "Temperatura della tua città" })
    readonly property var widgetNames: [["clock", "Orologio"], ["weather", "Meteo"], ["calendar", "Calendario"], ["system", "Sistema"],
        ["reminders", "Promemoria"], ["music", "Musica"], ["battery", "Batteria"], ["disks", "Dischi"]]
    readonly property var metricNames: ({ cpu: "Processore", gpu: "Scheda grafica", ram: "Memoria", temp: "Temperatura", fan: "Ventole", disk: "Disco", net: "Rete", batt: "Batteria" })

    // ---------- categorie ----------
    property var sysData: ({})
    readonly property var cats: infoMode ? infoCats : settingsCats
    readonly property var infoCats: [
        { id: "sys_info", name: "Informazioni", color: "#2563EB", glyph: "info", keys: "forkos versione computer nome kernel" },
        null,
        { id: "sys_cpu", name: "Processore", color: "#7C3AED", glyph: "cpu", keys: "cpu core frequenza" },
        { id: "sys_mem", name: "Memoria", color: "#16A34A", glyph: "mem", keys: "ram swap" },
        { id: "sys_gpu", name: "Grafica e schermi", color: "#DB2777", glyph: "screen", keys: "scheda video gpu monitor driver" },
        { id: "sys_disk", name: "Dischi", color: "#475569", glyph: "disk", keys: "ssd hdd partizioni spazio" },
        null,
        { id: "sys_net", name: "Rete", color: "#0891B2", glyph: "net", keys: "ip mac wifi ethernet" },
        { id: "sys_usb", name: "Dispositivi", color: "#EA580C", glyph: "usb", keys: "usb periferiche" },
        { id: "sys_sound", name: "Audio", color: "#DC2626", glyph: "sound", keys: "scheda audio uscite" },
        { id: "sys_batt", name: "Energia", color: "#CA8A04", glyph: "batt", keys: "batteria alimentazione" }
    ]
    readonly property var settingsCats: [
        { id: "wifi", name: "Wi-Fi", color: "#2563EB", glyph: "wifi", keys: "rete internet wireless" },
        { id: "bluetooth", name: "Bluetooth", color: "#2563EB", glyph: "bt", keys: "cuffie mouse tastiera dispositivi" },
        { id: "rete", name: "Rete", color: "#0891B2", glyph: "net", keys: "cavo ethernet vpn proxy aereo" },
        null,
        { id: "schermo", name: "Schermo", color: "#7C3AED", glyph: "screen", keys: "monitor risoluzione luce notturna luminosità disposizione" },
        { id: "suono", name: "Suono", color: "#DB2777", glyph: "sound", keys: "volume audio altoparlanti uscita" },
        { id: "notifiche", name: "Notifiche", color: "#DC2626", glyph: "bell", keys: "non disturbare avvisi" },
        null,
        { id: "aspetto", name: "Aspetto", color: "#475569", glyph: "look", keys: "tema scuro chiaro colore arrotondamento trasparenza sfocatura vetro" },
        { id: "sfondo", name: "Sfondo e stili", color: "#0891B2", glyph: "wall", keys: "immagine desktop blocco lock screen orologio batteria percentuale icona" },
        { id: "barra", name: "Barra e Dock", color: "#475569", glyph: "bar", keys: "dock taskbar stile mac windows cestino posizione elementi" },
        { id: "widget", name: "Widget", color: "#16A34A", glyph: "widget", keys: "desktop orologio meteo città calendario promemoria musica dischi" },
        { id: "island", name: "Fork Island", color: "#111827", glyph: "island", keys: "isola pillola musica timer bordo claude colore sfondo temperatura ventole" },
        null,
        { id: "utenti", name: "Utenti", color: "#16A34A", glyph: "user", keys: "account password foto" },
        { id: "privacy", name: "Privacy e sicurezza", color: "#475569", glyph: "lock", keys: "blocco schermo password" },
        { id: "generali", name: "Generali", color: "#6b7280", glyph: "gear", keys: "info lingua data ora energia aggiornamenti versione update" }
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
        if (id === "batteria") cmd("status", ["/usr/libexec/forkos/forkos-qs", "status"]);
        if (id === "bluetooth") ask("bt", ["bt"]);
        if (id === "schermo" || id === "risoluzione" || id === "disposizione") ask("screens", ["screens"]);
        if (id === "barra" || id === "widget" || id === "island") loadDesk();
        if (id === "widget") refreshPrefs();
        if (id === "aggiornamenti") { refreshPrefs(); cmd("updApps", ["forkos-software", "--json", "updates"]); if (!updDone && !upd.riavvio) updCheck(); }
        if (id === "suono") { ask("sinks", ["sinks"]); cmd("status", ["/usr/libexec/forkos/forkos-qs", "status"]); }
        if ((id === "sfondo" || id === "sfondi") && walls.length === 0) walls = JSON.parse(sys.wallpapers());
        if (id === "sfondo" || id === "sfondi" || id === "lockscreen" || id === "island") refreshPrefs();
        if (id === "aspetto" || id === "colore" || id === "privacy" || id === "notifiche" || id === "luce") refreshPrefs();
    }
    function kde(kcm) { sys.open("kcmshell6 " + kcm); }
    function gb(n) { return (n / 1073741824).toFixed(n > 100 * 1073741824 ? 0 : 1) + " GB"; }

    // i riquadri della pagina salgono al loro posto uno dopo l'altro
    Component {
        id: riseComponent
        Translate {
            id: rt
            property int delay: 0
            y: 14
            property var run: SequentialAnimation {
                running: true
                PauseAnimation { duration: rt.delay }
                NumberAnimation { target: rt; property: "y"; to: 0; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
            }
        }
    }
    function rise(page) {
        if (!page) return;
        for (var i = 0, n = 0; i < page.children.length; i++) {
            var c = page.children[i];
            if (c.visible && c.transform.length === 0) c.transform = [riseComponent.createObject(c, { delay: Math.min(n++, 8) * 28 })];
        }
    }

    // ---------- struttura ----------
    RowLayout {
        anchors.fill: parent
        spacing: 0

        // barra a sinistra: sempre uguale
        Rectangle {
            id: sideBar
            Layout.fillHeight: true
            Layout.preferredWidth: 250
            color: win.glassK < 1 ? Qt.rgba(win.side.r, win.side.g, win.side.b, win.glassK) : win.side
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 12; anchors.topMargin: 14
                spacing: 2
                SearchField { id: search; Layout.fillWidth: true; Layout.bottomMargin: 10; placeholder: win.infoMode ? "Cerca" : "Cerca impostazioni" }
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
                    // la voce scelta: il riquadro scorre da una all'altra
                    readonly property real chosenY: {
                        for (var i = 0, y = 0; i < model.length; i++) { if (model[i] && model[i].id === win.cat) return y; y += model[i] ? 36 : 17; }
                        return -1;
                    }
                    Rectangle {
                        z: -1
                        visible: sideList.chosenY >= 0
                        width: sideList.width; height: 34; radius: 10; color: win.tint
                        y: Math.max(0, sideList.chosenY) + 1
                        Behavior on y { enabled: sideList.chosenY >= 0; NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
                        Rectangle { x: -6; y: 8; width: 3; height: 18; radius: 1.5; color: win.accent }
                    }
                    delegate: Item {
                        width: sideList.width
                        height: modelData ? 36 : 17
                        Rectangle { visible: !modelData; anchors.verticalCenter: parent.verticalCenter; x: 8; width: parent.width - 16; height: 1; color: win.line }
                        Rectangle {
                            visible: !!modelData
                            anchors.fill: parent; anchors.topMargin: 1; anchors.bottomMargin: 1
                            radius: 10
                            color: modelData && win.cat !== modelData.id && sideArea.containsMouse ? Qt.rgba(win.ink.r, win.ink.g, win.ink.b, 0.05) : "transparent"
                            Behavior on color { ColorAnimation { duration: 140 } }
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                spacing: 10
                                Rectangle {
                                    Layout.preferredWidth: 24; Layout.preferredHeight: 24; radius: 7
                                    color: modelData ? modelData.color : "transparent"
                                    Glyph { anchors.centerIn: parent; kind: modelData ? modelData.glyph : ""; color: "white"; size: 14 }
                                }
                                Text { Layout.fillWidth: true; text: modelData ? modelData.name : ""; color: win.ink; font.pixelSize: 14; elide: Text.ElideRight }
                                Rectangle {
                                    visible: !!modelData && modelData.id === "generali" && !!win.upd.nuova && !win.upd.riavvio
                                    Layout.preferredWidth: 20; Layout.preferredHeight: 18; radius: 9; color: "#DC2626"
                                    Text { anchors.centerIn: parent; text: "1"; color: "white"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                }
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
                    Text { text: win.titleOf(win.page); color: win.ink; font.pixelSize: 26; font.weight: Font.Bold; Layout.bottomMargin: win.leadOf(win.page) ? 6 : 18 }
                    Text { visible: text !== ""; text: win.leadOf(win.page); color: win.ink2; font.pixelSize: 14; wrapMode: Text.Wrap; Layout.fillWidth: true; Layout.bottomMargin: 18 }
                    Loader {
                        id: pageLoader
                        Layout.fillWidth: true
                        sourceComponent: win.pageComponent(win.page)
                        onLoaded: { slideIn.restart(); win.rise(item); flick.contentY = 0; }
                        transform: Translate { id: pageT }
                        ParallelAnimation {
                            id: slideIn
                            NumberAnimation { target: pageLoader; property: "opacity"; from: 0; to: 1; duration: 200 }
                            NumberAnimation { target: pageT; property: "x"; from: win.goingBack ? -26 : win.stack.length > 1 ? 26 : 0; to: 0; duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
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
                  uscita: "Uscita audio", info: "Informazioni", aggiornamenti: "Aggiornamenti", bloccoschermo: "Blocco dello schermo",
                  lockscreen: "Lock screen", sfondi: "Sfondo", batteria: "Stile icona batteria" }[id];
        return t || catName(id);
    }
    function leadOf(id) {
        return ({ barra: "Scegli lo stile, poi cosa mostrare. Si modifica anche col tasto destro sulla barra o sulla dock.",
                  widget: "I riquadri sul desktop. Si modificano anche col tasto destro su un widget o sul desktop.",
                  island: "La pillola nera al centro della barra: notifiche, musica, timer, Claude Code e stato del sistema.",
                  sfondo: "Sfondo del desktop e della schermata di blocco, aspetto dell'orologio e icona della batteria.",
                  batteria: "Come appare la batteria nella barra.",
                  lockscreen: "Come appare lo schermo quando il computer è bloccato o torna dallo standby.",
                  sfondi: "Scegli un'immagine per il desktop e per la schermata di blocco." })[id] || "";
    }
    function pageComponent(id) {
        if (id.indexOf("sys_") === 0) return pSys;
        return ({ wifi: pWifi, bluetooth: pBt, rete: pRete, schermo: pSchermo, risoluzione: pRisoluzione,
                  disposizione: pDisposizione, luce: pLuce, suono: pSuono, uscita: pUscita, notifiche: pNotifiche,
                  aspetto: pAspetto, colore: pColore, sfondo: pSfondo, sfondi: pSfondi, lockscreen: pLock, batteria: pBatteria, island: pIsland, barra: pBarra, widget: pWidget, utenti: pUtenti,
                  privacy: pPrivacy, bloccoschermo: pBlocco, generali: pGenerali, info: pInfo, aggiornamenti: pAggiornamenti })[id] || null;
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
                Row2 { title: "Risoluzione, dimensione e Hertz"; sub: win.screensList.length ? win.screensList[0].current + " · " + String(win.screensList[0].hz).replace(".", ",") + " Hz · " + Math.round(win.screensList[0].scale * 100) + "%" : ""; nav: true; onClicked: win.push("risoluzione") }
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
                                options: scr.modes.map(m => m.w + " × " + m.h + (m.rates.some(r => r.id === scr.preferred) ? " (consigliata)" : ""))
                                current: { for (var i = 0; i < scr.modes.length; i++) if (scr.modes[i].w + "x" + scr.modes[i].h === scr.current) return i; return 0; }
                                // stessa frequenza di adesso, se la nuova risoluzione ce l'ha
                                onPicked: (i) => {
                                    var same = scr.modes[i].rates.filter(r => Math.abs(r.hz - scr.hz) < 0.6)[0];
                                    win.cmd("refreshScreens", ["kscreen-doctor", "output." + scr.name + ".mode." + (same || scr.modes[i].rates[0]).id]);
                                }
                            } }
                        Row2 { title: "Frequenza di aggiornamento"; sub: rates.length > 1 ? "Più è alta, più i movimenti sono fluidi" : "Lo schermo ha una sola frequenza a questa risoluzione"
                            readonly property var rates: { var m = scr.modes.filter(m => m.w + "x" + m.h === scr.current)[0]; return m ? m.rates : []; }
                            id: hzRow
                            Combo2 {
                                options: hzRow.rates.map(r => String(r.hz).replace(".", ",") + " Hz")
                                current: { for (var i = 0; i < hzRow.rates.length; i++) if (hzRow.rates[i].id === scr.currentId) return i; return 0; }
                                onPicked: (i) => win.cmd("refreshScreens", ["kscreen-doctor", "output." + scr.name + ".mode." + hzRow.rates[i].id])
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
                Row2 { title: "Trasparenza della colonna a sinistra"
                    sub: win.transparency > 0 ? win.transparency + "% · lo sfondo sfocato si vede nelle app di ForkOS e in File" : "Spenta: colonna piena"
                    Slider2 { from: 0; to: 50
                        Component.onCompleted: value = win.transparency
                        onMoved: (v) => { var p = JSON.parse(JSON.stringify(win.prefs)); p.transparency = Math.round(v); win.prefs = p; }
                        onReleased: (v) => win.cmd("style", ["forkos-style", "transparency", String(Math.round(v))])
                    } }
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
                                onClicked: { win.accent = modelData; win.cmd("style", ["forkos-style", "accent", modelData]); } }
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
                        onPicked: (i) => { win.cmd("style", ["forkos-style", "radius", ids[i]]); }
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
    // ---------- Sfondo e stili ----------
    property string wallTarget: "desktop"      // con sfondi diversi: quale si sta scegliendo
    readonly property string defaultWall: "/usr/share/wallpapers/ForkOS/contents/images/3840x2160.png"
    function fileUrl(p) { p = String(p || ""); if (!p) p = defaultWall; return p.indexOf("file://") === 0 ? p : "file://" + p; }
    readonly property string deskWallUrl: fileUrl(prefs.wallpaper)
    readonly property string lockWallUrl: prefs.sameWallpaper === false ? fileUrl(prefs.lockWallpaper) : deskWallUrl
    function setWall(path) {
        var same = prefs.sameWallpaper !== false;
        if (same || wallTarget === "desktop") cmd("style", ["plasma-apply-wallpaperimage", path]);
        if (same || wallTarget === "lock") sys.apply("lockWallpaper", path);
        say(same ? "Sfondo cambiato" : (wallTarget === "lock" ? "Sfondo del blocco schermo cambiato" : "Sfondo del desktop cambiato"));
        refreshPrefs();
    }
    function lockSet(key, value) { sys.apply("lock." + key, value); refreshPrefs(); }
    function islandSet(key, value) { sys.apply("island." + key, value); refreshPrefs(); }
    readonly property var lk: prefs.lock || ({})
    readonly property var isl: prefs.island || ({})

    // anteprima della schermata di blocco (stessa disposizione di /usr/share/forkos/lockscreen)
    component LockPreview: Rectangle {
        id: lp
        property string wall: win.lockWallUrl
        property string layoutId: win.lk.Layout || "center"
        property bool showDate: win.lk.Date !== "false"
        property real k: width / 900
        radius: 12; clip: true; color: "#1d3c8f"
        Image { anchors.fill: parent; source: lp.wall; fillMode: Image.PreserveAspectCrop; sourceSize.width: 900; asynchronous: true }
        Rectangle { anchors.fill: parent; color: Qt.rgba(0.04, 0.06, 0.1, 0.25) }
        Column {
            id: clk
            spacing: 4 * lp.k
            x: lp.layoutId === "center" ? (lp.width - width) / 2 : lp.width * 0.07
            y: lp.layoutId === "bottom" ? lp.height * 0.91 - height : lp.height * (lp.layoutId === "center" ? 0.13 : 0.09)
            Behavior on x { SpringAnimation { spring: 3; damping: 0.3 } }
            Behavior on y { SpringAnimation { spring: 3; damping: 0.3 } }
            Text {
                anchors.horizontalCenter: lp.layoutId === "center" ? parent.horizontalCenter : undefined
                text: (win.lk.H24 === "false" ? "9:41" : "9:41") + (win.lk.Seconds === "true" ? ":27" : "") + (win.lk.H24 === "false" ? " AM" : "")
                color: win.lk.Color === "accent" ? Qt.lighter(win.accent, 1.6) : "white"
                font.pixelSize: (win.lk.Size === "small" ? 64 : 92) * lp.k
                font.weight: win.lk.Weight === "bold" ? Font.Bold : win.lk.Weight === "normal" ? Font.Normal : Font.ExtraLight
            }
            Text {
                anchors.horizontalCenter: lp.layoutId === "center" ? parent.horizontalCenter : undefined
                visible: lp.showDate; text: "martedì 15 dicembre"; color: "white"; opacity: 0.85
                font.pixelSize: 17 * lp.k
            }
        }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: lp.layoutId === "bottom" ? lp.height * 0.36 : lp.height * (lp.layoutId === "center" ? 0.6 : 0.56)
            Behavior on y { SpringAnimation { spring: 3; damping: 0.3 } }
            spacing: 8 * lp.k
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 70 * lp.k; height: width; radius: width / 2
                gradient: Gradient { GradientStop { position: 0; color: "#7aa7ff" } GradientStop { position: 1; color: win.accent } }
                border.width: 3 * lp.k; border.color: Qt.rgba(1, 1, 1, 0.35)
                Text { anchors.centerIn: parent; text: (win.info.realName || win.info.user || "U").charAt(0).toUpperCase(); color: "white"; font.pixelSize: 26 * lp.k; font.weight: Font.DemiBold }
            }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: win.info.realName || win.info.user || ""; color: "white"; font.pixelSize: 16 * lp.k; font.weight: Font.DemiBold }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 230 * lp.k; height: 36 * lp.k; radius: height / 2; color: Qt.rgba(1, 1, 1, 0.22)
                Text { x: 14 * lp.k; anchors.verticalCenter: parent.verticalCenter; text: "Password"; color: Qt.rgba(1, 1, 1, 0.75); font.pixelSize: 13 * lp.k }
            }
        }
    }

    Component {
        id: pSfondo
        ColumnLayout {
            spacing: 0
            RowLayout {
                Layout.fillWidth: true; Layout.bottomMargin: 16; spacing: 14
                Repeater {
                    model: [{ id: "lockscreen", name: "Lock screen" }, { id: "sfondi", name: "Sfondo" }]
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: width * 0.62 + 30
                        radius: 16; color: "transparent"
                        border.width: 2; border.color: hubArea.containsMouse ? win.accent : "transparent"
                        Column {
                            anchors.fill: parent; anchors.margins: 8; spacing: 6
                            Loader {
                                width: parent.width; height: parent.height - 26
                                sourceComponent: modelData.id === "lockscreen" ? hubLock : hubDesk
                                Component { id: hubLock; LockPreview {} }
                                Component { id: hubDesk; Rectangle { radius: 12; clip: true; color: "#1d3c8f"
                                    Image { anchors.fill: parent; source: win.deskWallUrl; fillMode: Image.PreserveAspectCrop; sourceSize.width: 600; asynchronous: true } } }
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; color: win.ink; font.pixelSize: 13 }
                        }
                        MouseArea { id: hubArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.push(modelData.id) }
                    }
                }
            }
            Group {
                Row2 { title: "Lock screen"; sub: "Layout e stile dell'orologio"; nav: true; onClicked: win.push("lockscreen") }
                Row2 { title: "Sfondo"; nav: true; onClicked: win.push("sfondi")
                    sub: win.prefs.sameWallpaper === false ? "Diverso per desktop e blocco schermo" : "Uguale per desktop e blocco schermo" }
                Row2 { title: "Stile icona batteria"; nav: true; onClicked: win.push("batteria")
                    sub: ({ no: "Senza percentuale", out: "Percentuale accanto all'icona" })[win.prefs.batteryPercent] || "Percentuale dentro l'icona" }
            }
        }
    }

    Component {
        id: pBatteria
        ColumnLayout {
            id: batPage
            spacing: 0
            readonly property var st: win.status.battery || ({ available: false })
            // anteprima su un pezzo di barra
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 120; Layout.bottomMargin: 16
                radius: 16; color: "#0b0f1a"; clip: true
                Image { anchors.fill: parent; source: win.deskWallUrl; fillMode: Image.PreserveAspectCrop; sourceSize.width: 800; asynchronous: true }
                Rectangle {
                    anchors.centerIn: parent; width: parent.width - 48; height: 36; radius: 12
                    color: win.dark ? "#c8161a22" : "#d8f4f6fa"
                    Row {
                        anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; spacing: 16
                        BatteryIcon { anchors.verticalCenter: parent.verticalCenter; size: 18; ink: win.ink; percent: win.prefs.batteryPercent || "in"
                            level: batPage.st.available ? batPage.st.value : 76; charging: !!batPage.st.charging }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: new Date().toLocaleString(Qt.locale("it_IT"), "ddd d MMM  HH:mm"); color: win.ink; font.pixelSize: 13 }
                    }
                }
            }
            Group {
                Row2 { title: "Percentuale"
                    Segmented { readonly property var ids: ["no", "in", "out"]; options: ["Nascosta", "Dentro", "Fuori"]
                        current: Math.max(0, ids.indexOf(win.prefs.batteryPercent || "in"))
                        onPicked: (i) => { sys.apply("batteryPercent", ids[i]); win.refreshPrefs(); } } }
            }
            Text { visible: !!win.status.battery && !batPage.st.available; text: "Questo computer non ha una batteria: l'icona compare solo sui portatili."
                color: win.ink2; font.pixelSize: 13; wrapMode: Text.Wrap; Layout.fillWidth: true }
        }
    }
    Component {
        id: pLock
        ColumnLayout {
            spacing: 0
            LockPreview { Layout.fillWidth: true; Layout.preferredHeight: width * 0.62; Layout.bottomMargin: 16 }
            Label2 { text: "Layout" }
            RowLayout {
                Layout.fillWidth: true; Layout.bottomMargin: 16; spacing: 12
                Repeater {
                    model: [{ id: "center", name: "Centrato" }, { id: "left", name: "In alto a sinistra" }, { id: "bottom", name: "In basso a sinistra" }]
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: width * 0.62 + 30
                        radius: 14; color: "transparent"
                        border.width: 2; border.color: (win.lk.Layout || "center") === modelData.id ? win.accent : "transparent"
                        Column {
                            anchors.fill: parent; anchors.margins: 6; spacing: 5
                            LockPreview { width: parent.width; height: parent.height - 24; layoutId: modelData.id; showDate: false }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; color: win.ink; font.pixelSize: 12 }
                        }
                        MouseArea { anchors.fill: parent; onClicked: win.lockSet("Layout", modelData.id) }
                    }
                }
            }
            Label2 { text: "Orologio" }
            Group {
                Row2 { title: "Stile"
                    Segmented { readonly property var ids: ["light", "normal", "bold"]; options: ["Sottile", "Normale", "Marcato"]
                        current: Math.max(0, ids.indexOf(win.lk.Weight || "light")); onPicked: (i) => win.lockSet("Weight", ids[i]) } }
                Row2 { title: "Dimensione"
                    Segmented { readonly property var ids: ["small", "big"]; options: ["Media", "Grande"]
                        current: Math.max(0, ids.indexOf(win.lk.Size || "big")); onPicked: (i) => win.lockSet("Size", ids[i]) } }
                Row2 { title: "Colore"
                    Segmented { readonly property var ids: ["white", "accent"]; options: ["Bianco", "Colore di sistema"]
                        current: Math.max(0, ids.indexOf(win.lk.Color || "white")); onPicked: (i) => win.lockSet("Color", ids[i]) } }
                Row2 { title: "Formato 24 ore"
                    Switch2 { on: win.lk.H24 !== "false"; onToggled: (v) => win.lockSet("H24", v ? "true" : "false") } }
                Row2 { title: "Mostra i secondi"
                    Switch2 { on: win.lk.Seconds === "true"; onToggled: (v) => win.lockSet("Seconds", v ? "true" : "false") } }
                Row2 { title: "Mostra la data"
                    Switch2 { on: win.lk.Date !== "false"; onToggled: (v) => win.lockSet("Date", v ? "true" : "false") } }
            }
            Group {
                Row2 { title: "Blocca automaticamente"; sub: "Si cambia in Privacy e sicurezza"; nav: true; onClicked: win.go("privacy") }
            }
        }
    }

    Component {
        id: pSfondi
        ColumnLayout {
            spacing: 0
            readonly property bool same: win.prefs.sameWallpaper !== false
            Group {
                Row2 { title: "Stesso sfondo per desktop e blocco schermo"
                    sub: win.prefs.sameWallpaper !== false ? "Cambi uno sfondo e cambiano tutti e due" : "Puoi scegliere due sfondi diversi"
                    Switch2 { on: win.prefs.sameWallpaper !== false
                        onToggled: (v) => { sys.apply("sameWallpaper", v ? "on" : "off");
                            if (v) sys.apply("lockWallpaper", String(win.deskWallUrl).replace("file://", ""));
                            win.wallTarget = "desktop"; win.refreshPrefs(); } } }
            }
            RowLayout {
                visible: win.prefs.sameWallpaper === false
                Layout.fillWidth: true; Layout.bottomMargin: 16; spacing: 14
                Repeater {
                    model: [{ id: "desktop", name: "Desktop" }, { id: "lock", name: "Schermata di blocco" }]
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: width * 0.56 + 30
                        radius: 16; color: "transparent"
                        border.width: 2; border.color: win.wallTarget === modelData.id ? win.accent : "transparent"
                        Column {
                            anchors.fill: parent; anchors.margins: 8; spacing: 6
                            Rectangle {
                                width: parent.width; height: parent.height - 26; radius: 12; clip: true; color: "#1d3c8f"
                                Image { anchors.fill: parent; source: modelData.id === "lock" ? win.lockWallUrl : win.deskWallUrl; fillMode: Image.PreserveAspectCrop; sourceSize.width: 600; asynchronous: true }
                                Text { visible: modelData.id === "lock"; anchors.centerIn: parent; text: "9:41"; color: "white"; font.pixelSize: 34; font.weight: Font.ExtraLight }
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; color: win.ink; font.pixelSize: 13
                                text: modelData.name + (win.wallTarget === modelData.id ? "  ·  stai scegliendo questo" : "") }
                        }
                        MouseArea { anchors.fill: parent; onClicked: win.wallTarget = modelData.id }
                    }
                }
            }
            Flow {
                Layout.fillWidth: true; Layout.bottomMargin: 16; spacing: 12
                Repeater {
                    model: win.walls
                    Rectangle {
                        width: 156; height: 100; radius: 12; color: win.group; clip: true
                        border.width: 3; border.color: wa.containsMouse ? win.accent : "transparent"
                        Image { anchors.fill: parent; anchors.margins: 3; source: "file://" + modelData.thumb; fillMode: Image.PreserveAspectCrop; sourceSize.width: 320; asynchronous: true }
                        MouseArea { id: wa; anchors.fill: parent; hoverEnabled: true; onClicked: win.setWall(modelData.file) }
                    }
                }
            }
            Group {
                Row2 { title: "Scegli un'immagine…"; nav: true; onClicked: fileDlg.open() }
                Row2 { title: "Schermata di accesso"; sub: "Usa lo stesso sfondo e lo stesso layout della schermata di blocco" }
            }
        }
    }

    // ---------- Fork Island ----------
    readonly property color islandBorder: isl.Border === "none" ? "transparent"
                                         : isl.Border === "custom" && /^#[0-9a-fA-F]{6}$/.test(isl.BorderColor || "") ? isl.BorderColor : accent
    Component {
        id: pIsland
        ColumnLayout {
            spacing: 0
            readonly property bool on: win.isl.Enabled !== "false"
            // anteprima: barra, pillola e isola aperta
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 130; Layout.bottomMargin: 16
                radius: 14; clip: true; color: "#1d3c8f"
                Image { anchors.fill: parent; source: win.deskWallUrl; fillMode: Image.PreserveAspectCrop; sourceSize.width: 800; asynchronous: true }
                Rectangle { width: parent.width; height: 30; color: win.dark ? Qt.rgba(0.08, 0.09, 0.11, 0.7) : Qt.rgba(1, 1, 1, 0.6) }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 4
                    width: win.isl.Music !== "false" ? 170 : 26; height: 22; radius: 11; color: win.isl.Background || "#0a0b0e"
                    border.width: win.isl.Border === "none" ? 0 : 2; border.color: win.islandBorder
                    opacity: parent.parent.on ? 1 : 0; scale: parent.parent.on ? 1 : 0.6
                    Behavior on width { SpringAnimation { spring: 3.4; damping: 0.3 } }
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    Behavior on scale { SpringAnimation { spring: 4; damping: 0.35 } }
                    Text { visible: parent.width > 100; anchors.centerIn: parent; text: "Canzone preferita"; color: "white"; font.pixelSize: 11 }
                }
                Rectangle {
                    id: islPrev
                    anchors.horizontalCenter: parent.horizontalCenter; y: 38
                    width: 330; height: 80; radius: 24; color: win.isl.Background || "#0a0b0e"
                    readonly property color ink: color.hslLightness > 0.6 ? "#15171c" : "#ffffff"
                    border.width: win.isl.Border === "none" ? 0 : 1.5; border.color: win.islandBorder
                    opacity: parent.parent.on ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    Behavior on color { ColorAnimation { duration: 180 } }
                    Row {
                        anchors.centerIn: parent; spacing: 16
                        Repeater {
                            model: (win.isl.Metrics || "cpu,ram,temp").split(",")
                            Column {
                                width: 88; spacing: 3
                                Text { text: win.metricNames[modelData] || ""; color: islPrev.ink; opacity: 0.65; font.pixelSize: 11 }
                                Text { text: ({ cpu: "12%", gpu: "8%", ram: "3,1 GB", temp: "46 °C", fan: "1850 g/m", disk: "122 GB", net: "4,2 MB/s", batt: "76%" })[modelData] || ""; color: islPrev.ink; font.pixelSize: 15; font.weight: Font.DemiBold }
                                Rectangle { width: parent.width; height: 5; radius: 2.5; color: Qt.rgba(islPrev.ink.r, islPrev.ink.g, islPrev.ink.b, 0.16)
                                    Rectangle { height: 5; radius: 2.5; width: parent.width * (0.2 + index * 0.18); color: win.isl.Bar === "custom" ? (win.isl.BarColor || "#22D3EE") : win.accent } }
                            }
                        }
                    }
                }
            }
            Group {
                Row2 { title: "Mostra Fork Island"; sub: "Se la spegni, la barra resta senza pillola"
                    Switch2 { on: win.isl.Enabled !== "false"; onToggled: (v) => win.islandSet("Enabled", v ? "true" : "false") } }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 0
                opacity: parent.on ? 1 : 0.4; enabled: parent.on
                Label2 { text: "Sfondo dell'isola" }
                Group {
                    Swatches { colors: ["#0a0b0e", "#23262e", "#101f45", "#2a1240", "#0c2b22"]; current: win.isl.Background || "#0a0b0e"; onPicked: (c) => win.islandSet("Background", c) }
                }
                Label2 { text: "Bordo colorato" }
                Group {
                    Row2 { title: "Bordo"
                        Segmented { readonly property var ids: ["accent", "custom", "none"]; options: ["Colore di sistema", "Personalizzato", "Nessuno"]
                            current: Math.max(0, ids.indexOf(win.isl.Border || "accent")); onPicked: (i) => win.islandSet("Border", ids[i]) } }
                    Swatches { visible: win.isl.Border === "custom"; colors: ["#22D3EE"].concat(win.accents).concat(["#FFFFFF"]); current: win.isl.BorderColor || ""; onPicked: (c) => win.islandSet("BorderColor", c) }
                }
                Label2 { text: "Barre e misure" }
                Group {
                    Row2 { title: "Colore delle barre"
                        Segmented { options: ["Colore di sistema", "Personalizzato"]; current: win.isl.Bar === "custom" ? 1 : 0; onPicked: (i) => win.islandSet("Bar", i ? "custom" : "accent") } }
                    Swatches { visible: win.isl.Bar === "custom"; colors: ["#22D3EE", "#34C759", "#FDBC2F", "#FF5F57", "#c084fc"]; current: win.isl.BarColor || "#22D3EE"; onPicked: (c) => win.islandSet("BarColor", c) }
                    Repeater {
                        model: ["A sinistra", "Al centro", "A destra"]
                        Row2 {
                            id: mrow
                            readonly property int slot: index
                            readonly property var chosen: (win.isl.Metrics || "cpu,ram,temp").split(",")
                            // solo le misure che questo computer ha davvero
                            readonly property var ids: Object.keys(win.metricNames).filter(k => win.desk.sensors.indexOf(k) >= 0 || k === chosen[slot])
                            title: modelData; sub: index === 0 ? "Le misure che il computer non ha non compaiono" : ""
                            Combo2 {
                                options: mrow.ids.map(k => win.metricNames[k])
                                current: Math.max(0, mrow.ids.indexOf(mrow.chosen[mrow.slot]))
                                onPicked: (i) => { var l = mrow.chosen.slice(), was = l[mrow.slot], n = mrow.ids[i], o = l.indexOf(n); if (o >= 0) l[o] = was; l[mrow.slot] = n; win.islandSet("Metrics", l.join(",")); }
                            }
                        }
                    }
                }
                Label2 { text: "Riquadro libero" }
                Group {
                    Row2 { title: "Mostra"; sub: "Il promemoria e l'impegno arrivano dall'app Promemoria"
                        Combo2 {
                            readonly property var ids: ["timer", "reminder", "event", "weather", "none"]
                            options: ["Avvio rapido del timer", "Prossimo promemoria", "Prossimo impegno con orario", "Meteo", "Niente"]
                            current: Math.max(0, ids.indexOf(win.isl.Extra || (win.isl.QuickTimer === "false" ? "none" : "timer")))
                            onPicked: (i) => win.islandSet("Extra", ids[i])
                        } }
                }
                Label2 { text: "Ordine dei riquadri (trascina)" }
                Group {
                    Ordine {
                        ids: (win.isl.Order || "music,system,extra").split(",")
                        names: ({ music: "Musica", system: "Stato del sistema", extra: "Riquadro libero" })
                        subs: ({ music: "Solo quando c'è un brano" })
                        onMoved: (l) => win.islandSet("Order", l.join(","))
                    }
                }
                Label2 { text: "Cosa mostra" }
                Group {
                    Repeater {
                        model: [{ k: "Notifications", t: "Notifiche", s: "Compaiono nell'isola e dopo 7 secondi rientrano nella pillola" },
                                { k: "Claude", t: "Claude Code", s: "Cronometro mentre Claude risponde nel Terminale" },
                                { k: "Music", t: "Musica in riproduzione", s: "Copertina, titolo e comandi (Spotify, Firefox, VLC…)" },
                                { k: "Timer", t: "Timer", s: "Il conto alla rovescia nella pillola" },
                                { k: "System", t: "Stato del sistema", s: "Le tre misure scelte sopra, nell'isola aperta" }]
                        Row2 { title: modelData.t; sub: modelData.s; hoverAll: true
                            onClicked: win.islandSet(modelData.k, win.isl[modelData.k] === "false" ? "true" : "false")
                            Check2 { on: win.isl[modelData.k] !== "false" } }
                    }
                }
                Group {
                    Row2 { title: "Rimbalzo all'apertura e alla chiusura"
                        Switch2 { on: win.isl.Bounce !== "false"; onToggled: (v) => win.islandSet("Bounce", v ? "true" : "false") } }
                }
            }
        }
    }
    FileDialog {
        id: fileDlg
        title: "Scegli lo sfondo"
        nameFilters: ["Immagini (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: win.setWall(decodeURIComponent(String(selectedFile).replace("file://", "")))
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
            // la sezione dello stile in uso viene per prima
            Repeater {
                model: win.prefs.mode === "windows" ? ["windows", "mac"] : ["mac", "windows"]
                ColumnLayout {
                    id: sec
                    readonly property bool mac: modelData === "mac"
                    readonly property bool active: (win.prefs.mode === "windows") !== mac
                    readonly property string key: mac ? "bar" : "winbar"
                    Layout.fillWidth: true; spacing: 0
                    enabled: win.deskReady && !win.deskBusy
                    opacity: win.deskReady ? 1 : 0.5
                    Label2 { text: sec.mac ? "Barra e Dock" : "Barra di Windows"; font.pixelSize: 15; color: win.ink; Layout.topMargin: 6 }
                    Group {
                        Row2 { title: "Modifica sul desktop"; sub: sec.active ? "Trascina, aggiungi e togli elementi e app" : "Prima scegli questo stile qui sopra"
                            Button2 { text: win.deskBusy ? "Applico…" : "Modifica"; primary: true; opacity: sec.active ? 1 : 0.4; onClicked: if (sec.active) sys.open("forkos-modifica barra") } }
                        Row2 { visible: sec.mac; title: "Posizione della dock"
                            Segmented { readonly property var ids: ["left", "bottom", "right"]; options: ["Sinistra", "In basso", "Destra"]; current: Math.max(0, ids.indexOf(win.desk.dockPos)); onPicked: (i) => win.deskSet({ dockPos: ids[i] }) } }
                        Row2 { visible: sec.mac; title: "Cestino nella dock"
                            Switch2 { on: win.desk.trash; onToggled: (v) => win.deskSet({ trash: v }) } }
                        Row2 { visible: !sec.mac; title: "App"
                            Segmented { options: ["A sinistra", "Al centro"]; current: win.desk.winAlign === "left" ? 0 : 1; onPicked: (i) => win.deskSet({ winAlign: i ? "center" : "left" }) } }
                    }
                    Label2 { text: "Elementi della barra" }
                    Group {
                        Repeater {
                            model: Object.keys(win.barNames).filter(k => sec.mac || k !== "appmenu")
                            Row2 {
                                id: brow
                                readonly property bool shown: win.desk[sec.key].indexOf(modelData) >= 0
                                title: win.barNames[modelData]; sub: win.barSubs[modelData] || ""; hoverAll: true
                                onClicked: win.deskRun(["toggle", sec.mac ? "mac" : "windows", modelData])
                                Check2 { on: brow.shown }
                            }
                        }
                    }
                }
            }
        }
    }
    Component {
        id: pWidget
        ColumnLayout {
            spacing: 0
            enabled: win.deskReady && !win.deskBusy
            opacity: win.deskReady ? 1 : 0.5
            Group {
                Row2 { title: "Modifica sul desktop"; sub: "Sposta i widget dove vuoi, aggiungili e toglili"
                    Button2 { text: win.deskBusy ? "Applico…" : "Modifica"; primary: true; onClicked: sys.open("forkos-modifica widget") } }
            }
            Label2 { text: "Widget" }
            Group {
                Repeater {
                    model: win.widgetNames
                    Row2 {
                        id: wrow
                        readonly property bool shown: win.desk.widgets.some(w => w.kind === modelData[0])
                        title: modelData[1]; sub: shown ? "Sul desktop" : ""
                        Button2 { text: wrow.shown ? "Rimuovi" : "Aggiungi"; onClicked: win.deskRun([wrow.shown ? "widget-remove" : "widget-add", modelData[0]]) }
                    }
                }
            }
            Label2 { text: "Meteo" }
            Group {
                Row2 { title: "Città"; sub: "Vale per il widget, la barra e la Fork Island"
                    SearchField {
                        id: cityField
                        width: 200; glyph: ""; placeholder: "Roma"
                        Component.onCompleted: text = win.prefs.city || "Roma"
                        onAccepted: { sys.apply("city", text); win.refreshPrefs(); win.say("Città salvata"); }
                    }
                    Button2 { text: "Salva"; onClicked: cityField.accepted() } }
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
                Row2 { title: "Password salvate"; sub: "Si aprono con KeePassXC"; nav: true; onClicked: sys.open("keepassxc") }
            }
            Group {
                Row2 { title: "Cronologia dei file recenti"; nav: true; onClicked: win.kde("kcm_recentFiles") }
                Row2 { title: "Permessi delle app (Flatpak)"; nav: true; onClicked: win.kde("kcm_app-permissions") }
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
                Row2 { title: "Aggiornamenti"; sub: win.upd.nuova && !win.upd.riavvio ? "ForkOS " + win.upd.nuova + " è disponibile" : "ForkOS, sistema e app"; nav: true; onClicked: win.push("aggiornamenti") }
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
    // Anteprima approvata: docs/mockups/forkos-aggiornamenti.html
    Component {
        id: pAggiornamenti
        ColumnLayout {
            id: ua
            spacing: 0
            readonly property var u: win.upd
            readonly property bool fresh: !!u.nuova && !u.riavvio
            readonly property string mode: win.updBusy ? "corso" : win.updError !== "" ? "errore" : u.riavvio ? "riavvio"
                : win.updPhase === "cerco" ? "cerco" : u.errore ? "rete" : fresh ? "nuova" : "ok"
            function when(t) {
                if (!t) return "Mai controllato";
                var d = new Date(t * 1000), h = Qt.formatTime(d, "HH:mm");
                return "Ultimo controllo: " + (d.toDateString() === new Date().toDateString() ? "oggi alle " + h : d.toLocaleDateString(Qt.locale("it_IT"), "d MMMM") + " alle " + h);
            }
            Group {
                Item {
                    Layout.fillWidth: true; implicitHeight: Math.max(104, hero.implicitHeight + 40)
                    RowLayout {
                        id: hero
                        anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 20; anchors.rightMargin: 18
                        spacing: 18
                        Rectangle {
                            Layout.preferredWidth: 64; Layout.preferredHeight: 64; radius: 16
                            gradient: Gradient { GradientStop { position: 0; color: "#2563eb" } GradientStop { position: 1; color: "#7c3aed" } }
                            Canvas {     // la forcella di ForkOS
                                anchors.centerIn: parent; width: 36; height: 36
                                onPaint: {
                                    var c = getContext("2d"), k = 1.5; c.reset(); c.strokeStyle = "white"; c.lineWidth = 3.3; c.lineCap = "round"; c.scale(1, 1);
                                    [[6, 5], [18, 5], [12, 19]].forEach(function(p) { c.beginPath(); c.arc(p[0] * k, p[1] * k, 3, 0, 7); c.stroke(); });
                                    c.beginPath(); c.moveTo(6 * k, 7 * k); c.lineTo(6 * k, 9 * k); c.quadraticCurveTo(6 * k, 12 * k, 9 * k, 12 * k); c.lineTo(15 * k, 12 * k);
                                    c.quadraticCurveTo(18 * k, 12 * k, 18 * k, 9 * k); c.lineTo(18 * k, 7 * k); c.moveTo(12 * k, 12 * k); c.lineTo(12 * k, 17 * k); c.stroke();
                                }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 4
                            Text {
                                Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 18; font.weight: Font.DemiBold
                                color: ua.mode === "errore" ? (win.dark ? "#f59e0b" : "#b45309") : win.ink
                                text: {
                                    var n = win.updBack ? "ForkOS " + (ua.u.precedente || "") : "ForkOS " + (ua.u.nuova || "");
                                    switch (ua.mode) {
                                    case "corso": return ({ password: "In attesa della password…", preparo: "Preparo l'aggiornamento…", scarico: "Scarico " + n + "…",
                                        controllo: "Controllo la firma…", salvo: "Salvo la versione attuale…" })[win.updPhase] || (win.updBack ? "Rimetto " + n + "…" : "Installo " + n + "…");
                                    case "errore": return win.updBack ? "Ripristino non riuscito" : "Aggiornamento non riuscito";
                                    case "riavvio": return "ForkOS " + ua.u.riavvio + " è installato";
                                    case "nuova": return n + " è disponibile";
                                    case "cerco": return "Cerco aggiornamenti…";
                                    }
                                    return "ForkOS " + (ua.u.versione || "") + (ua.mode === "ok" ? " è aggiornato" : "");
                                }
                            }
                            Text {
                                Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 12; color: win.ink2
                                text: {
                                    switch (ua.mode) {
                                    case "corso": return win.updPhase === "password" ? "Serve l'autorizzazione di un amministratore" : win.updPct + "% · non spegnere il computer";
                                    case "errore": return win.updError;
                                    case "rete": return ua.u.errore;
                                    case "riavvio": return "Riavvia per completare. Puoi anche continuare a lavorare e farlo dopo.";
                                    case "nuova": return "Hai la " + ua.u.versione + " · " + (ua.u.byte < 1e6 ? Math.round((ua.u.byte || 0) / 1e3) + " KB" : (ua.u.byte / 1e6).toFixed(ua.u.byte < 1e7 ? 1 : 0).replace(".", ",") + " MB") + " da scaricare";
                                    }
                                    return ua.when(ua.u.quando);
                                }
                            }
                            Rectangle {
                                visible: ua.mode === "corso" && win.updPhase !== "password"
                                Layout.fillWidth: true; Layout.preferredHeight: 6; Layout.topMargin: 6; radius: 3; color: win.chip
                                Rectangle { height: 6; radius: 3; color: win.accent; width: parent.width * win.updPct / 100; Behavior on width { NumberAnimation { duration: 300 } } }
                            }
                        }
                        Row {
                            spacing: 8
                            Button2 { visible: ua.mode === "corso" && (win.updPhase === "preparo" || win.updPhase === "scarico"); text: "Annulla"; onClicked: sys.send("updRun", "annulla") }
                            Button2 { visible: ua.mode === "nuova"; text: "Aggiorna"; primary: true; onClicked: win.updRun(false) }
                            Button2 { visible: ua.mode === "ok" || ua.mode === "rete"; text: ua.mode === "rete" ? "Riprova" : "Cerca aggiornamenti"; onClicked: win.updCheck() }
                            Button2 { visible: ua.mode === "errore"; text: "Riprova"; primary: true; onClicked: win.updRun(win.updBack) }
                            Button2 { visible: ua.mode === "riavvio"; text: "Riavvia ora"; primary: true
                                onClicked: win.cmd("x", ["sh", "-c", "dbus-send --session --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.StartServiceByName string:org.kde.LogoutPrompt uint32:0 >/dev/null 2>&1; "
                                    + "for i in 1 2 3 4 5 6 7 8 9 10; do dbus-send --session --print-reply --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptReboot >/dev/null 2>&1 && exit 0; sleep 0.3; done"]) }
                        }
                    }
                }
            }
            Label2 { visible: news.visible; text: "Novità di ForkOS " + (ua.u.nuova || "") }
            Group {
                id: news
                visible: (ua.u.novita || []).length > 0 && ua.fresh
                Item {
                    Layout.fillWidth: true; implicitHeight: newsCol.implicitHeight + 24
                    Column {
                        id: newsCol; x: 16; y: 12; width: parent.width - 32; spacing: 6
                        Repeater {
                            model: ua.u.novita || []
                            Row {
                                spacing: 10
                                Text { text: "•"; color: win.ink2; font.pixelSize: 14 }
                                Text { width: newsCol.width - 20; text: modelData; textFormat: Text.PlainText; color: win.ink; font.pixelSize: 14; wrapMode: Text.Wrap }
                            }
                        }
                    }
                }
            }
            Group {
                Row2 { title: "App e componenti di sistema"
                    sub: win.updApps > 0 ? (win.updApps === 1 ? "1 aggiornamento" : win.updApps + " aggiornamenti") + " da Ubuntu e Flathub" : win.updApps === 0 ? "Tutto aggiornato" : "Da Ubuntu e Flathub"
                    Button2 { text: "Mostra"; onClicked: sys.open("forkos-software --updates") } }
            }
            Group {
                Row2 { title: "Cerca da solo ogni giorno"; sub: "Ti avvisa e basta: si installa solo quando premi Aggiorna"
                    Switch2 { on: win.prefs.autoUpdate !== false; onToggled: (v) => { sys.apply("autoUpdate", v ? "on" : "off"); win.refreshPrefs(); } } }
                Row2 { title: "Versione precedente"; visible: !!ua.u.precedente && !win.updBusy
                    sub: "ForkOS " + (ua.u.precedente || "") + " è salvata su questo PC"
                    Button2 { text: win.updAsk ? "Conferma" : "Ripristina…"; primary: win.updAsk
                        onClicked: { if (win.updAsk) { win.updAsk = false; win.updRun(true); } else { win.updAsk = true; win.say("Rimetto le parti di ForkOS di prima: premi Conferma"); } } } }
            }
        }
    }
    Component {
        id: pInfo
        ColumnLayout {
            spacing: 0
            Group {
                Row2 { title: "Sistema"; Value { text: win.info.pretty || "" } }
                Row2 { title: "Nome della build"; visible: !!win.info.build; Value { text: win.info.build || "" } }
                Row2 { title: "Nome del computer"; Value { text: win.info.host || "" } }
                Row2 { title: "Processore"; Value { text: (win.info.cpu || "") + (win.info.cores ? " · " + win.info.cores + " core" : "") } }
                Row2 { title: "Memoria"; Value { text: win.info.memory ? win.gb(win.info.memory) : "" } }
                Row2 { title: "Disco"; Value { text: win.info.diskTotal ? win.gb(win.info.diskUsed) + " usati su " + win.gb(win.info.diskTotal) : "" } }
                Row2 { title: "Kernel"; Value { text: win.info.kernel || "" } }
            }
            More { title: "Informazioni sul sistema"; sub: "Processore, memoria, grafica, dischi e altro"; onClicked: sys.open("forkos-informazioni") }
        }
    }

    // ---------- Informazioni sul sistema ----------
    // sfondo scuro di ForkOS con il logo dentro (docs/mockups/forkos-fase2-ritocchi.html).
    // Stesse curve dello sfondo "Biforcazione" (builder/tools/render-assets.py).
    component InfoHero: Canvas {
        id: hero
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset();
            var w = width, h = height, r = 16;
            c.beginPath(); c.moveTo(r, 0); c.arcTo(w, 0, w, h, r); c.arcTo(w, h, 0, h, r); c.arcTo(0, h, 0, 0, r); c.arcTo(0, 0, w, 0, r); c.closePath(); c.clip();
            var k = w / 1600; c.scale(k, k); c.translate(0, -0.08 * (900 - h / k));
            var a = c.createLinearGradient(0, 0, 1600, 900); a.addColorStop(0, "#0b0f1a"); a.addColorStop(1, "#101a33");
            c.fillStyle = a; c.fillRect(0, 0, 1600, 900);
            var b = c.createLinearGradient(-100, 0, 1700, 0); b.addColorStop(0, "#1d4ed8"); b.addColorStop(1, "#22D3EE");
            c.strokeStyle = b; c.lineWidth = 150; c.globalAlpha = 0.8;
            c.beginPath(); c.moveTo(-100, 760); c.bezierCurveTo(400, 760, 560, 640, 820, 560); c.bezierCurveTo(1080, 480, 1200, 300, 1700, 240); c.stroke();
            c.lineWidth = 110; c.globalAlpha = 0.35;
            c.beginPath(); c.moveTo(-100, 760); c.bezierCurveTo(400, 760, 640, 720, 900, 740); c.bezierCurveTo(1160, 760, 1300, 820, 1700, 860); c.stroke();
        }
        Image {
            anchors.centerIn: parent; height: parent.height * 0.68; width: height * 495 / 524
            source: "file:///usr/share/forkos/logos/forkos-logo.svg"; fillMode: Image.PreserveAspectFit
            sourceSize.width: 495; sourceSize.height: 524
        }
    }
    function sysText() {
        var t = [], ids = infoCats;
        for (var i = 0; i < ids.length; i++) {
            if (!ids[i] || !sysData[ids[i].id]) continue;
            t.push("== " + ids[i].name + " ==");
            var gs = sysData[ids[i].id].groups || [];
            for (var g = 0; g < gs.length; g++) {
                if (gs[g].label) t.push("[" + gs[g].label + "]");
                for (var r = 0; r < gs[g].rows.length; r++) t.push(gs[g].rows[r][0] + ": " + gs[g].rows[r][1]);
            }
            t.push("");
        }
        return t.join("\n");
    }
    TextEdit { id: clip; visible: false }
    Component {
        id: pSys
        ColumnLayout {
            spacing: 0
            readonly property var sec: win.sysData[win.page] || null
            Text { visible: !parent.sec; text: "Raccolta delle informazioni…"; color: win.ink2; font.pixelSize: 14; Layout.bottomMargin: 16 }
            // intestazione con il logo (solo Informazioni)
            ColumnLayout {
                visible: !!(parent.sec && parent.sec.header)
                Layout.fillWidth: true; Layout.bottomMargin: 16; spacing: 10
                InfoHero { Layout.fillWidth: true; Layout.preferredHeight: Math.round(width * 0.29) }
                Text { Layout.alignment: Qt.AlignHCenter; text: parent.parent.sec && parent.parent.sec.header ? parent.parent.sec.header.line : ""; color: win.ink2; font.pixelSize: 14 }
            }
            // barra della memoria
            Group {
                id: memGroup
                visible: !!(parent.sec && parent.sec.bar)
                readonly property var bar: parent.sec && parent.sec.bar ? parent.sec.bar : ({ used: 0, cache: 0, total: 1, labels: [] })
                ColumnLayout {
                    Layout.fillWidth: true; Layout.margins: 16; spacing: 9
                    Rectangle {
                        Layout.fillWidth: true; height: 14; radius: 7; color: win.chip; clip: true
                        Rectangle { id: usedBar; width: parent.width * memGroup.bar.used / Math.max(1, memGroup.bar.total); height: parent.height; color: win.accent }
                        Rectangle { x: usedBar.width; width: parent.width * memGroup.bar.cache / Math.max(1, memGroup.bar.total); height: parent.height; color: Qt.lighter(win.accent, 1.55) }
                    }
                    Row {
                        spacing: 18
                        Repeater { model: memGroup.bar.labels
                            Text { text: (index < 2 ? "■ " : "") + modelData; color: index === 0 ? win.accent : win.ink2; font.pixelSize: 13 } }
                    }
                }
            }
            Repeater {
                model: parent.sec ? parent.sec.groups : []
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0
                    Label2 { visible: !!modelData.label; text: modelData.label || "" }
                    Group {
                        Repeater {
                            model: modelData.rows
                            Row2 { title: modelData[0]; Value { text: modelData[1] } }
                        }
                    }
                }
            }
            RowLayout {
                visible: win.page === "sys_info" && !!parent.sec
                Layout.bottomMargin: 16; spacing: 10
                Button2 { text: "Copia le informazioni"
                    onClicked: { clip.text = win.sysText(); clip.selectAll(); clip.copy(); win.say("Informazioni copiate"); } }
                Button2 { text: "Aggiorna"; onClicked: win.ask("sysinfo", ["sysinfo"]) }
            }
            More { visible: !!parent.sec; title: "Altri dettagli"; sub: "Il Centro informazioni di KDE, con i dettagli tecnici"
                onClicked: sys.open("kinfocenter " + parent.sec.kcm) }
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
            color: win.pop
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
    // colori pronti più "Altro…"
    component Swatches: Flow {
        id: sws
        property var colors: []
        property string current: ""
        signal picked(string c)
        Layout.fillWidth: true; Layout.margins: 14; spacing: 12
        readonly property bool custom: colors.map(c => c.toLowerCase()).indexOf(current.toLowerCase()) < 0
        Repeater {
            model: sws.colors.concat(sws.custom && sws.current !== "" ? [sws.current] : [])
            Rectangle {
                width: 28; height: 28; radius: 14; color: modelData
                border.width: 1; border.color: Qt.rgba(win.ink.r, win.ink.g, win.ink.b, 0.25)
                Rectangle { anchors.centerIn: parent; width: 36; height: 36; radius: 18; color: "transparent"; border.width: 2; border.color: win.ink; visible: sws.current.toLowerCase() === modelData.toLowerCase() }
                MouseArea { anchors.fill: parent; onClicked: sws.picked(modelData) }
            }
        }
        Button2 { height: 28; text: "Altro…"; onClicked: { colorDlg.target = sws; colorDlg.selectedColor = sws.current || "#2563EB"; colorDlg.open(); } }
    }
    // righe che si trascinano per cambiare ordine
    component Ordine: Item {
        id: ord
        property var ids: []
        property var names: ({})
        property var subs: ({})
        signal moved(var ids)
        property var live: ids
        onIdsChanged: live = ids
        readonly property int rowH: 54
        Layout.fillWidth: true; implicitHeight: rowH * ids.length
        Repeater {
            model: ord.names ? Object.keys(ord.names) : []
            Rectangle {
                id: orow
                readonly property int pos: ord.live.indexOf(modelData)
                property bool held: ha.pressed
                property real dragY: 0
                visible: pos >= 0
                width: ord.width; height: ord.rowH; radius: 16; z: held ? 5 : 0
                y: held ? dragY : pos * ord.rowH
                color: held ? win.card : "transparent"
                Behavior on y { enabled: !orow.held; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Rectangle { x: 16; width: parent.width - 16; height: 1; color: win.line; visible: orow.pos > 0 && !orow.held }
                Glyph { x: 16; anchors.verticalCenter: parent.verticalCenter; kind: "grip"; color: win.ink2; size: 16 }
                Column {
                    x: 46; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                    Text { text: ord.names[modelData]; color: win.ink; font.pixelSize: 14 }
                    Text { text: ord.subs[modelData] || ""; visible: text !== ""; color: win.ink2; font.pixelSize: 12 }
                }
                MouseArea {
                    id: ha
                    anchors.fill: parent; preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real grab: 0
                    onPressed: (m) => { grab = m.y; orow.dragY = orow.pos * ord.rowH; }
                    onPositionChanged: (m) => {
                        if (!pressed) return;
                        orow.dragY = Math.max(0, Math.min(ord.height - ord.rowH, mapToItem(ord, 0, m.y).y - grab));
                        var to = Math.round(orow.dragY / ord.rowH), l = ord.live.slice(), at = l.indexOf(modelData);
                        if (to !== at) { l.splice(at, 1); l.splice(to, 0, modelData); ord.live = l; }
                    }
                    onReleased: if (ord.live.join() !== ord.ids.join()) ord.moved(ord.live)
                }
            }
        }
    }
    ColorDialog {
        id: colorDlg
        title: "Scegli un colore"
        property var target: null
        onAccepted: if (target) target.picked(String(selectedColor).slice(0, 7))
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
            // tenuto premuto si allarga, come sui telefoni
            width: swArea.pressed ? 25 : 20; height: 20; radius: 10; y: 4
            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            x: sw.on ? sw.width - width - 4 : 4
            color: "white"
            Behavior on x { SpringAnimation { spring: 4.5; damping: 0.32; epsilon: 0.3 } }
        }
        MouseArea { id: swArea; anchors.fill: parent; onClicked: { sw.on = !sw.on; sw.toggled(sw.on); } }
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
        scale: ba.pressed ? 0.93 : 1
        Behavior on scale { SpringAnimation { spring: 5; damping: 0.34; epsilon: 0.003 } }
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
        // "moved" al massimo ogni 120 ms e solo se il valore è cambiato: ogni
        // "moved" avvia un comando (volume, luminosità); a ogni pixel la CPU andava al 100%
        property real sent: NaN
        function send() { var v = Math.round(sl.value); if (v !== sl.sent) { sl.sent = v; sl.moved(sl.value); } }
        Timer { id: throttle; interval: 120; onTriggered: sl.send() }
        MouseArea {
            anchors.fill: parent
            function at(mx) { var f = Math.max(0, Math.min(1, mx / width)); sl.value = sl.from + f * (sl.to - sl.from); if (!throttle.running) throttle.start(); }
            onPressed: (m) => { sl.sent = NaN; at(m.x); }
            onPositionChanged: (m) => at(m.x)
            onReleased: { throttle.stop(); sl.send(); sl.released(sl.value); }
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
            radius: 14; color: win.pop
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
            case "widget": c.strokeRect(0.14 * s, 0.14 * s, 0.3 * s, 0.3 * s); c.strokeRect(0.58 * s, 0.14 * s, 0.3 * s, 0.3 * s); c.strokeRect(0.14 * s, 0.58 * s, 0.74 * s, 0.3 * s); break;
            case "grip": L([0.2, 0.36, 0.8, 0.36]); L([0.2, 0.64, 0.8, 0.64]); break;
            case "wall": c.strokeRect(0.14 * s, 0.2 * s, 0.72 * s, 0.6 * s); L([0.2, 0.72, 0.42, 0.48, 0.58, 0.62, 0.68, 0.52, 0.8, 0.72]); break;
            case "island": c.beginPath(); c.moveTo(0.38 * s, 0.32 * s); c.arc(0.38 * s, 0.5 * s, 0.18 * s, -0.5 * Math.PI, 0.5 * Math.PI, true); c.lineTo(0.62 * s, 0.68 * s); c.arc(0.62 * s, 0.5 * s, 0.18 * s, 0.5 * Math.PI, -0.5 * Math.PI, true); c.closePath(); c.fill(); break;
            case "info": c.beginPath(); c.arc(0.5 * s, 0.5 * s, 0.36 * s, 0, 2 * Math.PI); c.stroke(); L([0.5, 0.46, 0.5, 0.7]); c.beginPath(); c.arc(0.5 * s, 0.32 * s, 0.04 * s, 0, 2 * Math.PI); c.fill(); break;
            case "cpu": c.strokeRect(0.26 * s, 0.26 * s, 0.48 * s, 0.48 * s); c.fillRect(0.4 * s, 0.4 * s, 0.2 * s, 0.2 * s);
                L([0.4, 0.1, 0.4, 0.26]); L([0.6, 0.1, 0.6, 0.26]); L([0.4, 0.74, 0.4, 0.9]); L([0.6, 0.74, 0.6, 0.9]);
                L([0.1, 0.4, 0.26, 0.4]); L([0.1, 0.6, 0.26, 0.6]); L([0.74, 0.4, 0.9, 0.4]); L([0.74, 0.6, 0.9, 0.6]); break;
            case "mem": c.strokeRect(0.12 * s, 0.3 * s, 0.76 * s, 0.34 * s); L([0.3, 0.64, 0.3, 0.8]); L([0.5, 0.64, 0.5, 0.8]); L([0.7, 0.64, 0.7, 0.8]); break;
            case "disk": c.strokeRect(0.14 * s, 0.24 * s, 0.72 * s, 0.52 * s); L([0.14, 0.56, 0.86, 0.56]); c.beginPath(); c.arc(0.72 * s, 0.66 * s, 0.035 * s, 0, 2 * Math.PI); c.fill(); break;
            case "usb": L([0.5, 0.88, 0.5, 0.14]); L([0.38, 0.26, 0.5, 0.12, 0.62, 0.26]); L([0.5, 0.62, 0.28, 0.48, 0.28, 0.36]); L([0.5, 0.52, 0.72, 0.4, 0.72, 0.3]); break;
            case "batt": c.strokeRect(0.12 * s, 0.3 * s, 0.66 * s, 0.4 * s); c.fillRect(0.2 * s, 0.38 * s, 0.38 * s, 0.24 * s); L([0.86, 0.42, 0.86, 0.58]); break;
            case "bar": c.strokeRect(0.12 * s, 0.18 * s, 0.76 * s, 0.64 * s); L([0.12, 0.32, 0.88, 0.32]); L([0.35, 0.7, 0.65, 0.7]); break;
            case "user": c.beginPath(); c.arc(0.5 * s, 0.36 * s, 0.17 * s, 0, 2 * Math.PI); c.stroke(); c.beginPath(); c.arc(0.5 * s, 0.95 * s, 0.32 * s, 1.15 * Math.PI, 1.85 * Math.PI); c.stroke(); break;
            case "gear": c.beginPath(); c.arc(0.5 * s, 0.5 * s, 0.16 * s, 0, 2 * Math.PI); c.stroke();
                for (var k = 0; k < 8; k++) { var a = k * Math.PI / 4; L([0.5 + Math.cos(a) * 0.26, 0.5 + Math.sin(a) * 0.26, 0.5 + Math.cos(a) * 0.38, 0.5 + Math.sin(a) * 0.38]); } break;
            }
        }
    }
}
