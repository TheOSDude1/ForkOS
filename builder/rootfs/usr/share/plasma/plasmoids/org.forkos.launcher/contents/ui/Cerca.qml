// Ricerca veloce (Windows + Spazio): app, impostazioni, file, calcoli e Internet
// (docs/mockups/forkos-animazioni-spotlight.html). Superficie trasparente grande
// quanto lo schermo, sopra tutto: un clic fuori dal riquadro la chiude.
import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.layershell as LayerShell

Window {
    id: ov
    property var apps: []
    property var screenOf: null              // finestra della barra: stesso schermo
    signal launch(string file)
    signal run(string cmd)
    signal filesWanted(string query)
    signal appsWanted()

    color: "transparent"
    flags: Qt.FramelessWindowHint
    visible: false
    LayerShell.Window.scope: "forkos-cerca"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityExclusive

    readonly property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    readonly property color ink: dark ? "#eceef3" : "#15171c"
    readonly property color ink2: dark ? "#99a0ad" : "#5d6472"
    readonly property color accent: Kirigami.Theme.highlightColor

    property bool open: false
    property var results: []
    property var files: []
    property int sel: 0
    property var pointer: null               // ultima posizione del mouse
    readonly property string query: input.text.trim()
    onQueryChanged: { sel = 0; if (query.length < 2) files = []; rebuild(); fileTimer.restart(); }

    function toggle() { open ? hideNow() : showNow(); }
    function showNow() {
        if (open) return;
        open = true;
        pointer = null;
        ov.appsWanted();
        input.text = ""; files = []; rebuild();
        if (!visible) {
            var s = screenOf ? screenOf.screen : null;
            if (s) { screen = s; width = s.width; height = s.height; }
            visible = true;
        }
        closing.stop(); opening.restart();
        input.forceActiveFocus();
    }
    function hideNow() {
        if (!open) return;
        open = false;
        opening.stop(); closing.restart();
    }

    readonly property var pages: [
        ["wifi", "Wi-Fi", "rete internet wireless"], ["bluetooth", "Bluetooth", "cuffie mouse tastiera"],
        ["rete", "Rete", "cavo ethernet vpn proxy aereo"], ["schermo", "Schermo", "monitor risoluzione hertz luce notturna luminosita"],
        ["suono", "Suono", "volume audio altoparlanti"], ["notifiche", "Notifiche", "non disturbare avvisi"],
        ["aspetto", "Aspetto", "tema scuro chiaro colore trasparenza"], ["sfondo", "Sfondo e stili", "immagine desktop blocco orologio batteria"],
        ["barra", "Barra e Dock", "dock taskbar mac windows cestino"], ["widget", "Widget", "orologio meteo calendario promemoria"],
        ["island", "Fork Island", "isola musica timer"], ["utenti", "Utenti", "account password foto"],
        ["privacy", "Privacy e sicurezza", "blocco schermo password"], ["generali", "Generali", "info lingua data ora energia versione"],
        ["aggiornamenti", "Aggiornamenti", "update versione forkos"]
    ]
    function plain(t) { return String(t).toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }
    // 0 = comincia così, 1 = comincia una parola, 2 = contiene, 3 = parole chiave, -1 = no
    function rank(name, keys, q) {
        var n = plain(name), i = n.indexOf(q);
        if (i === 0) return 0;
        if (i > 0) return /[\s\-.(]/.test(n.charAt(i - 1)) ? 1 : 2;
        return q.length > 1 && (" " + plain(keys)).indexOf(" " + q) >= 0 ? 3 : -1;
    }
    function best(list, q, max) {
        return list.map((e, i) => ({ e: e, i: i, r: rank(e.title, e.keys || "", q) })).filter(x => x.r >= 0)
                   .sort((a, b) => a.r - b.r || a.i - b.i).slice(0, max).map(x => Object.assign({ rank: x.r }, x.e));
    }

    // calcoli: + − × ÷ ^ % e parentesi, con la virgola. Mai "eval" su quello che si scrive.
    function calc(text) {
        var t = text.replace(/\s+/g, "").replace(/[×x]/gi, "*").replace(/[÷:]/g, "/").replace(/−/g, "-").replace(/,/g, ".").replace(/=$/, "");
        if (!/\d/.test(t) || !/^[\d.+\-*\/^%()]+$/.test(t) || !/\d[%)]*[+\-*\/^]|%|\(/.test(t)) return null;
        var p = 0;
        function bad() { throw new Error("calcolo"); }
        function atom() {
            var v;
            if (t[p] === "-") { p++; return -power(); }
            if (t[p] === "+") { p++; return power(); }
            if (t[p] === "(") { p++; v = sum(); if (t[p] !== ")") bad(); p++; }
            else { var m = /^(\d+\.?\d*|\.\d+)/.exec(t.slice(p)); if (!m) bad(); p += m[0].length; v = Number(m[0]); }
            while (t[p] === "%") { p++; v /= 100; }
            return v;
        }
        function power() { var v = atom(); if (t[p] === "^") { p++; return Math.pow(v, power()); } return v; }
        function product() { var v = power(); while (t[p] === "*" || t[p] === "/") { var o = t[p++], r = power(); v = o === "*" ? v * r : v / r; } return v; }
        function sum() { var v = product(); while (t[p] === "+" || t[p] === "-") { var o = t[p++], r = product(); v = o === "+" ? v + r : v - r; } return v; }
        try {
            var v = sum();
            if (p !== t.length || !isFinite(v)) return null;
            return String(Number(v.toPrecision(12))).replace(".", ",");
        } catch (e) { return null; }
    }

    function rebuild() {
        var q = plain(query), out = [];
        if (q !== "") {
            var c = calc(query);
            if (c !== null) out.push({ kind: "calc", title: c, group: "Invio per copiare", icon: "accessories-calculator" });
            var found = best(apps.map(a => ({ kind: "app", title: a.name, keys: a.keys, group: "App", icon: a.icon, file: a.file })), q, 4);
            var inSettings = best(pages.map(p => ({ kind: "page", title: p[1], keys: p[2], group: "Impostazioni", icon: "preferences-system", id: p[0] })), q, 3);
            // davanti il gruppo con il nome più vicino a quello scritto
            out = out.concat(inSettings.length && found.length && inSettings[0].rank < found[0].rank ? inSettings.concat(found) : found.concat(inSettings));
            out = out.concat(files.slice(0, 4).map(f => ({ kind: "file", title: f.name, group: f.where, icon: f.folder ? "folder" : iconFor(f.name), path: f.path })));
            if (c === null) out.push({ kind: "web", title: "Cerca “" + query + "” su Internet", group: "Web", icon: "internet-web-browser" });
        }
        results = out;
        if (sel >= out.length) sel = 0;
    }
    function iconFor(name) {
        var e = name.split(".").pop().toLowerCase();
        if (/^(png|jpe?g|gif|webp|svg|heic|bmp)$/.test(e)) return "image-x-generic";
        if (/^(mp3|flac|ogg|wav|m4a|opus)$/.test(e)) return "audio-x-generic";
        if (/^(mp4|mkv|avi|mov|webm)$/.test(e)) return "video-x-generic";
        if (/^(zip|7z|rar|gz|xz|tar|deb)$/.test(e)) return "package-x-generic";
        if (e === "pdf") return "application-pdf";
        if (/^(odt|docx?|rtf)$/.test(e)) return "x-office-document";
        if (/^(ods|xlsx?|csv)$/.test(e)) return "x-office-spreadsheet";
        if (/^(odp|pptx?)$/.test(e)) return "x-office-presentation";
        return "text-x-generic";
    }
    function setFiles(q, list) { if (q === query) { files = list; rebuild(); } }
    onAppsChanged: if (open) rebuild()
    Timer { id: fileTimer; interval: 140; onTriggered: if (ov.query.length > 1) ov.filesWanted(ov.query) }

    function sq(t) { return "'" + String(t).replace(/'/g, "'\\''") + "'"; }
    function activate(i) {
        var r = results[i];
        if (!r) return;
        hideNow();
        if (r.kind === "app") launch(r.file);
        else if (r.kind === "page") run("setsid -f forkos-impostazioni " + r.id + " >/dev/null 2>&1");
        else if (r.kind === "file") run("setsid -f xdg-open " + sq(r.path) + " >/dev/null 2>&1");
        else if (r.kind === "calc") { clip.text = r.title; clip.selectAll(); clip.copy(); }
        else run("setsid -f xdg-open " + sq("https://www.google.com/search?q=" + encodeURIComponent(query)) + " >/dev/null 2>&1");
    }
    TextEdit { id: clip; visible: false }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: ov.hideNow() }

    Rectangle {
        id: card
        width: Math.min(620, parent.width * 0.88)
        x: Math.round((parent.width - width) / 2)
        y: Math.round(parent.height * 0.2)
        height: 60 + (ov.results.length ? list.contentHeight + 17 : 0)
        Behavior on height { enabled: ov.open && opening.done; NumberAnimation { duration: 340; easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
        radius: 24
        clip: true
        color: ov.dark ? Qt.rgba(0.118, 0.13, 0.16, 0.97) : Qt.rgba(0.973, 0.976, 0.988, 0.97)
        border.width: 1
        border.color: ov.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0.06, 0.08, 0.12, 0.12)
        opacity: 0
        transformOrigin: Item.Top
        transform: Translate { id: drop }
        ParallelAnimation {
            id: opening
            property bool done: false
            onStarted: done = false
            onFinished: done = true
            NumberAnimation { target: card; property: "opacity"; to: 1; duration: 150 }
            NumberAnimation { target: card; property: "scale"; from: 0.93; to: 1; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.9 }
            NumberAnimation { target: drop; property: "y"; from: -14; to: 0; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.9 }
        }
        ParallelAnimation {
            id: closing
            NumberAnimation { target: card; property: "opacity"; to: 0; duration: 200; easing.type: Easing.InCubic }
            NumberAnimation { target: card; property: "scale"; to: 0.95; duration: 200; easing.type: Easing.InBack }
            NumberAnimation { target: drop; property: "y"; to: -8; duration: 200; easing.type: Easing.InBack }
            onFinished: if (!ov.open) ov.visible = false
        }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: input.forceActiveFocus() }

        Kirigami.Icon { x: 20; y: 19; width: 22; height: 22; source: "search"; isMask: true; color: ov.ink; opacity: 0.6 }
        TextInput {
            id: input
            x: 56; width: parent.width - 76; height: 60
            verticalAlignment: TextInput.AlignVCenter
            font.pixelSize: 21; color: ov.ink
            selectByMouse: true; clip: true
            selectionColor: ov.accent
            Keys.onEscapePressed: ov.hideNow()
            Keys.onReturnPressed: ov.activate(ov.sel)
            Keys.onEnterPressed: ov.activate(ov.sel)
            Keys.onDownPressed: if (ov.results.length) ov.sel = (ov.sel + 1) % ov.results.length
            Keys.onUpPressed: if (ov.results.length) ov.sel = (ov.sel + ov.results.length - 1) % ov.results.length
            Keys.onTabPressed: if (ov.results.length) ov.sel = (ov.sel + 1) % ov.results.length
            // la stessa scorciatoia chiude, anche se KWin la lasciasse alla finestra
            Keys.onPressed: (e) => { if (e.key === Qt.Key_Space && (e.modifiers & Qt.MetaModifier)) { e.accepted = true; ov.hideNow(); } }
            Text { visible: !input.text; anchors.verticalCenter: parent.verticalCenter; text: "Cerca app, file, impostazioni o fai un calcolo"; font: input.font; color: ov.ink2; elide: Text.ElideRight; width: parent.width }
        }
        Rectangle { x: 16; y: 60; width: parent.width - 32; height: 1; visible: ov.results.length > 0; color: ov.ink; opacity: 0.1 }
        ListView {
            id: list
            x: 8; y: 69; width: parent.width - 16; height: contentHeight
            interactive: false
            model: ov.results
            Rectangle {      // riga scelta: scorre da un risultato all'altro
                z: -1
                visible: ov.results.length > 0
                width: list.width; height: 46; radius: 14
                color: Qt.rgba(ov.accent.r, ov.accent.g, ov.accent.b, ov.dark ? 0.34 : 0.18)
                y: ov.sel * 46
                Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            }
            delegate: Item {
                required property var modelData
                required property int index
                width: list.width; height: 46
                Kirigami.Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; source: modelData.icon }
                Text {
                    x: 52; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 64 - where.width - 12
                    text: modelData.title; textFormat: Text.PlainText; elide: Text.ElideRight; color: ov.ink
                    font.pixelSize: modelData.kind === "calc" ? 20 : 15; font.weight: modelData.kind === "calc" ? Font.DemiBold : Font.Normal
                }
                Text {
                    id: where
                    anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 200)
                    text: modelData.group; textFormat: Text.PlainText; elide: Text.ElideMiddle; color: ov.ink2; font.pixelSize: 12
                }
                MouseArea {
                    anchors.fill: parent; hoverEnabled: true
                    // solo se il mouse si muove davvero: un risultato che compare sotto
                    // il puntatore fermo non deve essere scelto
                    onPositionChanged: (m) => {
                        var g = mapToItem(null, m.x, m.y), old = ov.pointer;
                        ov.pointer = g;
                        if (old && (Math.abs(g.x - old.x) > 2 || Math.abs(g.y - old.y) > 2)) ov.sel = index;
                    }
                    onClicked: ov.activate(index)
                }
            }
        }
    }
}
