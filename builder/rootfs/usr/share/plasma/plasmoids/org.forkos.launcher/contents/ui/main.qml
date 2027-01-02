/*
 * Applicazioni ForkOS (GPL-3.0-or-later): il pannello con tutte le app del
 * design system. Si apre dal primo pulsante della dock (stile macOS), dal pulsante
 * Start (stile Windows) o con il tasto Meta. Ricerca per nome, griglia a 6 colonne,
 * piede con l'utente e lo spegnimento. Le app si trascinano per riordinarle, una
 * sopra l'altra per creare una cartella, o sulla dock; col tasto destro si fissano
 * nella dock (anteprima: docs/mockups/forkos-fase3-4.html).
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    toolTipMainText: "Applicazioni"
    toolTipSubText: "Tutte le app di ForkOS"
    hideOnWindowDeactivate: true

    property var apps: []
    property string query: ""
    readonly property bool windowsBar: Plasmoid.configuration.icon === "forkos-symbolic"
    readonly property string dockWord: windowsBar ? "barra" : "dock"

    // ---------- ordine e cartelle ----------
    // "arrangement": identificativi delle app e cartelle { n: nome, a: [app] };
    // le app non elencate (per esempio appena installate) vanno in fondo
    property var arrangement: []
    property var pins: []
    readonly property string helper: "/usr/libexec/forkos/forkos-desktop"
    readonly property var byId: { var m = {}; for (var i = 0; i < apps.length; i++) m[apps[i].id] = apps[i]; return m; }
    readonly property var entries: {
        var out = [], seen = {};
        for (var i = 0; i < arrangement.length; i++) {
            var e = arrangement[i];
            if (typeof e === "string") { if (byId[e] && !seen[e]) { seen[e] = 1; out.push(byId[e]); } continue; }
            if (!e || !e.a) continue;
            var l = e.a.filter(x => byId[x] && !seen[x]);
            l.forEach(x => seen[x] = 1);
            if (l.length) out.push({ folder: true, id: "cartella:" + i, name: e.n || "Cartella", items: l.map(x => byId[x]) });
        }
        for (var j = 0; j < apps.length; j++) if (!seen[apps[j].id]) out.push(apps[j]);
        return out;
    }
    readonly property var shown: {
        var q = query.trim().toLowerCase();
        if (q === "") return entries;
        return apps.filter(a => a.name.toLowerCase().indexOf(q) >= 0 || a.keys.indexOf(q) >= 0);
    }
    function sq(t) { return "'" + String(t).replace(/'/g, "'\\''") + "'"; }
    // l'elenco mostrato, nella forma da salvare
    function plain() { return entries.map(e => e.folder ? { n: e.name, a: e.items.map(x => x.id) } : e.id); }
    function store(l) {
        // una cartella con una sola app torna un'app
        var out = [];
        l.forEach(e => { if (typeof e === "string") out.push(e); else if (e.a.length > 1) out.push(e); else if (e.a.length === 1) out.push(e.a[0]); });
        arrangement = out;
        if (runner.item) runner.item.run(helper + " menu-set " + sq(JSON.stringify(out)));
    }
    function indexOfEntry(l, id) {
        for (var i = 0; i < l.length; i++) if (typeof l[i] === "string" ? l[i] === id : "cartella:" + i === id) return i;
        return -1;
    }
    // app sopra un'altra (o sopra una cartella): stessa cartella
    function joinInto(dragId, targetId) {
        if (dragId === targetId || dragId.indexOf("cartella:") === 0) return;
        var l = plain(), t = indexOfEntry(l, targetId), d = indexOfEntry(l, dragId);
        if (t < 0 || d < 0) return;
        if (typeof l[t] === "string") l[t] = { n: "Cartella", a: [l[t], dragId] };
        else l[t] = { n: l[t].n, a: l[t].a.concat([dragId]) };
        l.splice(d, 1);
        store(l);
        if (l[t > d ? t - 1 : t].a.length === 2) openFolder = "cartella:" + (t > d ? t - 1 : t);      // nuova: si può subito rinominare
    }
    function moveTo(dragId, targetId, after) {
        if (dragId === targetId) return;
        var l = plain(), d = indexOfEntry(l, dragId);
        if (d < 0) return;
        var target = indexOfEntry(l, targetId), e = l.splice(d, 1)[0];
        if (target < 0) return;
        if (target > d) target--;
        l.splice(target + (after ? 1 : 0), 0, e);
        store(l);
    }
    function newFolder(id) {        // dal menu: cartella con una sola app, poi se ne aggiungono altre
        var l = plain(), i = indexOfEntry(l, id);
        if (i < 0) return;
        picking = id;
    }
    property string picking: ""     // "Crea cartella": si sceglie la seconda app con un clic
    function dissolve(id) {
        var l = plain(), i = indexOfEntry(l, id);
        if (i < 0) return;
        openFolder = "";
        l.splice.apply(l, [i, 1].concat(l[i].a));
        store(l);
    }
    function rename(id, name) {
        var l = plain(), i = indexOfEntry(l, id);
        if (i < 0 || typeof l[i] === "string" || l[i].n === name) return;
        l[i].n = name.trim() || "Cartella";
        store(l);
    }
    function takeOut(folderId, appId) {
        var l = plain(), i = indexOfEntry(l, folderId);
        if (i < 0) return;
        l[i].a = l[i].a.filter(x => x !== appId);
        if (l[i].a.length < 2) openFolder = "";
        l.splice(i + 1, 0, appId);
        store(l);
    }
    property string openFolder: ""
    readonly property var folderEntry: { for (var i = 0; i < entries.length; i++) if (entries[i].id === openFolder) return entries[i]; return null; }

    // ---------- dock ----------
    function pin(id, on) {
        pins = on ? pins.concat([id]) : pins.filter(x => x !== id);
        if (runner.item) runner.item.run(helper + (on ? " pin " : " unpin ") + sq(id));
    }
    // tasto destro sulla barra o sulla dock: modalità modifica di ForkOS
    Loader {
        id: hook
        source: "EditHook.qml"
        onLoaded: {
            item.label = Qt.binding(() => root.windowsBar ? "Modifica barra" : "Modifica barra e dock");
            item.watchEditMode = true;
            item.run.connect((c) => { if (runner.item) runner.item.run(c); });
        }
        onStatusChanged: if (status === Loader.Error) console.warn("forkos-launcher: menu ForkOS non caricato")
    }

    // dock in stile macOS: icone che si ingrandiscono un po' sotto il puntatore
    Loader {
        id: zoom
        active: !root.windowsBar && !!root.compactRepresentationItem
        source: "DockZoom.qml"
        onLoaded: item.button = root.compactRepresentationItem
        onStatusChanged: if (status === Loader.Error) console.warn("forkos-launcher: ingrandimento della dock non caricato")
    }

    // ricerca veloce (Windows + Spazio): "forkos-cerca attendi" finisce quando
    // arriva la scorciatoia, poi si torna subito in attesa
    readonly property string waitCmd: "/usr/libexec/forkos/forkos-cerca attendi"
    readonly property string fileCmd: "/usr/libexec/forkos/forkos-cerca-file "
    property var fileQueries: ({})
    Loader {
        id: quick
        source: "Cerca.qml"
        onLoaded: {
            item.apps = Qt.binding(() => root.apps);
            item.launch.connect((f) => root.launch(f));
            item.run.connect((c) => { if (runner.item) runner.item.run(c); });
            item.appsWanted.connect(() => root.refresh());
            item.filesWanted.connect((q) => { var c = root.fileCmd + root.sq(q); root.fileQueries[c] = q; if (runner.item) runner.item.run(c); });
        }
        onStatusChanged: if (status === Loader.Error) console.warn("forkos-launcher: ricerca veloce non caricata")
    }
    Timer { id: waitLater; interval: 5000; onTriggered: if (runner.item) runner.item.run(root.waitCmd) }

    Loader { id: runner; source: "Runner.qml" }
    Loader { id: user; source: "User.qml" }
    Connections {
        target: runner.item
        function onOutput(cmd, out) {
            if (cmd === root.waitCmd) {
                if (out.trim() === "apri") {
                    Qt.callLater(() => { if (runner.item) runner.item.run(root.waitCmd); });
                    if (quick.item) {
                        quick.item.screenOf = root.compactRepresentationItem ? root.compactRepresentationItem.Window.window : null;
                        root.expanded = false;
                        quick.item.toggle();
                    } else if (runner.item) runner.item.run("setsid -f krunner >/dev/null 2>&1");
                } else waitLater.restart();
            } else if (cmd.indexOf(root.fileCmd) === 0) {
                try { if (quick.item) quick.item.setFiles(root.fileQueries[cmd], JSON.parse(out)); } catch (e) {}
                delete root.fileQueries[cmd];
            } else if (cmd.indexOf("forkos-apps") >= 0) {
                try { root.apps = JSON.parse(out); } catch (e) { console.warn("ForkOS: elenco app non valido", e); }
            } else if (cmd === root.helper + " menu") {
                try { root.arrangement = JSON.parse(out); } catch (e) {}
            } else if (cmd === root.helper + " pins") {
                try { root.pins = JSON.parse(out); } catch (e) {}
            }
        }
    }
    function refresh() { if (runner.item) runner.item.run("/usr/libexec/forkos/forkos-apps"); }
    function refreshPins() { if (runner.item) runner.item.run(helper + " pins"); }
    function launch(file) {
        root.expanded = false;
        var f = "'" + file.replace(/'/g, "'\\''") + "'";
        if (runner.item) runner.item.run("kioclient exec " + f + " || gio launch " + f);
    }
    function shutdown() {
        root.expanded = false;
        // schermata di Plasma con le opzioni; il servizio si avvia prima (vedi logomenu)
        if (runner.item) runner.item.run("sh -c 'sleep 0.25; "
            + "dbus-send --session --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.StartServiceByName string:org.kde.LogoutPrompt uint32:0 >/dev/null 2>&1; "
            + "for i in 1 2 3 4 5 6 7 8 9 10; do "
            + "dbus-send --session --print-reply --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptShutDown >/dev/null 2>&1 && exit 0; sleep 0.3; done; exit 1'");
    }
    onExpandedChanged: { if (compactRepresentationItem && compactRepresentationItem.placeAnchor) compactRepresentationItem.placeAnchor(); openFolder = ""; picking = ""; if (expanded) { query = ""; refresh(); refreshPins(); } }
    Component.onCompleted: { refresh(); if (runner.item) { runner.item.run(helper + " menu"); runner.item.run(waitCmd); } }

    compactRepresentation: MouseArea {
        id: btn
        // dock a sinistra o a destra: è la larghezza a essere fissa
        readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property real side: Math.min(width, height)
        Layout.minimumWidth: vertical ? 0 : height
        Layout.preferredWidth: vertical ? -1 : height
        Layout.minimumHeight: vertical ? width : 0
        Layout.preferredHeight: vertical ? width : -1
        hoverEnabled: true
        cursorShape: Qt.ArrowCursor
        onClicked: root.expanded = !root.expanded
        // Barra di Windows: il menu si apre al centro dello schermo, come nello stile
        // macOS, e non sopra il pulsante. È il punto a cui si aggancia la finestra;
        // con Start allineato a sinistra resta sopra il pulsante.
        readonly property Item popupAnchor: anchor
        function placeAnchor() {
            var w = btn.Window.window;
            if (!w) return;
            var left = btn.mapToItem(null, 0, 0).x;
            anchor.x = left < btn.width * 2 ? 0 : btn.mapFromItem(null, w.width / 2, 0).x - btn.width / 2;
        }
        Item { id: anchor; width: btn.width; height: btn.height }
        // nella dock: tessera come le altre app; nella taskbar: logo ForkOS
        Rectangle {
            visible: Plasmoid.configuration.icon !== "forkos-symbolic"
            anchors.centerIn: parent
            width: Math.round(btn.side * 0.6); height: width
            radius: width * 0.24
            gradient: Gradient {
                GradientStop { position: 0; color: "#64748b" }
                GradientStop { position: 1; color: "#334155" }
            }
            scale: btn.pressed ? 0.92 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }
            Kirigami.Icon {
                anchors.centerIn: parent
                width: Math.round(parent.width * 0.55); height: width
                source: "view-app-grid-symbolic"
                isMask: true; color: "white"
            }
        }
        Rectangle {
            visible: Plasmoid.configuration.icon === "forkos-symbolic"
            anchors.fill: parent; anchors.margins: 3
            radius: 8
            color: Kirigami.Theme.textColor
            opacity: root.expanded ? 0.14 : (btn.containsMouse ? 0.08 : 0)
        }
        Kirigami.Icon {
            visible: Plasmoid.configuration.icon === "forkos-symbolic"
            anchors.centerIn: parent
            width: Math.round(parent.height * 0.6); height: width
            source: "forkos-symbolic"
        }
    }

    fullRepresentation: Item {
        id: panel
        // Con la barra di Windows Plasma attacca il menu alla barra e gli toglie gli
        // angoli: staccato di poco li tiene tutti e quattro, come sopra la dock.
        readonly property var popupWindow: panel.Window.window
        readonly property bool adjust: root.windowsBar && !!popupWindow && popupWindow.visualParent !== undefined
        Binding { target: panel.popupWindow; property: "margin"; value: Kirigami.Units.largeSpacing; when: panel.adjust }
        Binding { target: panel.popupWindow; property: "visualParent"; value: root.compactRepresentationItem ? root.compactRepresentationItem.popupAnchor : null; when: panel.adjust && !!root.compactRepresentationItem }
        Layout.preferredWidth: 600
        Layout.minimumWidth: 600
        Layout.maximumWidth: 600
        Layout.preferredHeight: 520
        Layout.minimumHeight: 520
        Keys.onEscapePressed: (e) => {
            if (menu.visible) menu.visible = false;
            else if (root.picking !== "") root.picking = "";
            else if (root.openFolder !== "") root.openFolder = "";
            else e.accepted = false;
        }
        ColumnLayout {
        anchors.fill: parent
        spacing: 12

        QQC2.TextField {
            id: search
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            placeholderText: "Cerca app, file, impostazioni…"
            font.pixelSize: 14
            // come le caselle del Centro di controllo: grigia trasparente (scura nel
            // tema scuro), bordo del colore di sistema quando ci scrivi
            leftPadding: 38
            color: Kirigami.Theme.textColor
            placeholderTextColor: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.5)
            background: Rectangle {
                radius: 12
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, search.activeFocus ? 0.10 : 0.07)
                border.width: search.activeFocus ? 2 : 0
                border.color: Kirigami.Theme.highlightColor
                Kirigami.Icon {
                    source: "search"; isMask: true; color: Kirigami.Theme.textColor; opacity: 0.55
                    width: 16; height: 16
                    anchors.left: parent.left; anchors.leftMargin: 13; anchors.verticalCenter: parent.verticalCenter
                }
            }
            text: root.query
            onTextChanged: root.query = text
            focus: true
            Keys.onReturnPressed: if (root.shown.length > 0) grid.activate(root.shown[0])
            Keys.onDownPressed: grid.forceActiveFocus()
            Connections {
                target: root
                function onExpandedChanged() { if (root.expanded) search.forceActiveFocus(); }
            }
        }
        Text {
            text: root.picking !== "" ? "Clicca l'app da mettere nella cartella insieme a " + (root.byId[root.picking] ? root.byId[root.picking].name : "") + " (Esc per annullare)"
                : root.query !== "" ? "Risultati" : "Trascina un'app sopra un'altra per creare una cartella"
            font.pixelSize: 12; font.weight: Font.DemiBold
            color: Kirigami.Theme.textColor; opacity: 0.6
        }
        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            // le celle lasciano libero lo spazio della barra di scorrimento
            cellWidth: Math.floor((width - gridBar.width - 6) / 6)
            cellHeight: 96
            model: root.shown
            keyNavigationEnabled: true
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: QQC2.ScrollBar { id: gridBar }
            function activate(e) {
                if (root.picking !== "") {
                    var p = root.picking; root.picking = "";
                    if (e.id !== p) root.joinInto(p, e.id);
                    return;
                }
                if (e.folder) root.openFolder = e.id; else root.launch(e.file);
            }
            Keys.onReturnPressed: if (currentIndex >= 0) activate(root.shown[currentIndex])
            delegate: AppCell {
                width: grid.cellWidth; height: grid.cellHeight
                entry: modelData
                pressable: !menu.visible
                current: grid.activeFocus && grid.currentIndex === index
                canArrange: root.query === ""
                onActivated: grid.activate(modelData)
                onMenuWanted: (x, y) => menu.openFor(modelData, "", mapToItem(panel, x, y))
                onDroppedOn: (id, where) => where === 0 ? root.joinInto(id, modelData.id) : root.moveTo(id, modelData.id, where > 0)
            }
            Text {
                anchors.centerIn: parent
                visible: grid.count === 0
                text: root.apps.length === 0 ? "Carico le app…" : "Nessuna app trovata"
                color: Kirigami.Theme.textColor; opacity: 0.6
            }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Kirigami.Theme.textColor; opacity: 0.12 }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Rectangle {
                width: 28; height: 28; radius: 14
                color: Kirigami.Theme.highlightColor
                Text {
                    anchors.centerIn: parent
                    text: (user.item && user.item.loginName ? user.item.loginName : "U").charAt(0).toUpperCase()
                    color: Kirigami.Theme.highlightedTextColor; font.pixelSize: 13; font.weight: Font.DemiBold
                }
            }
            Text {
                text: user.item ? (user.item.fullName || user.item.loginName) : "Utente"
                font.pixelSize: 13; color: Kirigami.Theme.textColor
                Layout.fillWidth: true
            }
            MouseArea {
                implicitWidth: offRow.implicitWidth + 20; implicitHeight: 30
                hoverEnabled: true
                cursorShape: Qt.ArrowCursor
                onClicked: root.shutdown()
                Rectangle { anchors.fill: parent; radius: 15; color: Kirigami.Theme.textColor; opacity: parent.containsMouse ? 0.08 : 0 }
                RowLayout {
                    id: offRow
                    anchors.centerIn: parent
                    Text { text: "Spegni"; font.pixelSize: 13; color: Kirigami.Theme.textColor; opacity: 0.75 }
                    Kirigami.Icon { source: "system-shutdown-symbolic"; implicitWidth: 13; implicitHeight: 13; Layout.preferredWidth: 13; Layout.preferredHeight: 13; Layout.maximumWidth: 13; Layout.maximumHeight: 13; isMask: true; color: Kirigami.Theme.textColor; opacity: 0.75 }
                }
            }
        }
        }

        FolderView {
            anchors.fill: parent
            anchors.topMargin: 60; anchors.bottomMargin: 56; anchors.leftMargin: 34; anchors.rightMargin: 34
            folder: root.folderEntry
            onClosed: root.openFolder = ""
            onRenamed: (n) => root.rename(root.openFolder, n)
            onLaunched: (f) => root.launch(f)
            onMenuWanted: (e, item, x, y) => menu.openFor(e, root.openFolder, item.mapToItem(panel, x, y))
        }
        AppMenu {
            id: menu
            anchors.fill: parent
            dockWord: root.dockWord
            pins: root.pins
            onOpened: (e) => e.folder ? root.openFolder = e.id : root.launch(e.file)
            onPinned: (id, on) => root.pin(id, on)
            onFolderWanted: (id) => root.newFolder(id)
            onDissolved: (id) => root.dissolve(id)
            onTakenOut: (folder, id) => root.takeOut(folder, id)
        }
    }
}
