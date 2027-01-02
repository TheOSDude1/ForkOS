/*
 * Note ForkOS (GPL-3.0-or-later).
 * Anteprima approvata: docs/mockups/forkos-note-promemoria-stato.html
 * Salvataggio e formattazione: store (forkos-note).
 */
import QtQuick
import QtQuick.Window
import QtQuick.Layouts

Window {
    id: win
    title: "Note"
    visible: true
    width: 1060; height: 660
    minimumWidth: 760; minimumHeight: 440

    // ---------- colori ----------
    SystemPalette { id: pal; colorGroup: SystemPalette.Active }
    readonly property bool dark: pal.window.hslLightness < 0.5
    readonly property color accent: pal.highlight
    readonly property color bg: dark ? "#16181e" : "#fcfcfe"
    readonly property color side: dark ? "#1d2027" : "#f1f3f7"
    readonly property color line: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0.06, 0.08, 0.12, 0.10)
    readonly property color ink: dark ? "#eceef3" : "#15171c"
    readonly property color ink2: dark ? "#8a909c" : "#6b7280"
    readonly property color chip: dark ? "#2a2e37" : Qt.rgba(0.28, 0.33, 0.45, 0.19)    // velo grigio: più scuro di qualunque sfondo
    readonly property color card: dark ? "#262a33" : "#ffffff"
    readonly property color red: "#ef4444"
    // finestra trasparente con lo sfondo sfocato (vedi python/forkos_vetro.py)
    readonly property real glassK: typeof glass !== "undefined" ? glass : 1
    color: glassK < 1 ? "transparent" : bg
    // trasparente è solo la colonna a sinistra, come su macOS: il resto è pieno
    Rectangle { z: -1; x: sidebar.width; width: win.width - x; height: win.height; color: win.bg }
    readonly property var itLocale: Qt.locale("it_IT")

    // ---------- dati ----------
    property var db: ({ folders: [], notes: [] })
    property int rev: 0
    property string view: "all"            // all | trash | id di una cartella
    property string search: ""
    property string cur: ""                // nota aperta
    property bool loading: false           // mentre si carica una nota nell'editor
    property string renamingFolder: ""
    property string menuFor: ""
    property alias ed: editor

    Component.onCompleted: {
        db = JSON.parse(store.load());
        rev++;
        rebuild();
        if (rows.count) open(rows.get(0).nid);
    }
    function commit() { saveFile.restart(); rev++; }
    Timer { id: saveFile; interval: 500; onTriggered: store.save(JSON.stringify(win.db)) }
    onClosing: { flushEditor(); store.save(JSON.stringify(db)); }

    function note(id) { for (var i = 0; i < db.notes.length; i++) if (db.notes[i].id === id) return db.notes[i]; return null; }
    function folder(id) { for (var i = 0; i < db.folders.length; i++) if (db.folders[i].id === id) return db.folders[i]; return null; }
    function notesFor(v) {
        var q = search.trim().toLowerCase(), out = [];
        for (var i = 0; i < db.notes.length; i++) {
            var n = db.notes[i];
            if (q !== "") {
                if (!n.deleted && (n.title + " " + (n.text || "")).toLowerCase().indexOf(q) >= 0) out.push(n);
                continue;
            }
            if (v === "trash") { if (n.deleted) out.push(n); }
            else if (n.deleted) continue;
            else if (v === "all" || n.folder === v) out.push(n);
        }
        out.sort((a, b) => b.modified.localeCompare(a.modified));
        return out;
    }
    function count(v) { rev; return notesFor(v).length; }

    // ---------- elenco delle note (aggiornato a differenze: animazioni) ----------
    ListModel { id: rows }
    function rowData(n) {
        return { nid: n.id, title: n.title || "Nuova nota", preview: n.preview || "", modified: n.modified,
                 folderName: folder(n.folder) ? folder(n.folder).name : "" };
    }
    function rebuild() {
        var target = notesFor(view);
        var ids = target.map(n => n.id);
        for (var r = rows.count - 1; r >= 0; r--) if (ids.indexOf(rows.get(r).nid) < 0) rows.remove(r);
        for (var i = 0; i < target.length; i++) {
            var d = rowData(target[i]);
            if (i < rows.count && rows.get(i).nid === d.nid) { rows.set(i, d); continue; }
            var j = -1;
            for (var k = i + 1; k < rows.count; k++) if (rows.get(k).nid === d.nid) { j = k; break; }
            if (j >= 0) { rows.move(j, i, 1); rows.set(i, d); } else rows.insert(i, d);
        }
    }
    onViewChanged: {
        flushEditor();
        rows.clear(); rebuild();
        open(rows.count ? rows.get(0).nid : "");
    }
    onSearchChanged: { rows.clear(); rebuild(); }

    // ---------- editor ----------
    function open(id) {
        if (id === cur) return;
        flushEditor();
        cur = id;
        var n = note(id);
        loading = true;
        editor.text = n ? n.html : "";
        editor.readOnly = !n || !!n.deleted;
        loading = false;
        editorFade.restart();
        if (n && !n.deleted && (n.text || "") === "") { editor.forceActiveFocus(); editor.cursorPosition = editor.length; }
    }
    property bool dirty: false
    function flushEditor() {
        if (!dirty) return;
        dirty = false;
        var n = note(cur);
        if (!n) return;
        n.html = editor.getFormattedText(0, editor.length);
        var plain = editor.getText(0, editor.length);
        n.text = plain;
        var lines = plain.split(/[\n\u2029\u2028]/).map(s => s.replace(/^[\u2610\u2611]\s*/, "").trim()).filter(s => s !== "");
        n.title = lines.length ? lines[0].substring(0, 80) : "Nuova nota";
        n.preview = lines.length > 1 ? lines[1].substring(0, 100) : "";
        n.modified = store.now();
        commit();
        rebuild();
    }
    Timer { id: typing; interval: 700; onTriggered: win.flushEditor() }
    function edited() { if (loading || !cur) return; dirty = true; typing.restart(); }
    function fmt(op) {
        if (!cur || editor.readOnly) return;
        var a = editor.selectionStart, b = editor.selectionEnd;
        if (store.fmt(editor.textDocument, a, b, op)) { edited(); editor.select(a, b); }
        editor.forceActiveFocus();
    }

    // ---------- azioni ----------
    function newNote() {
        if (search !== "") searchInput.text = "";
        var f = folder(view) ? view : (db.folders.length ? db.folders[0].id : "");
        if (f === "") { db.folders.push({ id: store.newId(), name: "Note" }); f = db.folders[0].id; }
        if (view === "trash") view = "all";
        flushEditor();
        var n = { id: store.newId(), folder: f, deleted: "", modified: store.now(), title: "Nuova nota", preview: "", text: "", html: "" };
        db.notes.push(n);
        commit();
        rebuild();
        list.positionViewAtBeginning();
        open(n.id);
    }
    function deleteNote(id) {
        var n = note(id);
        if (!n) return;
        flushEditor();
        var idx = -1;
        for (var i = 0; i < rows.count; i++) if (rows.get(i).nid === id) idx = i;
        if (n.deleted) db.notes = db.notes.filter(x => x.id !== id);   // dal cestino: per sempre
        else n.deleted = store.now();
        commit();
        rebuild();
        if (cur === id) { cur = ""; open(rows.count ? rows.get(Math.min(Math.max(idx, 0), rows.count - 1)).nid : ""); }
    }
    function restoreNote(id) {
        var n = note(id);
        if (!n) return;
        n.deleted = "";
        if (!folder(n.folder) && db.folders.length) n.folder = db.folders[0].id;
        commit(); rebuild();
        cur = ""; open(rows.count ? rows.get(0).nid : "");
    }
    function addFolder() {
        var f = { id: store.newId(), name: "Nuova cartella" };
        db.folders.push(f);
        commit();
        view = f.id;
        renamingFolder = f.id;
    }
    function renameFolder(id, name) {
        renamingFolder = "";
        var f = folder(id);
        if (f && name.trim() !== "") { f.name = name.trim(); commit(); rebuild(); }
    }
    function deleteFolder(id) {
        var now = store.now();
        for (var i = 0; i < db.notes.length; i++) if (db.notes[i].folder === id && !db.notes[i].deleted) db.notes[i].deleted = now;
        db.folders = db.folders.filter(f => f.id !== id);
        if (view === id) view = "all";
        commit(); rebuild();
    }
    function whenText(iso) {
        if (!iso) return "";
        var d = new Date(iso);
        var t = new Date();
        if (d.toDateString() === t.toDateString()) return Qt.formatTime(d, "HH:mm");
        var y = new Date(); y.setDate(y.getDate() - 1);
        if (d.toDateString() === y.toDateString()) return "Ieri";
        return Qt.formatDate(d, "dd/MM/yy");
    }

    Shortcut { sequence: "Ctrl+N"; onActivated: win.newNote() }
    Shortcut { sequence: "Ctrl+F"; onActivated: searchInput.forceActiveFocus() }
    Shortcut { sequence: "Ctrl+B"; onActivated: win.fmt("bold") }
    Shortcut { sequence: "Ctrl+I"; onActivated: win.fmt("italic") }
    Shortcut { sequence: "Ctrl+U"; onActivated: win.fmt("underline") }
    Shortcut { sequence: "Ctrl+Shift+L"; onActivated: win.fmt("check") }
    Shortcut { sequence: "Escape"; onActivated: { win.menuFor = ""; styleMenu.visible = false; } }

    // ================================================================ cartelle
    Rectangle {
        id: sidebar
        width: 220
        anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: parent.left
        color: win.glassK < 1 ? Qt.rgba(win.side.r, win.side.g, win.side.b, win.glassK) : win.side
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: win.line }
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 12
            spacing: 8
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 34; radius: 12
                color: win.dark ? Qt.rgba(1, 1, 1, 0.06) : "#e4e8ef"
                Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "⌕"; color: win.ink2; font.pixelSize: 15 }
                TextInput {
                    id: searchInput
                    anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: 32; anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 13; color: win.ink; selectByMouse: true
                    onTextChanged: win.search = text
                    Text { visible: !parent.text; text: "Cerca"; color: win.ink2; font: parent.font }
                }
            }
            ListView {
                id: folders
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: {
                    win.rev;
                    var m = [{ id: "all", name: "Tutte le note", kind: "all" }, { kind: "hdr", name: "Cartelle", id: "" }];
                    for (var i = 0; i < win.db.folders.length; i++) m.push({ id: win.db.folders[i].id, name: win.db.folders[i].name, kind: "folder" });
                    m.push({ kind: "gap", id: "", name: "" });
                    m.push({ id: "trash", name: "Eliminate di recente", kind: "trash" });
                    return m;
                }
                currentIndex: { var v = win.view, m = model; for (var i = 0; i < m.length; i++) if (m[i].id === v) return i; return -1; }
                highlightFollowsCurrentItem: false
                // pillola blu che scorre sotto la cartella scelta
                highlight: Rectangle {
                    visible: folders.currentIndex >= 0 && win.search === ""
                    width: folders.width; height: 34; radius: 12
                    color: win.accent
                    y: folders.currentItem ? folders.currentItem.y : 0
                    Behavior on y { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
                }
                delegate: Item {
                    width: folders.width
                    height: modelData.kind === "hdr" ? 28 : modelData.kind === "gap" ? 10 : 34
                    readonly property bool on: win.view === modelData.id && win.search === ""
                    Text {
                        visible: modelData.kind === "hdr"
                        x: 8; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                        text: modelData.name.toUpperCase(); font.pixelSize: 10; font.weight: Font.DemiBold
                        font.letterSpacing: 0.6; color: win.ink2
                    }
                    RowLayout {
                        visible: modelData.kind !== "hdr" && modelData.kind !== "gap"
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                        spacing: 8
                        Text {
                            text: modelData.kind === "all" ? "▤" : modelData.kind === "trash" ? "🗑" : "▭"
                            font.pixelSize: 13; color: parent.parent.on ? "white" : win.accent
                        }
                        Text {
                            visible: win.renamingFolder !== modelData.id
                            Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight
                            font.pixelSize: 13; color: parent.parent.on ? "white" : win.ink
                        }
                        TextInput {
                            visible: win.renamingFolder === modelData.id && modelData.id !== ""
                            Layout.fillWidth: true
                            text: modelData.name; font.pixelSize: 13; color: parent.parent.on ? "white" : win.ink; selectByMouse: true
                            onVisibleChanged: if (visible) { forceActiveFocus(); selectAll(); }
                            onEditingFinished: if (visible) win.renameFolder(modelData.id, text)
                        }
                        Text {
                            text: modelData.kind === "hdr" || modelData.kind === "gap" ? "" : win.count(modelData.id)
                            font.pixelSize: 12; color: parent.parent.on ? Qt.rgba(1, 1, 1, 0.8) : win.ink2
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: modelData.kind !== "hdr" && modelData.kind !== "gap" && win.renamingFolder !== modelData.id
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (m) => {
                            searchInput.text = "";
                            win.view = modelData.id;
                            if (m.button === Qt.RightButton && modelData.kind === "folder") {
                                win.menuFor = modelData.id;
                                var p = mapToItem(win.contentItem, m.x, m.y);
                                folderMenu.x = p.x + 6; folderMenu.y = p.y + 6;
                            }
                        }
                        onDoubleClicked: if (modelData.kind === "folder") win.renamingFolder = modelData.id
                    }
                }
            }
            Text {
                text: "＋ Nuova cartella"; color: win.accent; font.pixelSize: 13; Layout.leftMargin: 10
                MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: win.addFolder() }
            }
        }
    }

    // icone a tratto come quelle del centro di controllo (docs/mockups/forkos-fase2-ritocchi.html)
    component LineIcon: Canvas {
        property string kind
        property color tone: "black"
        width: 18; height: 18
        onToneChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset();
            c.scale(width / 20, height / 20);
            c.strokeStyle = tone; c.lineWidth = 1.7; c.lineCap = "round"; c.lineJoin = "round";
            function P(d) { c.beginPath(); c.path = d; c.stroke(); }
            if (kind === "new") {
                P("M10.5 3.5 H6 A2.5 2.5 0 0 0 3.5 6 V14 A2.5 2.5 0 0 0 6 16.5 H14 A2.5 2.5 0 0 0 16.5 14 V9.5");
                P("M8 12 L8.6 9.4 L14.9 3.1 A1.4 1.4 0 0 1 16.9 5.1 L10.6 11.4 Z");
            } else {
                P("M3.5 5.5 H16.5 M8 5.5 V4 A1 1 0 0 1 9 3 H11 A1 1 0 0 1 12 4 V5.5");
                P("M5.2 5.5 L5.9 15.1 A1.5 1.5 0 0 0 7.4 16.5 H12.6 A1.5 1.5 0 0 0 14.1 15.1 L14.8 5.5");
                P("M8.5 8.8 V13.2 M11.5 8.8 V13.2");
            }
        }
    }

    // ================================================================ elenco delle note
    Rectangle {
        id: listPane
        width: 290
        anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: sidebar.right
        color: win.bg
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: win.line }
        RowLayout {
            id: listHead
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 14; anchors.topMargin: 16
            Text {
                Layout.fillWidth: true
                text: win.search !== "" ? "Risultati" : win.view === "all" ? "Tutte le note"
                    : win.view === "trash" ? "Eliminate di recente" : (win.folder(win.view) ? win.folder(win.view).name : "")
                font.pixelSize: 18; font.weight: Font.Bold; color: win.ink; elide: Text.ElideRight
            }
            Rectangle {
                id: newBtn
                Layout.preferredWidth: 32; Layout.preferredHeight: 32; radius: 10
                color: newArea.containsMouse ? Qt.darker(win.chip, win.dark ? 0.85 : 1.05) : win.chip
                LineIcon { anchors.centerIn: parent; kind: "new"; tone: win.ink }
                SequentialAnimation {
                    id: newPop
                    NumberAnimation { target: newBtn; property: "scale"; to: 0.8; duration: 90 }
                    NumberAnimation { target: newBtn; property: "scale"; to: 1; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 3 }
                }
                MouseArea { id: newArea; anchors.fill: parent; hoverEnabled: true; onClicked: { newPop.restart(); win.newNote(); } }
            }
        }
        Text {
            visible: rows.count === 0
            anchors.horizontalCenter: parent.horizontalCenter; y: 120
            text: win.search !== "" ? "Nessun risultato" : "Nessuna nota"; font.pixelSize: 14; color: win.ink2
        }
        ListView {
            id: list
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: listHead.bottom; anchors.bottom: parent.bottom
            anchors.margins: 10; anchors.topMargin: 12
            clip: true
            spacing: 4
            model: rows
            boundsBehavior: Flickable.StopAtBounds
            // la nota nuova "nasce" in alto con un rimbalzo; quella eliminata si restringe
            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 }
                    NumberAnimation { property: "scale"; from: 0.5; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
                }
            }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; to: 0; duration: 220 }
                    NumberAnimation { property: "scale"; to: 0.6; duration: 260; easing.type: Easing.InCubic }
                }
            }
            displaced: Transition { SpringAnimation { property: "y"; spring: 4; damping: 0.34; epsilon: 0.3 } }
            move: Transition { SpringAnimation { property: "y"; spring: 4; damping: 0.34; epsilon: 0.3 } }

            delegate: Rectangle {
                id: nrow
                width: list.width
                height: 62
                radius: 14
                readonly property bool on: win.cur === model.nid
                color: on ? Qt.rgba(win.accent.r, win.accent.g, win.accent.b, win.dark ? 0.30 : 0.14)
                          : (rowArea.containsMouse ? (win.dark ? Qt.rgba(1, 1, 1, 0.04) : Qt.rgba(0, 0, 0, 0.03)) : "transparent")
                Behavior on color { ColorAnimation { duration: 140 } }
                Column {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 12; anchors.rightMargin: 12
                    spacing: 3
                    Text { width: parent.width; text: model.title; font.pixelSize: 13; font.weight: Font.DemiBold; color: win.ink; elide: Text.ElideRight }
                    Text {
                        width: parent.width
                        text: win.whenText(model.modified) + "  " + (model.preview || (win.view === "all" || win.search !== "" ? model.folderName : "Nessun altro testo"))
                        font.pixelSize: 12; color: win.ink2; elide: Text.ElideRight
                    }
                }
                MouseArea { id: rowArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.open(model.nid) }
            }
        }
    }

    // ================================================================ editor
    Item {
        id: edPane
        anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: listPane.right; anchors.right: parent.right

        // barra degli strumenti
        RowLayout {
            id: tools
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 14; anchors.leftMargin: 24
            spacing: 6
            readonly property bool inTrash: { win.rev; var n = win.note(win.cur); return !!n && !!n.deleted; }
            Repeater {
                model: tools.inTrash ? [] : [["bold", "B"], ["italic", "I"], ["style", "Aa"], ["bullet", "• Elenco"], ["check", "☑ Lista"]]
                Rectangle {
                    id: tb
                    Layout.preferredHeight: 32
                    Layout.preferredWidth: tbText.implicitWidth + 22
                    radius: 10
                    opacity: win.cur !== "" ? 1 : 0.4
                    color: tbArea.containsMouse ? Qt.darker(win.chip, win.dark ? 0.85 : 1.05) : win.chip
                    scale: tbArea.pressed ? 0.92 : 1
                    Behavior on scale { SpringAnimation { spring: 4; damping: 0.3; epsilon: 0.004 } }
                    Text {
                        id: tbText; anchors.centerIn: parent; text: modelData[1]; font.pixelSize: 13; color: win.ink
                        font.weight: modelData[0] === "bold" ? Font.Bold : Font.Normal
                        font.italic: modelData[0] === "italic"
                    }
                    MouseArea {
                        id: tbArea; anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            if (modelData[0] === "style") { var p = tb.mapToItem(win.contentItem, 0, tb.height + 6); styleMenu.x = p.x; styleMenu.y = p.y; styleMenu.visible = !styleMenu.visible; }
                            else win.fmt(modelData[0]);
                        }
                    }
                }
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                visible: tools.inTrash
                Layout.preferredHeight: 32; Layout.preferredWidth: restText.implicitWidth + 24; radius: 10
                color: win.chip
                Text { id: restText; anchors.centerIn: parent; text: "Ripristina"; font.pixelSize: 13; color: win.accent }
                MouseArea { anchors.fill: parent; onClicked: win.restoreNote(win.cur) }
            }
            Rectangle {
                Layout.preferredHeight: 32; Layout.preferredWidth: tools.inTrash ? delText.implicitWidth + 24 : 36; radius: 10
                opacity: win.cur !== "" ? 1 : 0.4
                color: delArea.containsMouse ? Qt.rgba(win.red.r, win.red.g, win.red.b, 0.2) : win.chip
                Behavior on color { ColorAnimation { duration: 140 } }
                scale: delArea.pressed ? 0.92 : 1
                Behavior on scale { NumberAnimation { duration: 90 } }
                Text { id: delText; visible: tools.inTrash; anchors.centerIn: parent; text: "Elimina per sempre"; font.pixelSize: 13; color: win.red }
                LineIcon { visible: !tools.inTrash; anchors.centerIn: parent; kind: "trash"; tone: delArea.containsMouse ? win.red : win.ink }
                MouseArea { id: delArea; anchors.fill: parent; hoverEnabled: true; enabled: win.cur !== ""; onClicked: win.deleteNote(win.cur) }
            }
        }

        Item {
            id: editorWrap
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: tools.bottom; anchors.bottom: parent.bottom
            anchors.topMargin: 6
            transform: Translate { id: edT }
            ParallelAnimation {
                id: editorFade
                NumberAnimation { target: editorWrap; property: "opacity"; from: 0; to: 1; duration: 240 }
                NumberAnimation { target: edT; property: "y"; from: 10; to: 0; duration: 300; easing.type: Easing.OutCubic }
            }
            Text {
                id: dateLine
                anchors.horizontalCenter: parent.horizontalCenter
                visible: win.cur !== ""
                text: { win.rev; var n = win.note(win.cur); return n ? new Date(n.modified).toLocaleString(win.itLocale, "d MMMM yyyy, HH:mm") : ""; }
                font.pixelSize: 12; color: win.ink2
            }
            Text {
                visible: win.cur === ""
                anchors.centerIn: parent
                text: "Nessuna nota selezionata"; font.pixelSize: 15; color: win.ink2
            }
            Flickable {
                id: flick
                visible: win.cur !== ""
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: dateLine.bottom; anchors.bottom: parent.bottom
                anchors.leftMargin: 36; anchors.rightMargin: 30; anchors.topMargin: 12
                contentHeight: editor.implicitHeight + 40
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                function ensureVisible(r) {
                    if (contentY >= r.y) contentY = r.y;
                    else if (contentY + height <= r.y + r.height) contentY = r.y + r.height - height + 20;
                }
                TextEdit {
                    id: editor
                    width: flick.width
                    textFormat: TextEdit.RichText
                    wrapMode: TextEdit.Wrap
                    font.pixelSize: 15
                    color: win.ink
                    selectionColor: Qt.rgba(win.accent.r, win.accent.g, win.accent.b, 0.35)
                    selectedTextColor: win.ink
                    selectByMouse: true
                    persistentSelection: true
                    onTextChanged: win.edited()
                    onCursorRectangleChanged: flick.ensureVisible(cursorRectangle)
                    Keys.onReturnPressed: (e) => {
                        var p = store.continueList(editor.textDocument, editor.cursorPosition);
                        if (p >= 0) { editor.cursorPosition = p; win.edited(); e.accepted = true; }
                        else e.accepted = false;
                    }
                    // clic sul quadratino di una lista di controllo
                    TapHandler {
                        onTapped: (pt) => {
                            if (editor.readOnly) return;
                            var pos = editor.positionAt(pt.position.x, pt.position.y);
                            if (store.toggleCheck(editor.textDocument, pos)) win.edited();
                        }
                    }
                    Text {
                        visible: editor.length === 0 && !win.loading
                        text: "Scrivi qualcosa…"; font.pixelSize: 15; color: win.ink2
                    }
                }
            }
        }
    }

    // ================================================================ menu "Aa"
    MouseArea { anchors.fill: parent; visible: styleMenu.visible || win.menuFor !== ""; onClicked: { styleMenu.visible = false; win.menuFor = ""; } }
    Rectangle {
        id: styleMenu
        visible: false
        width: 190; height: smCol.implicitHeight + 12
        radius: 14; color: win.card; border.width: 1; border.color: win.line
        z: 10
        scale: visible ? 1 : 0.9
        transformOrigin: Item.TopLeft
        Behavior on scale { SpringAnimation { spring: 4; damping: 0.35; epsilon: 0.004 } }
        ColumnLayout {
            id: smCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 6
            spacing: 0
            Repeater {
                model: [["title", "Titolo", 20, Font.Bold], ["heading", "Intestazione", 16, Font.DemiBold], ["body", "Testo", 14, Font.Normal],
                        ["underline", "Sottolineato", 14, Font.Normal], ["strike", "Barrato", 14, Font.Normal]]
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: modelData[2] + 18; radius: 8
                    color: smArea.containsMouse ? win.chip : "transparent"
                    Text {
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        text: modelData[1]; font.pixelSize: modelData[2]; font.weight: modelData[3]; color: win.ink
                        font.underline: modelData[0] === "underline"; font.strikeout: modelData[0] === "strike"
                    }
                    MouseArea { id: smArea; anchors.fill: parent; hoverEnabled: true; onClicked: { styleMenu.visible = false; win.fmt(modelData[0]); } }
                }
            }
        }
    }

    // ================================================================ menu di una cartella
    Rectangle {
        id: folderMenu
        visible: win.menuFor !== ""
        width: 190; height: fmCol.implicitHeight + 12
        radius: 14; color: win.card; border.width: 1; border.color: win.line
        z: 10
        scale: visible ? 1 : 0.9
        Behavior on scale { SpringAnimation { spring: 4; damping: 0.35; epsilon: 0.004 } }
        ColumnLayout {
            id: fmCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 6
            spacing: 0
            Repeater {
                model: [["rename", "Rinomina"], ["delete", "Elimina cartella"]]
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 8
                    color: fmArea.containsMouse ? win.chip : "transparent"
                    Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; font.pixelSize: 13; color: modelData[0] === "delete" ? win.red : win.ink }
                    MouseArea {
                        id: fmArea; anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            var id = win.menuFor; win.menuFor = "";
                            if (modelData[0] === "rename") win.renamingFolder = id; else win.deleteFolder(id);
                        }
                    }
                }
            }
        }
    }
}
