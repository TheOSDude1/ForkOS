/*
 * Promemoria ForkOS (GPL-3.0-or-later).
 * Anteprima approvata: docs/mockups/forkos-note-promemoria-stato.html
 * Dati: store (forkos-promemoria), gli stessi del widget sul desktop.
 */
import QtQuick
import QtQuick.Window
import QtQuick.Layouts

Window {
    id: win
    title: "Promemoria"
    visible: true
    width: 920; height: 620
    minimumWidth: 660; minimumHeight: 440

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
    readonly property color orange: "#f59e0b"
    // finestra trasparente con lo sfondo sfocato (vedi python/forkos_vetro.py)
    readonly property real glassK: typeof glass !== "undefined" ? glass : 1
    color: glassK < 1 ? "transparent" : bg
    // trasparente è solo la colonna a sinistra, come su macOS: il resto è pieno
    Rectangle { z: -1; x: sidebar.width; width: win.width - x; height: win.height; color: win.bg }
    readonly property var swatches: ["#2563EB", "#22c55e", "#a855f7", "#ef4444", "#f59e0b", "#14b8a6", "#ec4899", "#64748b"]
    readonly property var itLocale: Qt.locale("it_IT")

    // ---------- dati ----------
    property var db: ({ lists: [], items: [] })
    property int rev: 0                    // aumenta a ogni modifica: ricalcola conteggi e viste
    property string view: "today"          // today | scheduled | all | flagged | id di una lista
    property string search: ""
    property bool showDone: false
    property string editingId: ""          // promemoria appena creato: il testo prende il fuoco
    property string detailsId: ""          // promemoria aperto nei dettagli

    Component.onCompleted: { db = JSON.parse(store.load()); rev++; rebuild(); }
    Connections {
        target: store
        function onChangedOutside(s) { win.db = JSON.parse(s); win.rev++; win.rebuild(); }
    }
    function commit() { store.save(JSON.stringify(db)); rev++; rebuild(); }

    function today() { var d = new Date(); return Qt.formatDate(d, "yyyy-MM-dd"); }
    function addDays(n) { var d = new Date(); d.setDate(d.getDate() + n); return Qt.formatDate(d, "yyyy-MM-dd"); }
    function listOf(id) { for (var i = 0; i < db.lists.length; i++) if (db.lists[i].id === id) return db.lists[i]; return null; }
    function item(id) { for (var i = 0; i < db.items.length; i++) if (db.items[i].id === id) return db.items[i]; return null; }
    function isSmart(v) { return ["today", "scheduled", "all", "flagged", "search"].indexOf(v) >= 0; }

    function itemsFor(v) {
        var t = today(), out = [];
        var q = search.trim().toLowerCase();
        for (var i = 0; i < db.items.length; i++) {
            var it = db.items[i];
            if (q !== "") {
                if ((it.text + " " + (it.note || "")).toLowerCase().indexOf(q) >= 0) out.push(it);
                continue;
            }
            if (v === "today") { if (!it.done && it.due !== "" && it.due <= t) out.push(it); }
            else if (v === "scheduled") { if (!it.done && it.due !== "") out.push(it); }
            else if (v === "all") { if (!it.done) out.push(it); }
            else if (v === "flagged") { if (!it.done && it.flagged) out.push(it); }
            else if (it.list === v && (!it.done || showDone || it.id === justDone)) out.push(it);
        }
        if (v === "today" || v === "scheduled")
            out.sort((a, b) => (a.due + (a.time || "99")).localeCompare(b.due + (b.time || "99")));
        else
            out.sort((a, b) => (a.done - b.done) || 0);
        return out;
    }
    function count(v) { rev; return itemsFor(v).filter(it => !it.done).length; }

    // ---------- elenco mostrato (aggiornato a differenze, così le animazioni funzionano) ----------
    ListModel { id: rows }
    property string justDone: ""           // resta visibile un attimo dopo la spunta
    function rowData(it) {
        var l = listOf(it.list);
        return { rid: it.id, text: it.text, note: it.note || "", due: it.due || "", time: it.time || "",
                 flagged: !!it.flagged, done: !!it.done, listName: l ? l.name : "", listColor: l ? l.color : accent };
    }
    function rebuild() {
        var v = search.trim() !== "" ? "search" : view;
        var target = itemsFor(v);
        if (justDone !== "" && !target.some(t => t.id === justDone)) {
            var jd = item(justDone);
            if (jd) target.push(jd);
        }
        var ids = target.map(t => t.id);
        for (var r = rows.count - 1; r >= 0; r--) if (ids.indexOf(rows.get(r).rid) < 0) rows.remove(r);
        for (var i = 0; i < target.length; i++) {
            var d = rowData(target[i]);
            if (i < rows.count && rows.get(i).rid === d.rid) { rows.set(i, d); continue; }
            var j = -1;
            for (var k = i + 1; k < rows.count; k++) if (rows.get(k).rid === d.rid) { j = k; break; }
            if (j >= 0) { rows.move(j, i, 1); rows.set(i, d); }
            else rows.insert(i, d);
        }
    }
    onViewChanged: { rows.clear(); justDone = ""; rebuild(); listFade.restart(); }
    onSearchChanged: { rows.clear(); rebuild(); }
    onShowDoneChanged: rebuild()

    // ---------- azioni ----------
    function setField(id, key, value) {
        var it = item(id);
        if (!it) return;
        it[key] = value;
        if (key === "due" || key === "time") it.notified = false;
        commit();
    }
    function toggleDone(id) {
        var it = item(id);
        if (!it) return;
        it.done = !it.done;
        it.doneAt = it.done ? new Date().toISOString() : "";
        justDone = it.done ? id : "";
        commit();
        if (it.done) hideDone.restart();
    }
    Timer { id: hideDone; interval: 900; onTriggered: { win.justDone = ""; win.rebuild(); } }
    function addItem() {
        var lid = isSmart(view) ? (db.lists.length ? db.lists[0].id : "principale") : view;
        var it = { id: store.newId(), list: lid, text: "", note: "", due: (view === "today" || view === "scheduled") ? today() : "",
                   time: "", flagged: view === "flagged", done: false, doneAt: "",
                   created: new Date().toISOString(), notified: false };
        db.items.push(it);
        editingId = it.id;
        if (search !== "") search = "";
        commit();
    }
    function removeItem(id) {
        db.items = db.items.filter(it => it.id !== id);
        if (detailsId === id) detailsId = "";
        commit();
    }
    function finishEdit(id, text) {
        if (editingId === id) editingId = "";
        if (text.trim() === "") { removeItem(id); return; }
        if (item(id) && item(id).text !== text) setField(id, "text", text);
    }
    function addList() {
        var used = db.lists.map(l => l.color);
        var color = swatches.find(c => used.indexOf(c) < 0) || swatches[db.lists.length % swatches.length];
        var l = { id: store.newId(), name: "Nuova lista", color: color };
        db.lists.push(l);
        commit();
        view = l.id;
        renamingList = l.id;
    }
    property string renamingList: ""
    function renameList(id, name) {
        renamingList = "";
        var l = listOf(id);
        if (l && name.trim() !== "") { l.name = name.trim(); commit(); }
    }
    function deleteList(id) {
        if (db.lists.length <= 1) return;
        db.lists = db.lists.filter(l => l.id !== id);
        db.items = db.items.filter(it => it.list !== id);
        if (view === id) view = "today";
        commit();
    }
    function setListColor(id, c) { var l = listOf(id); if (l) { l.color = c; commit(); } }

    function dueText(due, time) {
        if (!due) return "";
        var t = today();
        var d = new Date(due + "T00:00:00");
        var s = due === t ? "Oggi" : due === addDays(1) ? "Domani" : due === addDays(-1) ? "Ieri"
              : d.toLocaleDateString(itLocale, "ddd d MMM");
        return time ? s + ", " + time : s;
    }

    readonly property var titles: ({ today: "Oggi", scheduled: "Programmati", all: "Tutti", flagged: "Contrassegnati", search: "Risultati" })
    readonly property color viewColor: {
        rev;
        if (search.trim() !== "") return ink;
        if (view === "today") return "#2563EB";
        if (view === "scheduled") return red;
        if (view === "all") return dark ? "#cbd5e1" : "#334155";
        if (view === "flagged") return orange;
        var l = listOf(view);
        return l ? l.color : accent;
    }

    Shortcut { sequence: "Ctrl+N"; onActivated: win.addItem() }
    Shortcut { sequence: "Ctrl+F"; onActivated: searchInput.forceActiveFocus() }
    Shortcut { sequence: "Escape"; onActivated: { win.detailsId = ""; win.menuFor = ""; } }

    // ================================================================ barra laterale
    Rectangle {
        id: sidebar
        width: 280
        anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: parent.left
        color: win.glassK < 1 ? Qt.rgba(win.side.r, win.side.g, win.side.b, win.glassK) : win.side
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: win.line }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            // ricerca
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                radius: 12
                color: win.dark ? Qt.rgba(1, 1, 1, 0.06) : "#e4e8ef"
                Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "⌕"; color: win.ink2; font.pixelSize: 15 }
                TextInput {
                    id: searchInput
                    anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: 32; anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: 13; color: win.ink
                    selectByMouse: true
                    onTextChanged: win.search = text
                    Text { visible: !parent.text; text: "Cerca"; color: win.ink2; font: parent.font }
                }
            }

            // le quattro schede
            GridLayout {
                Layout.fillWidth: true
                columns: 2; columnSpacing: 8; rowSpacing: 8
                Repeater {
                    model: [["today", "Oggi", "#2563EB", "◷"], ["scheduled", "Programmati", "#ef4444", "▦"],
                            ["all", "Tutti", "#334155", "≡"], ["flagged", "Contrassegnati", "#f59e0b", "⚑"]]
                    Rectangle {
                        id: tile
                        readonly property bool on: win.view === modelData[0] && win.search === ""
                        Layout.fillWidth: true
                        Layout.preferredWidth: 10
                        Layout.preferredHeight: 70
                        radius: 16
                        color: on ? modelData[2] : win.dark ? win.card : win.chip
                        Behavior on color { ColorAnimation { duration: 180 } }
                        border.width: win.dark || on ? 0 : 1
                        border.color: win.line
                        scale: tileArea.pressed ? 0.95 : 1
                        Behavior on scale { SpringAnimation { spring: 4; damping: 0.3; epsilon: 0.004 } }
                        Rectangle {
                            x: 10; y: 10; width: 28; height: 28; radius: 14
                            color: tile.on ? "white" : modelData[2]
                            Text { anchors.centerIn: parent; text: modelData[3]; font.pixelSize: 14; color: tile.on ? modelData[2] : "white" }
                        }
                        // numero che conta su e giù
                        Text {
                            id: num
                            property int target: win.count(modelData[0])
                            property real shown: target
                            Behavior on shown { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
                            onTargetChanged: shown = target
                            anchors.right: parent.right; anchors.rightMargin: 12; y: 8
                            text: Math.round(shown)
                            font.pixelSize: 22; font.weight: Font.Bold
                            color: tile.on ? "white" : win.ink
                        }
                        Text {
                            x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 9
                            text: modelData[1]; font.pixelSize: 12; font.weight: Font.DemiBold
                            color: tile.on ? "white" : win.ink2
                        }
                        MouseArea { id: tileArea; anchors.fill: parent; onClicked: { searchInput.text = ""; win.view = modelData[0]; } }
                    }
                }
            }

            Text { text: "Le mie liste"; font.pixelSize: 12; font.weight: Font.DemiBold; color: win.ink2; Layout.topMargin: 6; Layout.leftMargin: 6 }

            ListView {
                id: lists
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: { win.rev; return win.db.lists; }
                currentIndex: { var v = win.view; for (var i = 0; i < win.db.lists.length; i++) if (win.db.lists[i].id === v) return i; return -1; }
                highlightFollowsCurrentItem: false
                // pillola che scorre sotto la lista scelta
                highlight: Rectangle {
                    visible: lists.currentIndex >= 0 && win.search === ""
                    width: lists.width; height: 36; radius: 12
                    color: win.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06)
                    y: lists.currentItem ? lists.currentItem.y : 0
                    Behavior on y { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
                }
                delegate: Item {
                    width: lists.width; height: 36
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 10
                        spacing: 10
                        Rectangle {
                            Layout.preferredWidth: 24; Layout.preferredHeight: 24; radius: 12; color: modelData.color
                            Text { anchors.centerIn: parent; text: "≡"; color: "white"; font.pixelSize: 12 }
                        }
                        Text {
                            visible: win.renamingList !== modelData.id
                            Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight
                            font.pixelSize: 13; color: win.ink
                        }
                        TextInput {
                            id: rename
                            visible: win.renamingList === modelData.id
                            Layout.fillWidth: true
                            text: modelData.name; font.pixelSize: 13; color: win.ink; selectByMouse: true
                            onVisibleChanged: if (visible) { forceActiveFocus(); selectAll(); }
                            onEditingFinished: if (visible) win.renameList(modelData.id, text)
                        }
                        Text { text: win.count(modelData.id); font.pixelSize: 12; color: win.ink2 }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: win.renamingList !== modelData.id
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (m) => {
                            searchInput.text = "";
                            win.view = modelData.id;
                            if (m.button === Qt.RightButton) { win.menuFor = modelData.id; var p = mapToItem(win.contentItem, m.x, m.y); listMenu.x = p.x + 6; listMenu.y = Math.min(p.y + 6, win.height - listMenu.height - 10); }
                        }
                        onDoubleClicked: win.renamingList = modelData.id
                    }
                }
            }
            Text {
                text: "＋ Aggiungi lista"; color: win.accent; font.pixelSize: 13; Layout.leftMargin: 8
                MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: win.addList() }
            }
        }
    }

    // ================================================================ elenco dei promemoria
    Item {
        id: main
        anchors.left: sidebar.right; anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom

        ColumnLayout {
            id: mainCol
            anchors.fill: parent
            anchors.leftMargin: 30; anchors.rightMargin: 26; anchors.topMargin: 20; anchors.bottomMargin: 14
            spacing: 6
            // l'elenco compare scorrendo un po' quando si cambia lista
            transform: Translate { id: fadeT }
            NumberAnimation { id: listFadeA; target: mainCol; property: "opacity"; from: 0.2; to: 1; duration: 260 }
            NumberAnimation { id: listFadeB; target: fadeT; property: "y"; from: 10; to: 0; duration: 320; easing.type: Easing.OutCubic }
            function fade() { listFadeA.restart(); listFadeB.restart(); }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: win.search.trim() !== "" ? win.titles.search
                        : win.isSmart(win.view) ? win.titles[win.view] : (win.listOf(win.view) ? win.listOf(win.view).name : "")
                    font.pixelSize: 28; font.weight: Font.Bold; color: win.viewColor
                    elide: Text.ElideRight
                    Behavior on color { ColorAnimation { duration: 200 } }
                }
                Text {
                    visible: !win.isSmart(win.view) && win.search === ""
                    text: win.showDone ? "Nascondi completati" : "Mostra completati"
                    font.pixelSize: 12; color: win.accent
                    MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: win.showDone = !win.showDone }
                }
            }
            Text {
                visible: rows.count === 0
                Layout.topMargin: 30; Layout.alignment: Qt.AlignHCenter
                text: win.search !== "" ? "Nessun risultato" : "Nessun promemoria"
                font.pixelSize: 15; color: win.ink2
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: rows.count > 0
                Layout.preferredHeight: rows.count > 0 ? -1 : 0
                clip: true
                model: rows
                spacing: 0
                boundsBehavior: Flickable.StopAtBounds
                add: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220 }
                        NumberAnimation { property: "scale"; from: 0.9; to: 1; duration: 340; easing.type: Easing.OutBack; easing.overshoot: 2 }
                    }
                }
                remove: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; to: 0; duration: 260 }
                        NumberAnimation { property: "x"; to: 80; duration: 300; easing.type: Easing.InCubic }
                    }
                }
                displaced: Transition { SpringAnimation { property: "y"; spring: 4; damping: 0.34; epsilon: 0.3 } }
                move: Transition { SpringAnimation { property: "y"; spring: 4; damping: 0.34; epsilon: 0.3 } }

                delegate: Item {
                    id: row
                    width: list.width
                    height: rowCol.implicitHeight + 18
                    readonly property bool hovered: rowHover.hovered
                    HoverHandler { id: rowHover }
                    Rectangle { anchors.bottom: parent.bottom; x: 34; width: parent.width - 34; height: 1; color: win.line }

                    // cerchio: si riempie con un "pop"
                    Rectangle {
                        id: circle
                        x: 2; y: 11
                        width: 22; height: 22; radius: 11
                        color: model.done ? model.listColor : "transparent"
                        border.width: 2
                        border.color: model.done ? model.listColor : (win.dark ? "#4b5263" : "#c3c8d2")
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Text { anchors.centerIn: parent; text: "✓"; color: "white"; font.pixelSize: 12; font.weight: Font.Bold; visible: model.done }
                        SequentialAnimation {
                            id: pop
                            NumberAnimation { target: circle; property: "scale"; to: 1.35; duration: 120; easing.type: Easing.OutCubic }
                            NumberAnimation { target: circle; property: "scale"; to: 1; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 3 }
                        }
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: { pop.restart(); win.toggleDone(model.rid); } }
                    }

                    ColumnLayout {
                        id: rowCol
                        x: 36; y: 10
                        width: row.width - 36 - 70
                        spacing: 2
                        TextInput {
                            id: txt
                            Layout.fillWidth: true
                            text: model.text
                            font.pixelSize: 14
                            color: model.done ? win.ink2 : win.ink
                            font.strikeout: model.done
                            selectByMouse: true
                            wrapMode: TextInput.Wrap
                            // il fuoco arriva dopo che la lista ha finito di sistemare le righe:
                            // dato subito, la lista se lo riprendeva e il promemoria nuovo
                            // (ancora vuoto) veniva cancellato
                            Component.onCompleted: if (win.editingId === model.rid) focusLater.start()
                            Timer { id: focusLater; interval: 60; onTriggered: { txt.forceActiveFocus(); txt.gotFocus = true; } }
                            property bool gotFocus: false
                            onEditingFinished: if (win.editingId !== model.rid || gotFocus) win.finishEdit(model.rid, text)
                            Keys.onReturnPressed: { focus = false; }
                            Text { visible: !parent.text && parent.activeFocus; text: "Nuovo promemoria"; color: win.ink2; font: parent.font }
                        }
                        Text {
                            visible: text !== ""
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            font.pixelSize: 12
                            textFormat: Text.StyledText
                            readonly property bool late: model.due !== "" && !model.done &&
                                                         (model.due < win.today() || (model.due === win.today() && model.time !== "" && model.time < Qt.formatTime(new Date(), "HH:mm")))
                            color: late ? win.red : win.ink2
                            text: {
                                var parts = [];
                                var due = model.due || "", note = model.note || "";
                                if (due !== "") parts.push(win.dueText(due, model.time || ""));
                                if ((win.isSmart(win.view) || win.search !== "") && model.listName) parts.push(model.listName);
                                if (note !== "") parts.push(note.split("\n")[0]);
                                return parts.join(" · ");
                            }
                        }
                    }
                    Text {
                        visible: model.flagged
                        anchors.right: parent.right; anchors.rightMargin: 38; y: 12
                        text: "⚑"; color: win.orange; font.pixelSize: 15
                    }
                    // dettagli
                    Rectangle {
                        anchors.right: parent.right; anchors.rightMargin: 4; y: 9
                        width: 26; height: 26; radius: 13
                        color: infoArea.containsMouse ? win.chip : "transparent"
                        opacity: row.hovered || win.detailsId === model.rid ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                        Text { anchors.centerIn: parent; text: "ⓘ"; color: win.accent; font.pixelSize: 16 }
                        MouseArea { id: infoArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.detailsId = model.rid }
                    }
                }
            }
            Item { Layout.fillHeight: rows.count === 0 }

            // nuovo promemoria
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                radius: 12
                color: newArea.containsMouse ? win.chip : "transparent"
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 4
                    spacing: 10
                    Rectangle {
                        id: plus
                        Layout.preferredWidth: 22; Layout.preferredHeight: 22; radius: 11; color: win.viewColor
                        Text { anchors.centerIn: parent; text: "+"; color: "white"; font.pixelSize: 15; font.weight: Font.Bold }
                        SequentialAnimation {
                            id: plusPop
                            NumberAnimation { target: plus; property: "scale"; to: 1.3; duration: 110 }
                            NumberAnimation { target: plus; property: "scale"; to: 1; duration: 360; easing.type: Easing.OutBack; easing.overshoot: 3 }
                        }
                    }
                    Text { text: "Nuovo promemoria"; font.pixelSize: 14; color: win.viewColor; Layout.fillWidth: true }
                }
                MouseArea { id: newArea; anchors.fill: parent; hoverEnabled: true; onClicked: { plusPop.restart(); win.addItem(); } }
            }
        }
    }
    function listFadeRestart() { mainCol.fade(); }
    Timer { id: listFade; interval: 1; onTriggered: mainCol.fade() }

    // ================================================================ menu di una lista (tasto destro)
    property string menuFor: ""
    MouseArea { anchors.fill: parent; visible: win.menuFor !== ""; onClicked: win.menuFor = "" }
    Rectangle {
        id: listMenu
        visible: win.menuFor !== ""
        width: 200; height: menuCol.implicitHeight + 12
        radius: 14
        color: win.card
        border.width: 1; border.color: win.line
        z: 10
        scale: visible ? 1 : 0.9
        Behavior on scale { SpringAnimation { spring: 4; damping: 0.35; epsilon: 0.004 } }
        ColumnLayout {
            id: menuCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 6
            spacing: 0
            Repeater {
                model: [["rename", "Rinomina"], ["delete", "Elimina lista"]]
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 8
                    visible: modelData[0] !== "delete" || (win.rev >= 0 && win.db.lists.length > 1)
                    color: mArea.containsMouse ? win.chip : "transparent"
                    Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; font.pixelSize: 13; color: modelData[0] === "delete" ? win.red : win.ink }
                    MouseArea {
                        id: mArea; anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            var id = win.menuFor; win.menuFor = "";
                            if (modelData[0] === "rename") win.renamingList = id; else win.deleteList(id);
                        }
                    }
                }
            }
            Flow {
                Layout.fillWidth: true; Layout.margins: 8
                spacing: 6
                Repeater {
                    model: win.swatches
                    Rectangle {
                        width: 18; height: 18; radius: 9; color: modelData
                        border.width: win.listOf(win.menuFor) && win.listOf(win.menuFor).color === modelData ? 2 : 0
                        border.color: win.ink
                        MouseArea { anchors.fill: parent; onClicked: { win.setListColor(win.menuFor, modelData); win.menuFor = ""; } }
                    }
                }
            }
        }
    }

    // ================================================================ dettagli di un promemoria
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, win.detailsId !== "" ? 0.25 : 0)
        visible: color.a > 0.001
        Behavior on color { ColorAnimation { duration: 180 } }
        MouseArea { anchors.fill: parent; onClicked: win.detailsId = "" }
    }
    Rectangle {
        id: sheet
        readonly property var it: { win.rev; return win.detailsId !== "" ? win.item(win.detailsId) : null; }
        width: 380
        height: sheetCol.implicitHeight + 36
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.detailsId !== "" ? (parent.height - height) / 2 : parent.height + 20
        Behavior on y { SpringAnimation { spring: 3.2; damping: 0.3; epsilon: 0.3 } }
        radius: 22
        color: win.card
        border.width: 1; border.color: win.line
        visible: y < win.height
        MouseArea { anchors.fill: parent }        // i clic non chiudono la scheda

        ColumnLayout {
            id: sheetCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 18
            spacing: 10
            TextInput {
                id: dText
                Layout.fillWidth: true
                text: sheet.it ? sheet.it.text : ""
                font.pixelSize: 17; font.weight: Font.DemiBold; color: win.ink
                selectByMouse: true; wrapMode: TextInput.Wrap
                onEditingFinished: if (sheet.it && text.trim() !== "") win.setField(sheet.it.id, "text", text)
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 70; radius: 12
                color: win.dark ? Qt.rgba(1, 1, 1, 0.05) : "#f3f5f9"
                TextEdit {
                    id: dNote
                    anchors.fill: parent; anchors.margins: 10
                    text: sheet.it ? sheet.it.note || "" : ""
                    font.pixelSize: 13; color: win.ink; wrapMode: TextEdit.Wrap; selectByMouse: true
                    onActiveFocusChanged: if (!activeFocus && sheet.it && text !== (sheet.it.note || "")) win.setField(sheet.it.id, "note", text)
                    Text { visible: !parent.text; text: "Note"; color: win.ink2; font: parent.font }
                }
            }
            Text { text: "Data"; font.pixelSize: 12; font.weight: Font.DemiBold; color: win.ink2 }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [["", "Nessuna"], [win.today(), "Oggi"], [win.addDays(1), "Domani"], [win.addDays(7), "Tra una settimana"]]
                    Rectangle {
                        readonly property bool on: sheet.it && (sheet.it.due || "") === modelData[0]
                        width: chipText.implicitWidth + 22; height: 28; radius: 14
                        color: on ? win.accent : win.chip
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text { id: chipText; anchors.centerIn: parent; text: modelData[1]; font.pixelSize: 12; color: parent.on ? "white" : win.ink }
                        MouseArea { anchors.fill: parent; onClicked: { win.setField(sheet.it.id, "due", modelData[0]); if (modelData[0] === "") win.setField(sheet.it.id, "time", ""); } }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { text: "Altra data"; font.pixelSize: 12; color: win.ink2 }
                Rectangle {
                    Layout.preferredWidth: 110; Layout.preferredHeight: 28; radius: 10
                    color: win.dark ? Qt.rgba(1, 1, 1, 0.06) : "#f3f5f9"
                    TextInput {
                        id: dDate
                        anchors.fill: parent; anchors.leftMargin: 10; verticalAlignment: TextInput.AlignVCenter
                        font.pixelSize: 12; color: win.ink
                        inputMask: "99/99/9999;_"
                        text: sheet.it && sheet.it.due ? sheet.it.due.split("-").reverse().join("/") : ""
                        onEditingFinished: {
                            var p = text.split("/");
                            if (p.length === 3 && p[2].indexOf("_") < 0) {
                                var iso = p[2] + "-" + p[1] + "-" + p[0];
                                if (!isNaN(new Date(iso + "T00:00:00"))) win.setField(sheet.it.id, "due", iso);
                            }
                        }
                    }
                }
                Text { text: "Ora"; font.pixelSize: 12; color: win.ink2; Layout.leftMargin: 8 }
                Rectangle {
                    Layout.preferredWidth: 70; Layout.preferredHeight: 28; radius: 10
                    color: win.dark ? Qt.rgba(1, 1, 1, 0.06) : "#f3f5f9"
                    opacity: sheet.it && sheet.it.due ? 1 : 0.4
                    TextInput {
                        anchors.fill: parent; anchors.leftMargin: 10; verticalAlignment: TextInput.AlignVCenter
                        enabled: sheet.it && sheet.it.due !== ""
                        font.pixelSize: 12; color: win.ink
                        inputMask: "99:99;_"
                        text: sheet.it ? sheet.it.time || "" : ""
                        onEditingFinished: {
                            var t = text.replace(/_/g, "");
                            if (t === ":") { win.setField(sheet.it.id, "time", ""); return; }
                            var m = t.match(/^(\d{1,2}):(\d{2})$/);
                            if (m && +m[1] < 24 && +m[2] < 60) win.setField(sheet.it.id, "time", (m[1].length === 1 ? "0" : "") + m[1] + ":" + m[2]);
                        }
                    }
                }
                Item { Layout.fillWidth: true }
            }
            Text { text: "Lista"; font.pixelSize: 12; font.weight: Font.DemiBold; color: win.ink2 }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: { win.rev; return win.db.lists; }
                    Rectangle {
                        readonly property bool on: sheet.it && sheet.it.list === modelData.id
                        width: lText.implicitWidth + 34; height: 28; radius: 14
                        color: on ? modelData.color : win.chip
                        Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; color: parent.on ? "white" : modelData.color }
                        Text { id: lText; x: 26; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; font.pixelSize: 12; color: parent.on ? "white" : win.ink }
                        MouseArea { anchors.fill: parent; onClicked: win.setField(sheet.it.id, "list", modelData.id) }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true; Layout.topMargin: 6
                spacing: 8
                Rectangle {
                    readonly property bool on: sheet.it && sheet.it.flagged
                    Layout.preferredWidth: flagText.implicitWidth + 24; Layout.preferredHeight: 32; radius: 16
                    color: on ? win.orange : win.chip
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text { id: flagText; anchors.centerIn: parent; text: "⚑ Contrassegna"; font.pixelSize: 12; color: parent.on ? "white" : win.ink }
                    MouseArea { anchors.fill: parent; onClicked: win.setField(sheet.it.id, "flagged", !sheet.it.flagged) }
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    Layout.preferredWidth: delText.implicitWidth + 24; Layout.preferredHeight: 32; radius: 16
                    color: win.chip
                    Text { id: delText; anchors.centerIn: parent; text: "Elimina"; font.pixelSize: 12; color: win.red }
                    MouseArea { anchors.fill: parent; onClicked: win.removeItem(sheet.it.id) }
                }
                Rectangle {
                    Layout.preferredWidth: okText.implicitWidth + 28; Layout.preferredHeight: 32; radius: 16
                    color: win.accent
                    Text { id: okText; anchors.centerIn: parent; text: "Fine"; font.pixelSize: 12; font.weight: Font.DemiBold; color: "white" }
                    MouseArea { anchors.fill: parent; onClicked: { dText.focus = false; dNote.focus = false; dDate.focus = false; win.detailsId = ""; } }
                }
            }
        }
    }
}
