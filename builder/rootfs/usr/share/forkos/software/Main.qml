/*
 * Centro software ForkOS (GPL-3.0-or-later).
 * Anteprima approvata: docs/mockups/forkos-centro-software.html (versione B).
 * Stesso stile delle Impostazioni: barra a sinistra fissa, pagine nella parte
 * grande con "‹ Indietro". Dati e comandi: sys (forkos-software).
 */
import QtQuick
import QtQuick.Window
import QtQuick.Layouts

Window {
    id: win
    title: "Centro software"
    visible: true
    width: 1060; height: 700
    minimumWidth: 820; minimumHeight: 520

    // ---------- colori (come le Impostazioni) ----------
    SystemPalette { id: pal; colorGroup: SystemPalette.Active }
    readonly property bool dark: pal.window.hslLightness < 0.5
    readonly property color accent: pal.highlight
    readonly property color bg: dark ? "#16181e" : "#fcfcfe"
    readonly property color side: dark ? "#1d2027" : "#f1f3f7"
    readonly property color group: dark ? "#1f2229" : "#eef0f4"
    readonly property color line: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0.06, 0.08, 0.12, 0.10)
    readonly property color ink: dark ? "#eceef3" : "#15171c"
    readonly property color ink2: dark ? "#8a909c" : "#6b7280"
    readonly property color chip: dark ? "#2a2e37" : Qt.rgba(0.28, 0.33, 0.45, 0.19)    // velo grigio: più scuro di qualunque sfondo
    readonly property color card: dark ? "#262a33" : "#ffffff"
    readonly property color tint: Qt.rgba(accent.r, accent.g, accent.b, dark ? 0.26 : 0.16)
    // finestra trasparente con lo sfondo sfocato (vedi python/forkos_vetro.py)
    readonly property real glassK: typeof glass !== "undefined" ? glass : 1
    color: glassK < 1 ? "transparent" : bg
    // trasparente è solo la colonna a sinistra, come su macOS: il resto è pieno
    Rectangle { z: -1; x: sideBar.width; width: win.width - x; height: win.height; color: win.bg }

    // ---------- dati ----------
    property var apps: []                  // catalogo (senza descrizioni)
    property var byId: ({})
    property bool loaded: false
    property bool hasUbuntu: true
    property bool hasFlathub: true
    property var debs: ({})                // pacchetti installati
    property var flats: ({})               // Flatpak installati
    property var upd: ({ debs: [], flatpaks: [], runtimes: 0 })
    property bool updChecked: false
    property var busy: ({})                // etichetta -> { pct, text }
    property int rev: 0                    // aumenta quando cambia lo stato: ricalcola i pulsanti
    property string message: ""
    property string refreshing: ""         // "" | "catalog" | "updates"

    function ask(tag, args) { sys.ask(tag, JSON.stringify(args)); }
    function act(tag, args) { var b = Object.assign({}, busy); b[tag] = { pct: -1, text: "" }; busy = b; sys.act(tag, JSON.stringify(args)); }
    function say(t, bad) { message = t; msgTimer.interval = bad ? 15000 : 5000; msgTimer.restart(); }
    // fine di un'installazione: messaggio nella finestra, notifica se non la stai guardando
    function report(t, ok, why) {
        say(ok ? t : t + (why ? ": " + why : ""), !ok);
        if (!win.active || !win.visible) sys.notify(t, ok ? "" : (why || ""));
    }
    readonly property bool working: Object.keys(busy).some(k => k !== "refresh")
    onClosing: (close) => {
        if (!working) { Qt.quit(); return; }
        close.accepted = false;
        win.hide();
        sys.notify("Continuo in background", "L'installazione va avanti. Ti avviso quando ha finito.");
    }
    onWorkingChanged: if (!working && !win.visible) Qt.quit()
    Timer { id: msgTimer; interval: 5000; onTriggered: win.message = "" }

    Connections {
        target: sys
        function onResult(tag, out) {
            var r = {};
            try { r = JSON.parse(out); } catch (e) { r = {}; }
            if (tag === "catalog") {
                win.apps = r.apps || [];
                var m = {};
                for (var i = 0; i < win.apps.length; i++) m[win.apps[i].id] = win.apps[i];
                win.byId = m;
                win.hasUbuntu = !!r.ubuntu; win.hasFlathub = !!r.flathub;
                win.loaded = true;
                // catalogo mancante (dopo l'installazione gli elenchi di apt sono vuoti): si scarica
                if ((!r.ubuntu || !r.flathub) && win.online && win.refreshing === "" && !win.triedRefresh) { win.triedRefresh = true; win.refreshCatalog(); }
                if (startApp !== "" && win.byId[startApp.toLowerCase()]) win.push("app:" + startApp.toLowerCase());
            } else if (tag === "installed") {
                var d = {}, f = {};
                (r.debs || []).forEach(p => d[p] = true);
                (r.flatpaks || []).forEach(p => f[p] = true);
                win.debs = d; win.flats = f; win.rev++;
            } else if (tag === "updates") {
                win.upd = { debs: r.debs || [], flatpaks: r.flatpaks || [], runtimes: r.runtimes || 0 };
                win.updChecked = true;
            } else if (tag === "details") {
                win.details = r;
            } else if (tag.indexOf("removal:") === 0) {
                sheet.openRemoval(tag.slice(8), r.remove || []);
            }
        }
        function onProgress(tag, pct, text) {
            var b = Object.assign({}, win.busy);
            if (!b[tag]) return;
            b[tag] = { pct: pct >= 0 ? pct : b[tag].pct, text: text || b[tag].text };
            win.busy = b;
        }
        function onFinished(tag, ok, msg) {
            var b = Object.assign({}, win.busy); delete b[tag]; win.busy = b;
            if (tag === "refresh") {
                win.refreshing = "";
                win.ask("catalog", ["rebuild"]);
                win.ask("updates", ["updates"]);
                if (!ok) win.say("Catalogo non aggiornato: serve la connessione a Internet");
                return;
            }
            if (tag === "update-all") { win.report(ok ? "Aggiornamenti installati" : "Aggiornamento non riuscito", ok, msg); win.ask("updates", ["updates"]); }
            else if (tag.indexOf("upd:") === 0) { win.ask("updates", ["updates"]); }
            else {
                var parts = tag.split(":"), a = win.byId[parts[1]];
                var name = a ? a.name : parts[1];
                if (parts[0] === "install") win.report(ok ? name + " è installata" : "Installazione di " + name + " non riuscita", ok, msg);
                else if (parts[0] === "remove") win.report(ok ? name + " è stata rimossa" : "Rimozione di " + name + " non riuscita", ok, msg);
            }
            win.ask("installed", ["installed"]);
        }
    }
    property bool triedRefresh: false
    // senza rete: "Connessione assente" con riquadri segnaposto (Installate resta usabile)
    readonly property bool online: sys ? sys.online : true
    onOnlineChanged: if (online) {
        ask("updates", ["updates"]);
        if ((!hasUbuntu || !hasFlathub) && refreshing === "") refreshCatalog();
    }
    function pageTitle() {
        if (page === "aggiornamenti") return "Aggiornamenti";
        if (page === "cerca") return "Risultati per «" + query.trim() + "»";
        if (page.indexOf("cat:") === 0) return page.slice(4);
        if (page.indexOf("app:") === 0 && byId[page.slice(4)]) return byId[page.slice(4)].name;
        return "Scopri";
    }
    property var details: ({})

    Component.onCompleted: {
        ask("catalog", ["catalog"]);
        ask("installed", ["installed"]);
        ask("updates", ["updates"]);
        go(startPage);
    }

    function refreshCatalog() {
        refreshing = "catalog";
        act("refresh", ["sh", "-c", "\"$0\" --pk refresh; flatpak update --appstream --system -y --noninteractive flathub; exit 0", selfBin]);
    }

    // ---------- stato di un'app ----------
    function isInstalled(a) {
        rev;
        if (!a) return false;
        return (a.ubuntu && !!debs[a.ubuntu.pkg]) || (a.flathub && !!flats[a.flathub.id]);
    }
    function installedFrom(a) { rev; return a && a.flathub && flats[a.flathub.id] ? "flathub" : (a && a.ubuntu && debs[a.ubuntu.pkg] ? "ubuntu" : ""); }
    property var chosen: ({})              // id -> "flathub" | "ubuntu"
    function sourceOf(a) {
        if (chosen[a.id]) return chosen[a.id];
        return a.flathub ? "flathub" : "ubuntu";
    }
    function busyText(b) {
        if (!b) return "";
        return (b.text || "Preparo") + (b.pct >= 0 ? " · " + b.pct + "%" : "…");
    }
    function busyFor(a) { return a ? (busy["install:" + a.id] || busy["remove:" + a.id] || null) : null; }
    function install(a) {
        var src = sourceOf(a);
        if (src === "flathub" && a.flathub) act("install:" + a.id, [selfBin, "--fp", "install", a.flathub.ref || a.flathub.id]);
        else if (a.ubuntu) act("install:" + a.id, [selfBin, "--pk", "install", a.ubuntu.pkg]);
    }
    function remove(a) {
        var src = installedFrom(a);
        if (src === "flathub") sheet.openFlatpak(a);
        else if (src === "ubuntu") ask("removal:" + a.id, ["removal", a.ubuntu.pkg]);
    }
    function reallyRemove(a) {
        var src = installedFrom(a);
        if (src === "flathub") act("remove:" + a.id, [selfBin, "--fp", "remove", a.flathub.id]);
        else if (src === "ubuntu") act("remove:" + a.id, [selfBin, "--pk", "remove", a.ubuntu.pkg]);
    }
    function openApp(a) {
        if (installedFrom(a) === "flathub") { sys.launch(JSON.stringify(["flatpak", "run", a.flathub.id])); return; }
        var desk = a.ubuntu && a.ubuntu.desktop ? a.ubuntu.desktop : a.id + ".desktop";
        var f = sys.desktopFile(desk);
        if (f === "") f = sys.desktopFile(a.id + ".desktop");
        if (f !== "") sys.launch(JSON.stringify(["kioclient", "exec", f]));
        else say("Non trovo come aprire " + a.name);
    }

    // ---------- scelte ForkOS (solo app dei due archivi) ----------
    readonly property var featured: [
        ["org.kde.krita", "krita"], ["org.gimp.gimp", "gimp"], ["org.libreoffice.libreoffice", "libreoffice-writer", "libreoffice-startcenter"],
        ["org.videolan.vlc", "vlc"], ["org.mozilla.thunderbird", "thunderbird", "org.mozilla.thunderbird_thunderbird"],
        ["org.inkscape.inkscape", "inkscape"], ["com.obsproject.studio", "obs-studio"], ["com.valvesoftware.steam", "steam"],
        ["org.kde.kdenlive", "kdenlive"], ["org.audacityteam.audacity", "audacity"], ["org.blender.blender", "blender"],
        ["com.spotify.client"], ["org.telegram.desktop", "telegram-desktop"], ["org.signal.signal"], ["com.discordapp.discord"],
        ["com.vscodium.codium"], ["org.shotcut.shotcut", "shotcut"], ["org.kde.okular", "okular"]]
    function pickFeatured(list, n) {
        rev;
        var out = [];
        for (var i = 0; i < list.length && out.length < n; i++) {
            for (var j = 0; j < list[i].length; j++) { var a = byId[list[i][j]]; if (a) { out.push(a); break; } }
        }
        return out;
    }
    function inCat(c) { return apps.filter(a => a.cats.indexOf(c) >= 0); }
    function searchApps(q) {
        q = q.trim().toLowerCase();
        if (q === "") return [];
        var starts = [], has = [];
        for (var i = 0; i < apps.length && starts.length + has.length < 400; i++) {
            var a = apps[i], n = a.name.toLowerCase();
            if (n.indexOf(q) === 0) starts.push(a);
            else if (n.indexOf(q) >= 0 || a.summary.toLowerCase().indexOf(q) >= 0 || (a.keywords || "").toLowerCase().indexOf(q) >= 0) has.push(a);
        }
        return starts.concat(has);
    }
    function installedApps() { rev; return apps.filter(a => isInstalled(a)); }
    function updCount() { return upd.debs.length + upd.flatpaks.length; }

    // ---------- pagine ----------
    readonly property var cats: [
        { id: "Internet", color: "#2563EB", glyph: "globe" }, { id: "Ufficio", color: "#16A34A", glyph: "doc" },
        { id: "Grafica", color: "#DB2777", glyph: "pen" }, { id: "Multimedia", color: "#EA580C", glyph: "play" },
        { id: "Giochi", color: "#7C3AED", glyph: "game" }, { id: "Sviluppo", color: "#0891B2", glyph: "code" },
        { id: "Sistema", color: "#475569", glyph: "gear" }]
    property var stack: []
    property string page: stack.length ? stack[stack.length - 1] : ""
    property string cat: stack.length ? stack[0] : ""
    property string query: ""
    function go(id) { stack = [id]; }
    function push(id) { var s = stack.slice(); s.push(id); stack = s; }
    function back() { if (stack.length < 2) return; var s = stack.slice(); s.pop(); stack = s; }
    onPageChanged: {
        if (page.indexOf("app:") === 0) { details = {}; ask("details", ["details", page.slice(4)]); }
        if (page === "aggiornamenti" && !updChecked) ask("updates", ["updates"]);
        pageView.contentY = 0;
    }
    onQueryChanged: { if (query.trim() !== "") go("cerca"); else if (page === "cerca") go("scopri"); }

    Shortcut { sequence: "Ctrl+F"; onActivated: search.focusField() }
    Shortcut { sequence: "Esc"; onActivated: { if (sheet.visible) sheet.close(); else back(); } }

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

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ---------------------------------------------------------- barra a sinistra
        Rectangle {
            id: sideBar
            Layout.preferredWidth: 240; Layout.fillHeight: true
            color: win.glassK < 1 ? Qt.rgba(win.side.r, win.side.g, win.side.b, win.glassK) : win.side
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 12; anchors.topMargin: 14
                spacing: 2
                SearchField { id: search; Layout.fillWidth: true; Layout.bottomMargin: 10; placeholder: "Cerca app"
                    onTextChanged: win.query = text }
                SideItem { pid: "scopri"; label: "Scopri"; tone: "#2563EB"; glyph: "star" }
                Text { text: "Categorie"; color: win.ink2; font.pixelSize: 12; font.weight: Font.DemiBold; Layout.leftMargin: 8; Layout.topMargin: 8; Layout.bottomMargin: 4 }
                Repeater { model: win.cats; SideItem { pid: "cat:" + modelData.id; label: modelData.id; tone: modelData.color; glyph: modelData.glyph } }
                Rectangle { Layout.fillWidth: true; Layout.margins: 6; height: 1; color: win.line }
                SideItem { pid: "installate"; label: "Installate"; tone: "#16A34A"; glyph: "check" }
                SideItem { pid: "aggiornamenti"; label: "Aggiornamenti"; tone: "#EA580C"; glyph: "sync"; badge: win.updCount() }
                Item { Layout.fillHeight: true }
                Rectangle {
                    Layout.fillWidth: true; height: 32; radius: 10
                    color: discArea.containsMouse ? Qt.rgba(win.ink.r, win.ink.g, win.ink.b, 0.05) : "transparent"
                    Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "↗  Altre opzioni (Discover)"; color: win.ink2; font.pixelSize: 13 }
                    MouseArea { id: discArea; anchors.fill: parent; hoverEnabled: true; onClicked: sys.launch(JSON.stringify(["plasma-discover"])) }
                }
            }
        }

        // ---------------------------------------------------------- parte grande
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            Flickable {
                id: pageView
                anchors.fill: parent
                contentWidth: width
                contentHeight: pageCol.implicitHeight + 60
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ColumnLayout {
                    id: pageCol
                    x: 32; y: 18
                    width: pageView.width - 64
                    spacing: 0
                    Item {
                        Layout.preferredHeight: 30; Layout.fillWidth: true
                        Rectangle {
                            visible: win.stack.length > 1
                            width: backRow.implicitWidth + 14; height: 26; radius: 9
                            color: backArea.containsMouse ? win.tint : "transparent"
                            Row { id: backRow; x: 4; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                                Glyph { kind: "back"; color: win.accent; size: 14; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: "Indietro"; color: win.accent; font.pixelSize: 13 } }
                            MouseArea { id: backArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.back() }
                        }
                    }
                    Loader {
                        id: pageLoader
                        Layout.fillWidth: true
                        sourceComponent: !win.online && win.page !== "installate" ? pOffline
                                         : !win.loaded ? pLoading
                                         : win.page === "scopri" ? pScopri
                                         : win.page === "cerca" ? pCerca
                                         : win.page === "installate" ? pInstallate
                                         : win.page === "aggiornamenti" ? pAggiornamenti
                                         : win.page.indexOf("cat:") === 0 ? pCat
                                         : win.page.indexOf("app:") === 0 ? pApp : null
                        onLoaded: { item.opacity = 0; item.x = 14; win.rise(item); fadeIn.restart(); }
                        ParallelAnimation {
                            id: fadeIn
                            NumberAnimation { target: pageLoader.item; property: "opacity"; to: 1; duration: 220 }
                            NumberAnimation { target: pageLoader.item; property: "x"; to: 0; duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
                        }
                    }
                }
            }
        }
    }

    // ================================================================ pagine
    Component {
        id: pOffline
        ColumnLayout {
            spacing: 0
            Text { text: win.pageTitle(); color: win.ink; font.pixelSize: 26; font.weight: Font.Bold; Layout.bottomMargin: 14; Layout.fillWidth: true; elide: Text.ElideRight }
            Rectangle {
                Layout.fillWidth: true; Layout.bottomMargin: 22
                implicitHeight: offRow.implicitHeight + 32; radius: 16; color: win.group
                RowLayout {
                    id: offRow
                    anchors.fill: parent; anchors.margins: 16; spacing: 16
                    Rectangle {
                        Layout.preferredWidth: 46; Layout.preferredHeight: 46; radius: 23; color: win.chip
                        Glyph { anchors.centerIn: parent; kind: "nowifi"; color: win.ink; size: 24 }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 3
                        Text { text: "Connessione assente"; color: win.ink; font.pixelSize: 16; font.weight: Font.DemiBold }
                        Text { Layout.fillWidth: true; wrapMode: Text.Wrap; color: win.ink2; font.pixelSize: 13
                               text: "Controlla il Wi‑Fi o il cavo di rete. Le app installate restano disponibili in «Installate»." }
                    }
                    Button2 { text: "Riprova"; onClicked: sys.checkOnline() }
                }
            }
            Skel { Layout.fillWidth: true; Layout.preferredHeight: 150; radius: 18; Layout.bottomMargin: 22 }
            Skel { Layout.preferredWidth: 130; Layout.preferredHeight: 14; radius: 7; Layout.bottomMargin: 14 }
            Flow {
                id: skGrid
                Layout.fillWidth: true
                spacing: 12
                readonly property int cols: width > 900 ? 4 : width > 560 ? 3 : 2
                readonly property real cardW: (width - (cols - 1) * spacing) / cols
                Repeater {
                    model: 6
                    Rectangle {
                        width: skGrid.cardW; height: 72; radius: 16; color: win.group
                        RowLayout {
                            anchors.fill: parent; anchors.margins: 12; spacing: 12
                            Skel { Layout.preferredWidth: 48; Layout.preferredHeight: 48; radius: 12 }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 8
                                Skel { Layout.fillWidth: true; Layout.rightMargin: 30; Layout.preferredHeight: 10; radius: 5 }
                                Skel { Layout.preferredWidth: 80; Layout.preferredHeight: 10; radius: 5 }
                            }
                            Skel { Layout.preferredWidth: 70; Layout.preferredHeight: 28; radius: 14 }
                        }
                    }
                }
            }
        }
    }
    // riquadro segnaposto con un riflesso che scorre (come YouTube mentre carica)
    // riquadri grigi fermi al posto delle app (senza la luce che scorre)
    component Skel: Rectangle {
        color: win.dark ? "#262a33" : "#d9dde5"
    }
    Component {
        id: pLoading
        ColumnLayout {
            spacing: 10
            Item { Layout.preferredHeight: 120 }
            Spinner { Layout.alignment: Qt.AlignHCenter }
            Text { Layout.alignment: Qt.AlignHCenter; text: "Caricamento del catalogo…"; color: win.ink2; font.pixelSize: 14 }
        }
    }
    // avviso quando il catalogo si sta scaricando o manca
    component CatalogNote: Rectangle {
        visible: win.refreshing === "catalog" || (!win.hasUbuntu && !win.hasFlathub)
        Layout.fillWidth: true; Layout.bottomMargin: 16
        implicitHeight: noteRow.implicitHeight + 24; radius: 14
        color: win.group
        RowLayout {
            id: noteRow
            anchors.fill: parent; anchors.margins: 12; spacing: 12
            Spinner { visible: win.refreshing === "catalog"; Layout.preferredWidth: 20; Layout.preferredHeight: 20 }
            Text {
                Layout.fillWidth: true; wrapMode: Text.Wrap; color: win.ink; font.pixelSize: 13
                text: win.refreshing === "catalog" ? "Scarico l'elenco delle app da Ubuntu e Flathub. Ci vuole un minuto la prima volta."
                                                   : "L'elenco delle app non è ancora stato scaricato. Serve la connessione a Internet."
            }
            Button2 { visible: win.refreshing === ""; text: "Scarica"; primary: true; onClicked: win.refreshCatalog() }
        }
    }

    Component {
        id: pScopri
        ColumnLayout {
            id: scopriPage
            spacing: 0
            readonly property var hero: win.pickFeatured([["org.kde.krita", "krita"], ["org.blender.blender", "blender"], ["org.gimp.gimp", "gimp"]], 1)[0]
            Text { text: "Scopri"; color: win.ink; font.pixelSize: 26; font.weight: Font.Bold; Layout.bottomMargin: 6 }
            Text { text: "App scelte per iniziare, dagli archivi di Ubuntu e da Flathub."; color: win.ink2; font.pixelSize: 14; Layout.bottomMargin: 18 }
            CatalogNote {}
            Rectangle {
                visible: !!scopriPage.hero
                Layout.fillWidth: true; Layout.preferredHeight: 170; Layout.bottomMargin: 22
                radius: 18; clip: true
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#1d3c8f" } GradientStop { position: 0.6; color: "#5b2c83" } GradientStop { position: 1; color: "#c0506e" } }
                scale: heroArea.containsMouse ? 1.01 : 1
                Behavior on scale { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.001 } }
                Column {
                    anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 24; spacing: 3
                    Text { text: "IN EVIDENZA"; color: Qt.rgba(1, 1, 1, 0.8); font.pixelSize: 11; font.letterSpacing: 1 }
                    Text { text: scopriPage.hero ? scopriPage.hero.name : ""; color: "white"; font.pixelSize: 24; font.weight: Font.Bold }
                    Text { text: scopriPage.hero ? scopriPage.hero.summary : ""; color: Qt.rgba(1, 1, 1, 0.85); font.pixelSize: 14 }
                }
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: 30; anchors.verticalCenter: parent.verticalCenter
                    width: 104; height: 104; radius: 26; color: Qt.rgba(1, 1, 1, 0.16)
                    AppIcon { anchors.centerIn: parent; size: 72; app: scopriPage.hero }
                }
                MouseArea { id: heroArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.push("app:" + scopriPage.hero.id) }
            }
            SectionHead { title: "Le più usate"; visible: usateGrid.model.length > 0 }
            CardGrid { id: usateGrid; model: win.pickFeatured(win.featured, 9) }
            SectionHead { title: "Per creare"; visible: creaGrid.model.length > 0 }
            CardGrid { id: creaGrid; model: win.pickFeatured([["org.blender.blender", "blender"], ["org.kde.kdenlive", "kdenlive"], ["org.audacityteam.audacity", "audacity"],
                                                ["org.inkscape.inkscape", "inkscape"], ["org.shotcut.shotcut", "shotcut"], ["com.obsproject.studio", "obs-studio"]], 6) }
            SectionHead { title: "Giochi"; visible: giochiGrid.model.length > 0 }
            CardGrid { id: giochiGrid; model: win.inCat("Giochi").slice(0, 6) }
        }
    }
    Component {
        id: pCat
        ColumnLayout {
            id: catPage
            spacing: 0
            readonly property var list: win.inCat(win.page.slice(4))
            Text { text: win.page.slice(4); color: win.ink; font.pixelSize: 26; font.weight: Font.Bold; Layout.bottomMargin: 6 }
            Text { text: catPage.list.length + " app"; color: win.ink2; font.pixelSize: 14; Layout.bottomMargin: 18 }
            CatalogNote {}
            CardGrid { id: catGrid; property int shown: 60; model: catPage.list.slice(0, shown) }
            Button2 { visible: catPage.list.length > catGrid.shown; text: "Mostra tutte"; Layout.alignment: Qt.AlignHCenter
                onClicked: catGrid.shown = catPage.list.length }
        }
    }
    Component {
        id: pCerca
        ColumnLayout {
            id: cercaPage
            spacing: 0
            readonly property var list: win.searchApps(win.query)
            Text { text: "Risultati per «" + win.query.trim() + "»"; color: win.ink; font.pixelSize: 26; font.weight: Font.Bold; Layout.bottomMargin: 6; Layout.fillWidth: true; elide: Text.ElideRight }
            Text { text: cercaPage.list.length === 0 ? "Nessuna app trovata" : cercaPage.list.length + " app"; color: win.ink2; font.pixelSize: 14; Layout.bottomMargin: 18 }
            CardGrid { model: cercaPage.list.slice(0, 120) }
        }
    }
    Component {
        id: pInstallate
        ColumnLayout {
            id: instPage
            spacing: 0
            readonly property var list: win.installedApps()
            Text { text: "Installate"; color: win.ink; font.pixelSize: 26; font.weight: Font.Bold; Layout.bottomMargin: 6 }
            Text { text: "Le app sul computer. Toglierne una non cancella i tuoi file."; color: win.ink2; font.pixelSize: 14; Layout.bottomMargin: 18 }
            Group {
                Repeater {
                    model: instPage.list
                    ListRow {
                        app: modelData
                        sub: (win.installedFrom(modelData) === "flathub" ? "Flathub" : "Ubuntu") + " · " + modelData.summary
                        Button2 { text: "Rimuovi"; visible: !win.busyFor(modelData); onClicked: win.remove(modelData) }
                        Button2 { text: "Apri"; primary: true; visible: !win.busyFor(modelData); onClicked: win.openApp(modelData) }
                        Bar { visible: !!win.busyFor(modelData); value: win.busyFor(modelData) ? win.busyFor(modelData).pct : -1 }
                    }
                }
                Text { visible: instPage.list.length === 0; text: "Nessuna app del catalogo installata"; color: win.ink2; font.pixelSize: 13; Layout.margins: 16 }
            }
        }
    }
    Component {
        id: pAggiornamenti
        ColumnLayout {
            id: updPage
            spacing: 0
            readonly property bool working: !!win.busy["update-all"] || !!win.busy["refresh"]
            Text { text: "Aggiornamenti"; color: win.ink; font.pixelSize: 26; font.weight: Font.Bold; Layout.bottomMargin: 6 }
            Text {
                text: !win.updChecked ? "Controllo in corso…"
                      : win.updCount() === 0 ? "Tutto aggiornato."
                      : win.updCount() + " aggiornamenti pronti · il computer resta usabile mentre si installano."
                color: win.ink2; font.pixelSize: 14; Layout.bottomMargin: 16
            }
            RowLayout {
                Layout.bottomMargin: 16; spacing: 10
                Button2 { text: "Aggiorna tutto"; primary: true; visible: win.updCount() > 0 && !updPage.working
                    onClicked: win.act("update-all", ["sh", "-c", "\"$0\" --pk update; r=$?; \"$0\" --fp update || r=1; exit $r", selfBin]) }
                Button2 { text: "Cerca di nuovo"; visible: !updPage.working; onClicked: { win.refreshing = "updates"; win.act("refresh", ["sh", "-c", "\"$0\" --pk refresh; flatpak update --appstream --system -y --noninteractive flathub; exit 0", selfBin]); } }
                Bar { visible: updPage.working; Layout.preferredWidth: 220
                      value: win.busy["update-all"] ? win.busy["update-all"].pct : -1 }
                Text { visible: updPage.working; color: win.ink2; font.pixelSize: 13
                       text: win.busy["update-all"] ? (win.busy["update-all"].text || "Installazione…") : "Controllo…" }
            }
            Group {
                visible: win.upd.flatpaks.length > 0
                Repeater {
                    model: win.upd.flatpaks
                    ListRow {
                        app: win.appByFlatpak(modelData.id)
                        title: modelData.name || modelData.id
                        sub: "Nuova versione · Flathub"
                        Button2 { text: "Aggiorna"; visible: !win.busy["upd:" + modelData.id]
                            onClicked: win.act("upd:" + modelData.id, [selfBin, "--fp", "update", modelData.id]) }
                        Bar { visible: !!win.busy["upd:" + modelData.id]; value: win.busy["upd:" + modelData.id] ? win.busy["upd:" + modelData.id].pct : -1 }
                    }
                }
            }
            Group {
                visible: win.upd.debs.length > 0
                ListRow {
                    title: "Aggiornamenti di sistema"
                    sub: win.upd.debs.length + (win.upd.debs.length === 1 ? " pacchetto" : " pacchetti") + " di Ubuntu (programmi, driver, componenti di ForkOS)"
                    glyphKind: "sync"
                    Button2 { text: debList.visible ? "Nascondi" : "Dettagli"; onClicked: debList.visible = !debList.visible }
                }
                ColumnLayout {
                    id: debList
                    visible: false
                    Layout.fillWidth: true; Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.bottomMargin: 12
                    spacing: 4
                    Repeater {
                        model: win.upd.debs.slice(0, 200)
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: modelData.pkg; color: win.ink; font.pixelSize: 12; Layout.fillWidth: true; elide: Text.ElideRight }
                            Text { text: modelData.old + "  →  " + modelData.new; color: win.ink2; font.pixelSize: 12 }
                        }
                    }
                }
            }
            Text { visible: win.upd.runtimes > 0; text: "Più " + win.upd.runtimes + " componenti delle app Flatpak"; color: win.ink2; font.pixelSize: 12; Layout.leftMargin: 6 }
            ColumnLayout {
                visible: win.updChecked && win.updCount() === 0 && !updPage.working
                Layout.fillWidth: true; Layout.topMargin: 60; spacing: 10
                Rectangle { Layout.alignment: Qt.AlignHCenter; width: 76; height: 76; radius: 38; color: win.accent
                    Glyph { anchors.centerIn: parent; kind: "check"; color: "white"; size: 34 } }
                Text { Layout.alignment: Qt.AlignHCenter; text: "Tutto aggiornato"; color: win.ink; font.pixelSize: 20; font.weight: Font.Bold }
            }
        }
    }
    function appByFlatpak(fid) { for (var i = 0; i < apps.length; i++) if (apps[i].flathub && apps[i].flathub.id === fid) return apps[i]; return null; }

    Component {
        id: pApp
        ColumnLayout {
            id: appPage
            spacing: 0
            readonly property var a: win.byId[win.page.slice(4)] || null
            readonly property var b: win.busyFor(a)
            readonly property bool inst: win.isInstalled(a)
            RowLayout {
                Layout.fillWidth: true; Layout.bottomMargin: 20; spacing: 20
                AppIcon { app: appPage.a; size: 96; Layout.preferredWidth: 96; Layout.preferredHeight: 96 }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 4
                    Text { text: appPage.a ? appPage.a.name : ""; color: win.ink; font.pixelSize: 26; font.weight: Font.Bold; Layout.fillWidth: true; elide: Text.ElideRight }
                    Text { text: appPage.a ? appPage.a.summary : ""; color: win.ink2; font.pixelSize: 14; Layout.fillWidth: true; wrapMode: Text.Wrap }
                    Row {
                        spacing: 6
                        visible: !!(appPage.a && appPage.a.flathub && appPage.a.flathub.verified)
                        Rectangle { width: 16; height: 16; radius: 8; color: win.accent; anchors.verticalCenter: parent.verticalCenter
                            Glyph { anchors.centerIn: parent; kind: "check"; color: "white"; size: 10 } }
                        Text { text: "Verificata su Flathub: pubblicata dagli autori"; color: win.ink2; font.pixelSize: 12 }
                    }
                }
                ColumnLayout {
                    visible: !!appPage.b; spacing: 6
                    Bar { Layout.preferredWidth: 180; value: appPage.b ? appPage.b.pct : -1 }
                    Text { text: win.busyText(appPage.b); color: win.ink2; font.pixelSize: 12 }
                }
                Button2 { visible: !appPage.b && appPage.inst; text: "Rimuovi"; onClicked: win.remove(appPage.a) }
                Button2 { visible: !appPage.b && appPage.inst; text: "Apri"; primary: true; onClicked: win.openApp(appPage.a) }
                Button2 { visible: !appPage.b && !appPage.inst; text: "Installa"; primary: true; wide: true; onClicked: win.install(appPage.a) }
            }
            // schermate
            ListView {
                Layout.fillWidth: true; Layout.preferredHeight: (win.details.shots || []).length ? 200 : 0
                Layout.bottomMargin: (win.details.shots || []).length ? 20 : 0
                orientation: ListView.Horizontal; spacing: 12; clip: true
                model: win.details.shots || []
                delegate: Rectangle {
                    width: 330; height: 200; radius: 14; color: win.group; clip: true
                    border.width: 1; border.color: win.line
                    Image { anchors.fill: parent; anchors.margins: 1; source: modelData; fillMode: Image.PreserveAspectFit; asynchronous: true; sourceSize.width: 660 }
                    Spinner { anchors.centerIn: parent; visible: parent.children[0].status === Image.Loading }
                }
            }
            GridLayout {
                Layout.fillWidth: true; Layout.bottomMargin: 18
                columns: 4; columnSpacing: 10
                Fact { label: "Da"; value: appPage.a ? (appPage.a.flathub && appPage.a.ubuntu ? "Flathub e Ubuntu" : appPage.a.flathub ? "Flathub" : "Ubuntu") : "" }
                Fact { label: "Categoria"; value: appPage.a && appPage.a.cats.length ? appPage.a.cats[0] : "—" }
                Fact { label: "Licenza"; value: win.licenseText(win.details.license || "") }
                Fact { label: "Sviluppatore"; value: win.details.dev || "—" }
            }
            Group {
                ColumnLayout {
                    Layout.fillWidth: true; Layout.margins: 16; spacing: 6
                    Text { text: "Descrizione"; color: win.ink; font.pixelSize: 14 }
                    Text { Layout.fillWidth: true; wrapMode: Text.Wrap; textFormat: Text.StyledText; color: win.ink2; font.pixelSize: 13; lineHeight: 1.15
                           text: win.details.desc || (appPage.a ? appPage.a.summary : "") }
                }
                Row2 {
                    visible: !!(appPage.a && appPage.a.flathub && appPage.a.ubuntu) && !appPage.inst
                    title: "Installa da"; sub: "Flathub: sempre aggiornata · Ubuntu: integrata nel sistema"
                    Segmented {
                        options: ["Flathub", "Ubuntu"]
                        current: appPage.a && win.sourceOf(appPage.a) === "ubuntu" ? 1 : 0
                        onPicked: (i) => { var c = Object.assign({}, win.chosen); c[appPage.a.id] = i === 0 ? "flathub" : "ubuntu"; win.chosen = c; }
                    }
                }
                Row2 {
                    visible: !!win.details.url
                    title: "Sito dell'app"; sub: win.details.url || ""; nav: true
                    onClicked: Qt.openUrlExternally(win.details.url)
                }
            }
        }
    }
    function licenseText(l) {
        if (l === "") return "—";
        if (l.indexOf("LicenseRef-proprietary") >= 0) return "Non libera";
        return l.length > 22 ? "Libera" : l;
    }

    // ================================================================ conferme
    Rectangle {
        id: sheet
        property var app: null
        property var pkgs: []
        function openRemoval(id, list) { app = win.byId[id]; pkgs = list; if (list.length <= 1) { win.reallyRemove(app); return; } visible = true; }
        function openFlatpak(a) { app = a; pkgs = []; visible = true; }
        function close() { visible = false; }
        anchors.fill: parent
        visible: false
        color: Qt.rgba(0, 0, 0, 0.35)
        MouseArea { anchors.fill: parent; onClicked: sheet.close() }
        Rectangle {
            anchors.centerIn: parent
            width: 420; height: sheetCol.implicitHeight + 40; radius: 22
            color: win.card
            MouseArea { anchors.fill: parent }
            ColumnLayout {
                id: sheetCol
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 20
                spacing: 10
                Text { text: sheet.app ? "Rimuovere " + sheet.app.name + "?" : ""; color: win.ink; font.pixelSize: 17; font.weight: Font.DemiBold; Layout.fillWidth: true; wrapMode: Text.Wrap }
                Text {
                    Layout.fillWidth: true; wrapMode: Text.Wrap; color: win.ink2; font.pixelSize: 13
                    text: sheet.pkgs.length > 1 ? "Insieme all'app vengono tolti anche questi pacchetti che dipendono da lei:"
                                                : "I tuoi file e documenti restano dove sono."
                }
                Rectangle {
                    visible: sheet.pkgs.length > 1
                    Layout.fillWidth: true; Layout.preferredHeight: Math.min(160, pkgText.implicitHeight + 20); radius: 12; color: win.group; clip: true
                    Text { id: pkgText; x: 12; y: 10; width: parent.width - 24; text: sheet.pkgs.join("\n"); color: win.ink; font.pixelSize: 12; wrapMode: Text.Wrap }
                }
                RowLayout {
                    Layout.alignment: Qt.AlignRight; spacing: 8
                    Button2 { text: "Annulla"; onClicked: sheet.close() }
                    Button2 { text: "Rimuovi"; danger: true; onClicked: { var a = sheet.app; sheet.close(); win.reallyRemove(a); } }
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

    // ================================================================ componenti
    component SideItem: Rectangle {
        id: si
        property string pid
        property string label
        property color tone
        property string glyph
        property int badge: 0
        readonly property bool on: win.cat === pid || (pid === "scopri" && win.cat === "cerca")
        Layout.fillWidth: true; height: 34; radius: 10
        color: "transparent"
        Rectangle { anchors.fill: parent; radius: 10; color: !si.on && siArea.containsMouse ? Qt.rgba(win.ink.r, win.ink.g, win.ink.b, 0.05) : "transparent"; Behavior on color { ColorAnimation { duration: 140 } } }
        Rectangle {
            anchors.fill: parent; radius: 10; color: win.tint
            opacity: si.on ? 1 : 0; scale: si.on ? 1 : 0.92
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
        }
        Rectangle { visible: si.on; x: -6; y: 8; width: 3; height: parent.height - 16; radius: 2; color: win.accent }
        Rectangle {
            id: chipIc
            x: 8; anchors.verticalCenter: parent.verticalCenter
            width: 24; height: 24; radius: 7; color: si.tone
            Glyph { anchors.centerIn: parent; kind: si.glyph; color: "white"; size: 14 }
        }
        Text { anchors.left: chipIc.right; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: si.label; color: win.ink; font.pixelSize: 14 }
        Rectangle {
            visible: si.badge > 0
            anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
            width: Math.max(20, bt.implicitWidth + 12); height: 18; radius: 9; color: "#ef4444"
            Text { id: bt; anchors.centerIn: parent; text: si.badge; color: "white"; font.pixelSize: 11; font.weight: Font.Bold }
        }
        MouseArea { id: siArea; anchors.fill: parent; hoverEnabled: true; onClicked: { if (si.pid !== "cerca") { search.text = ""; } win.go(si.pid); } }
    }
    component SectionHead: Text {
        property string title
        text: title; color: win.ink; font.pixelSize: 16; font.weight: Font.DemiBold
        Layout.leftMargin: 2; Layout.bottomMargin: 10; Layout.topMargin: 6
    }
    component CardGrid: Flow {
        id: cg
        property var model: []
        Layout.fillWidth: true; Layout.bottomMargin: 22
        spacing: 12
        readonly property int cols: width > 900 ? 4 : width > 560 ? 3 : 2
        readonly property real cardW: (width - (cols - 1) * spacing) / cols
        Repeater {
            model: cg.model
            AppCard { width: cg.cardW; app: modelData }
        }
    }
    component AppCard: Rectangle {
        id: ac
        property var app
        readonly property var b: win.busyFor(app)
        height: 72; radius: 16; color: win.group
        transform: Translate { y: acArea.containsMouse ? -2 : 0; Behavior on y { NumberAnimation { duration: 160 } } }
        MouseArea { id: acArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.push("app:" + ac.app.id) }
        RowLayout {
            anchors.fill: parent; anchors.margins: 12; spacing: 12
            AppIcon { app: ac.app; size: 48; Layout.preferredWidth: 48; Layout.preferredHeight: 48 }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Text { text: ac.app ? ac.app.name : ""; color: win.ink; font.pixelSize: 14; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                Text { text: ac.app ? ac.app.summary : ""; color: win.ink2; font.pixelSize: 12; Layout.fillWidth: true; elide: Text.ElideRight }
            }
            ColumnLayout {
                visible: !!ac.b; spacing: 5
                Text { text: ac.b && ac.b.pct >= 0 ? ac.b.pct + "%" : "In corso"; color: win.ink2; font.pixelSize: 11; Layout.alignment: Qt.AlignHCenter }
                Bar { Layout.preferredWidth: 60; value: ac.b ? ac.b.pct : -1 }
            }
            Rectangle {
                visible: !ac.b
                Layout.preferredWidth: getT.implicitWidth + 26; Layout.preferredHeight: 28; radius: 14
                color: getArea.containsMouse ? Qt.darker(win.chip, 1.06) : win.chip
                readonly property bool inst: win.isInstalled(ac.app)
                Text { id: getT; anchors.centerIn: parent; text: parent.inst ? "Apri" : "Installa"; color: parent.inst ? win.ink2 : win.accent; font.pixelSize: 13; font.weight: Font.Bold }
                MouseArea { id: getArea; anchors.fill: parent; hoverEnabled: true; onClicked: parent.inst ? win.openApp(ac.app) : win.install(ac.app) }
            }
        }
    }
    component AppIcon: Item {
        id: ai
        property var app
        property int size: 48
        width: size; height: size
        Image {
            id: aimg
            anchors.fill: parent
            source: ai.app && ai.app.icon ? ai.app.icon : ""
            sourceSize.width: ai.size * 2; sourceSize.height: ai.size * 2
            fillMode: Image.PreserveAspectFit; asynchronous: true; smooth: true
        }
        Rectangle {   // senza icona: iniziale su un colore
            anchors.fill: parent; radius: ai.size * 0.24
            visible: aimg.status !== Image.Ready || aimg.implicitWidth < 4
            color: ["#2563EB", "#7C3AED", "#DB2777", "#16A34A", "#EA580C", "#0891B2"][ai.app ? ai.app.name.length % 6 : 0]
            Text { anchors.centerIn: parent; text: ai.app ? ai.app.name.charAt(0).toUpperCase() : ""; color: "white"; font.pixelSize: ai.size * 0.42; font.weight: Font.Bold }
        }
    }
    component ListRow: Rectangle {
        id: lr
        property var app: null
        property string title: app ? app.name : ""
        property string sub
        property string glyphKind: ""
        default property alias controls: lrCtl.data
        Layout.fillWidth: true
        implicitHeight: 58; color: "transparent"
        Rectangle { anchors.top: parent.top; x: 16; width: parent.width - 16; height: 1; color: win.line; visible: lr.y > 1 }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 12
            AppIcon { visible: lr.glyphKind === ""; app: lr.app || ({ name: lr.title, icon: "" }); size: 36; Layout.preferredWidth: 36; Layout.preferredHeight: 36 }
            Rectangle { visible: lr.glyphKind !== ""; width: 36; height: 36; radius: 9; color: "#475569"
                Glyph { anchors.centerIn: parent; kind: lr.glyphKind || "sync"; color: "white"; size: 18 } }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Text { text: lr.title; color: win.ink; font.pixelSize: 14; Layout.fillWidth: true; elide: Text.ElideRight }
                Text { visible: lr.sub !== ""; text: lr.sub; color: win.ink2; font.pixelSize: 12; Layout.fillWidth: true; elide: Text.ElideRight }
            }
            Row { id: lrCtl; spacing: 8; Layout.alignment: Qt.AlignVCenter }
        }
    }
    component Fact: Rectangle {
        property string label
        property string value
        Layout.fillWidth: true; implicitHeight: 54; radius: 14; color: win.group
        Column {
            anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; anchors.leftMargin: 12; anchors.rightMargin: 12
            spacing: 2
            Text { text: parent.parent.label; color: win.ink2; font.pixelSize: 12 }
            Text { text: parent.parent.value; color: win.ink; font.pixelSize: 14; font.weight: Font.DemiBold; width: parent.width; elide: Text.ElideRight }
        }
    }
    component Group: Rectangle {
        default property alias content: gcol.data
        Layout.fillWidth: true; Layout.bottomMargin: 16
        implicitHeight: gcol.implicitHeight
        radius: 16; color: win.group; clip: true
        ColumnLayout { id: gcol; width: parent.width; spacing: 0 }
    }
    component Row2: Rectangle {
        id: row
        property string title
        property string sub
        property bool nav: false
        default property alias controls: ctl.data
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: Math.max(50, tcol.implicitHeight + 22)
        color: rowArea.containsMouse && row.nav ? Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.07) : "transparent"
        Rectangle { anchors.top: parent.top; x: 16; width: parent.width - 16; height: 1; color: win.line; visible: row.y > 1 }
        MouseArea { id: rowArea; anchors.fill: parent; hoverEnabled: true; onClicked: row.clicked() }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 14; spacing: 12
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
    component Button2: Rectangle {
        id: btn
        property string text
        property bool primary: false
        property bool danger: false
        property bool wide: false
        signal clicked()
        width: Math.max(btn.wide ? 120 : 84, bt2.implicitWidth + 32); height: 34; radius: 17
        color: btn.danger ? (ba.containsMouse ? "#dc2626" : "#ef4444")
             : btn.primary ? (ba.containsMouse ? Qt.darker(win.accent, 1.1) : win.accent)
             : (ba.containsMouse ? Qt.darker(win.chip, 1.06) : win.chip)
        scale: ba.pressed ? 0.93 : 1
        Behavior on scale { SpringAnimation { spring: 5; damping: 0.34; epsilon: 0.003 } }
        Text { id: bt2; anchors.centerIn: parent; text: btn.text; color: btn.primary || btn.danger ? "white" : win.ink; font.pixelSize: 13; font.weight: Font.DemiBold }
        MouseArea { id: ba; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
    }
    component Segmented: Rectangle {
        id: seg
        property var options: []
        property int current: 0
        signal picked(int i)
        width: segRow.implicitWidth + 6; height: 32; radius: 14
        color: win.chip
        Rectangle {
            y: 3; height: parent.height - 6; radius: 11
            color: win.card
            x: segRow.children[seg.current] ? segRow.children[seg.current].x + 3 : 3
            width: segRow.children[seg.current] ? segRow.children[seg.current].width : 0
            Behavior on x { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.3 } }
        }
        Row {
            id: segRow
            x: 3; y: 3; height: parent.height - 6
            Repeater {
                model: seg.options
                Item {
                    width: st.implicitWidth + 22; height: parent.height
                    Text { id: st; anchors.centerIn: parent; text: modelData; color: win.ink; font.pixelSize: 13 }
                    MouseArea { anchors.fill: parent; onClicked: { seg.current = index; seg.picked(index); } }
                }
            }
        }
    }
    component SearchField: Rectangle {
        id: sf
        property alias text: sfi.text
        property string placeholder
        function focusField() { sfi.forceActiveFocus(); }
        height: 36; radius: 12
        color: sfi.activeFocus ? win.card : win.chip
        border.width: sfi.activeFocus ? 2 : 0; border.color: win.accent
        Glyph { id: sg; x: 11; anchors.verticalCenter: parent.verticalCenter; kind: "search"; color: win.ink2; size: 14 }
        TextInput {
            id: sfi
            anchors.left: sg.right; anchors.leftMargin: 8; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
            color: win.ink; font.pixelSize: 13; clip: true; selectByMouse: true; selectionColor: win.tint; selectedTextColor: win.ink
            Text { visible: !parent.text; anchors.verticalCenter: parent.verticalCenter; text: sf.placeholder; color: win.ink2; font: parent.font }
        }
    }
    component Bar: Rectangle {
        property real value: -1            // -1: avanzamento sconosciuto (barra che scorre)
        implicitWidth: 120; implicitHeight: 6; radius: 3; color: win.chip; clip: true
        Rectangle {   // avanzamento noto
            visible: parent.value >= 0
            height: parent.height; radius: 3; color: win.accent
            width: parent.width * Math.max(0, parent.value) / 100
            Behavior on width { NumberAnimation { duration: 200 } }
        }
        Rectangle {   // non noto: un tratto che scorre
            id: slide
            visible: parent.value < 0
            height: parent.height; radius: 3; color: win.accent; width: parent.width * 0.35
            // a piccoli passi: a ogni fotogramma la CPU lavorava per tutta l'installazione
            property real step: 0
            x: -width + (parent.width + width) * step
            Timer { interval: 80; repeat: true; running: slide.visible && win.visible; onTriggered: slide.step = slide.step >= 1 ? 0 : slide.step + 0.05 }
        }
    }
    component Spinner: Item {
        implicitWidth: 28; implicitHeight: 28
        Rectangle {
            anchors.fill: parent; radius: width / 2; color: "transparent"
            border.width: 3; border.color: win.chip
        }
        Canvas {
            anchors.fill: parent
            onPaint: { var c = getContext("2d"); c.reset(); c.strokeStyle = win.accent; c.lineWidth = 3; c.lineCap = "round";
                c.beginPath(); c.arc(width / 2, height / 2, width / 2 - 1.5, 0, Math.PI * 0.6); c.stroke(); }
            Timer { interval: 60; repeat: true; running: parent.visible && win.visible; onTriggered: parent.rotation = (parent.rotation + 24) % 360 }
        }
    }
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
            function O(x, y, r) { c.beginPath(); c.arc(x * s, y * s, r * s, 0, 2 * Math.PI); c.stroke(); }
            switch (kind) {
            case "back": L([0.62, 0.2, 0.32, 0.5, 0.62, 0.8]); break;
            case "next": L([0.38, 0.2, 0.68, 0.5, 0.38, 0.8]); break;
            case "check": L([0.18, 0.52, 0.42, 0.75, 0.84, 0.28]); break;
            case "search": O(0.42, 0.42, 0.27); L([0.63, 0.63, 0.86, 0.86]); break;
            case "star": c.beginPath(); for (var i = 0; i < 10; i++) { var r = i % 2 ? 0.17 : 0.4, an = -Math.PI / 2 + i * Math.PI / 5; c.lineTo((0.5 + r * Math.cos(an)) * s, (0.53 + r * Math.sin(an)) * s); } c.closePath(); c.fill(); break;
            case "globe": O(0.5, 0.5, 0.36); L([0.14, 0.5, 0.86, 0.5]); c.beginPath(); c.ellipse(0.34 * s, 0.14 * s, 0.32 * s, 0.72 * s); c.stroke(); break;
            case "doc": c.strokeRect(0.24 * s, 0.14 * s, 0.52 * s, 0.72 * s); L([0.35, 0.36, 0.65, 0.36]); L([0.35, 0.5, 0.65, 0.5]); L([0.35, 0.64, 0.55, 0.64]); break;
            case "pen": L([0.2, 0.8, 0.28, 0.58, 0.68, 0.18, 0.82, 0.32, 0.42, 0.72, 0.2, 0.8]); break;
            case "play": c.beginPath(); c.moveTo(0.32 * s, 0.2 * s); c.lineTo(0.8 * s, 0.5 * s); c.lineTo(0.32 * s, 0.8 * s); c.closePath(); c.fill(); break;
            case "game": c.beginPath(); c.moveTo(0.5 * s, 0.14 * s); c.lineTo(0.86 * s, 0.5 * s); c.lineTo(0.5 * s, 0.86 * s); c.lineTo(0.14 * s, 0.5 * s); c.closePath(); c.fill(); break;
            case "code": L([0.36, 0.28, 0.14, 0.5, 0.36, 0.72]); L([0.64, 0.28, 0.86, 0.5, 0.64, 0.72]); break;
            case "gear": O(0.5, 0.5, 0.16); for (var k = 0; k < 8; k++) { var a2 = k * Math.PI / 4; L([0.5 + 0.26 * Math.cos(a2), 0.5 + 0.26 * Math.sin(a2), 0.5 + 0.38 * Math.cos(a2), 0.5 + 0.38 * Math.sin(a2)]); } break;
            case "nowifi":
                c.beginPath(); c.arc(0.5 * s, 0.86 * s, 0.62 * s, -0.78 * Math.PI, -0.22 * Math.PI); c.stroke();
                c.beginPath(); c.arc(0.5 * s, 0.86 * s, 0.40 * s, -0.75 * Math.PI, -0.25 * Math.PI); c.stroke();
                c.beginPath(); c.arc(0.5 * s, 0.86 * s, 0.07 * s, 0, 2 * Math.PI); c.fill();
                c.strokeStyle = "#ef4444"; L([0.14, 0.12, 0.86, 0.84]); break;
            case "sync": c.beginPath(); c.arc(0.5 * s, 0.5 * s, 0.32 * s, -0.2 * Math.PI, 1.1 * Math.PI); c.stroke(); L([0.12, 0.34, 0.2, 0.6, 0.42, 0.5]); break;
            }
        }
    }
}
