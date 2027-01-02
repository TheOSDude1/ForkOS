// Barra e dock (o barra delle applicazioni): si trascina per riordinare, si
// porta fuori (o "−") per togliere, dalla galleria si aggiunge.
import QtQuick
import QtQuick.Controls.Basic as QQC2

Item {
    id: root
    required property var ed
    readonly property var st: ed.st
    readonly property bool mac: st.mode !== "windows"
    property string dockPos: st.dockPos
    property bool trash: st.trash
    property string winAlign: st.winAlign
    property bool appmenu: st.bar.indexOf("appmenu") >= 0
    readonly property bool vertical: mac && dockPos !== "bottom"
    property int version: 0
    readonly property var names: ({ stato: ["App in background", "up"], devices: ["Dischi collegati", "usb"], notifications: ["Notifiche", "bell"],
        control: ["Centro di controllo", "ctl"], network: ["Wi-Fi", "wifi"], battery: ["Batteria", "batt"], weather: ["Meteo", "sun"],
        calendar: ["Orologio", "clock"], island: ["Fork Island", "island"], appmenu: ["Menu dell'app", "list"] })
    readonly property var allItems: (mac ? ["appmenu"] : []).concat(["stato", "devices", "notifications", "control", "network", "battery", "weather", "calendar", "island"])

    ListModel { id: barM }
    ListModel { id: dockM }
    function appInfo(id) {
        for (var i = 0; i < st.apps.length; i++) if (st.apps[i].id === id) return st.apps[i];
        return { id: id, name: id.replace(/\.desktop$/, "").split(".").pop(), icon: id.replace(/\.desktop$/, "") };
    }
    Component.onCompleted: {
        var b = mac ? st.bar : st.winbar;
        for (var i = 0; i < b.length; i++) if (b[i] !== "appmenu") barM.append({ key: b[i], out: false });
        for (var j = 0; j < st.launchers.length; j++) dockM.append({ key: st.launchers[j], out: false });
    }
    function keys(m) { var o = []; for (var i = 0; i < m.count; i++) if (!m.get(i).out) o.push(m.get(i).key); return o; }
    function find(m, k) { for (var i = 0; i < m.count; i++) if (m.get(i).key === k) return i; return -1; }
    function result() {
        var r = { launchers: keys(dockM) };
        if (mac) { r.bar = (appmenu ? ["appmenu"] : []).concat(keys(barM)); r.dockPos = dockPos; r.trash = trash; }
        else { r.winbar = keys(barM); r.winAlign = winAlign; }
        var same = true;
        for (var k in r) if (JSON.stringify(r[k]) !== JSON.stringify(st[k])) same = false;
        return same ? null : ["set", JSON.stringify(r)];
    }

    // ---------- trascinamento ----------
    property string heldKey: ""
    property bool heldApp: false
    property point at: Qt.point(0, 0)
    readonly property bool dragging: heldKey !== ""
    function near(item, p) {
        var q = item.mapFromItem(root, p.x, p.y), m = 46;
        return q.x > -m && q.y > -m && q.x < item.width + m && q.y < item.height + m;
    }
    // il posto nella fila: quanti elementi stanno prima del puntatore
    function slotAt(rep, model, p, vert) {
        var n = 0;
        for (var i = 0; i < model.count; i++) {
            var it = rep.itemAt(i);
            if (!it || model.get(i).key === heldKey || model.get(i).out) continue;
            var c = it.parent.mapToItem(root, it.x + it.width / 2, it.y + it.height / 2);
            if ((vert ? c.y : c.x) < (vert ? p.y : p.x)) n = i + 1;
        }
        return n;
    }
    function dragTo(p) {
        at = p;
        var m = heldApp ? dockM : barM, area = heldApp ? dockBox : barBox, i = find(m, heldKey);
        if (near(area, p)) {
            if (i < 0) { m.append({ key: heldKey, out: false }); i = m.count - 1; }
            if (m.get(i).out) m.setProperty(i, "out", false);
            var n = slotAt(heldApp ? dockRep : barRep, m, p, heldApp && vertical);
            if (n > i) n--;
            if (n !== i) m.move(i, n, 1);
        } else if (i >= 0) m.setProperty(i, "out", true);
    }
    function dragEnd() {
        var m = heldApp ? dockM : barM, i = find(m, heldKey);
        heldKey = "";
        if (i >= 0 && m.get(i).out) Qt.callLater(() => { m.remove(i); version++; });
        version++;
    }
    function remove(m, k) { var i = find(m, k); if (i >= 0) m.remove(i); version++; }
    function add(app, k) {
        if (k === "appmenu") { appmenu = true; version++; return; }
        var m = app ? dockM : barM;
        if (find(m, k) < 0) m.append({ key: k, out: false });
        version++;
    }

    component Trascina: MouseArea {
        property string key
        property bool app
        property bool locked: false
        signal tapped()
        property point start
        preventStealing: true
        hoverEnabled: true
        cursorShape: locked ? Qt.ArrowCursor : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: (m) => start = Qt.point(m.x, m.y)
        onPositionChanged: (m) => {
            if (!pressed || locked) return;
            if (!root.dragging && Math.abs(m.x - start.x) + Math.abs(m.y - start.y) > 8) { root.heldApp = app; root.heldKey = key; }
            if (root.dragging) root.dragTo(mapToItem(root, m.x, m.y));
        }
        onReleased: root.dragging ? root.dragEnd() : tapped()
        onCanceled: if (root.dragging) root.dragEnd()
    }
    component AppIcona: Item {
        property string key
        readonly property var a: root.appInfo(key)
        property real size: 48
        width: size; height: size
        Image { anchors.fill: parent; source: "image://icona/" + parent.a.icon; sourceSize: Qt.size(width * 2, height * 2); fillMode: Image.PreserveAspectFit }
    }
    component Voce: Rectangle {       // elemento della barra
        property string key
        readonly property bool pill: key === "island"
        width: vr.implicitWidth + 22; height: 32; radius: pill ? 16 : 10
        color: pill ? root.st.islandColor : Qt.rgba(root.ed.ink.r, root.ed.ink.g, root.ed.ink.b, 0.10)
        border.width: pill ? 1.5 : 0; border.color: root.ed.accent
        Row {
            id: vr
            anchors.centerIn: parent; spacing: 7
            Tratto { visible: key !== "calendar"; kind: root.names[key][1]; size: 16; color: pill ? "white" : root.ed.ink; anchors.verticalCenter: parent.verticalCenter }
            Text {
                visible: ["calendar", "island", "weather", "appmenu"].indexOf(key) >= 0
                anchors.verticalCenter: parent.verticalCenter
                text: key === "calendar" ? new Date().toLocaleDateString(Qt.locale("it_IT"), "ddd d MMM") + "  " + Qt.formatTime(new Date(), "HH:mm")
                    : key === "weather" ? (root.st.preview.weather.temp !== undefined ? root.st.preview.weather.temp + "°" : "Meteo")
                    : key === "island" ? "Fork Island" : "File  Modifica  Vista"
                color: pill ? "white" : root.ed.ink; font.pixelSize: 13
            }
        }
    }

    // ---------- barra ----------
    Rectangle {
        id: barBox
        x: 0; width: parent.width; height: root.mac ? 48 : 64
        y: root.mac ? 0 : parent.height - height
        color: root.ed.glass
        Row {       // a sinistra: logo e menu dell'app
            visible: root.mac
            x: 14; anchors.verticalCenter: parent.verticalCenter; spacing: 12
            Image { width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter; source: "image://icona/forkos-symbolic"; sourceSize: Qt.size(40, 40) }
            Item {
                id: am
                visible: root.appmenu
                width: amv.width; height: 32
                Voce { id: amv; key: "appmenu" }
                Trema { item: am; angle: 0.8; running: root.appmenu && !root.ed.saving }
                Meno { x: -9; y: -8; onClicked: { root.appmenu = false; root.version++; } }
            }
        }
        Row {
            id: barRow
            anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            move: Transition { NumberAnimation { properties: "x"; duration: 200; easing.type: Easing.OutCubic } }
            Repeater {
                id: barRep
                model: barM
                Item {
                    id: bi
                    readonly property bool held: root.heldKey === model.key && !root.heldApp
                    width: model.out ? 0.1 : bv.width; height: 32
                    opacity: model.out ? 0 : held ? 0.3 : 1
                    Item {
                        id: bj
                        width: bv.width; height: 32
                        Voce { id: bv; key: model.key }
                        Trema { item: bj; phase: index; running: !root.ed.saving }
                    }
                    Trascina { anchors.fill: parent; key: model.key; app: false }
                    Meno { visible: !bi.held; x: -9; y: -8; onClicked: root.remove(barM, model.key) }
                }
            }
        }
        // barra di Windows: Start e app
    }

    // ---------- dock ----------
    Rectangle {
        id: dockBox
        readonly property real cell: root.mac ? 50 : 40
        width: dockGrid.implicitWidth + 20; height: dockGrid.implicitHeight + 20
        radius: 20
        color: root.mac ? root.ed.glass : "transparent"
        border.width: root.mac ? 1 : 0; border.color: root.ed.line
        x: !root.mac ? (root.winAlign === "left" ? 4 : (root.width - width) / 2)
         : root.dockPos === "left" ? 12 : root.dockPos === "right" ? root.width - width - 12 : (root.width - width) / 2
        y: !root.mac ? barBox.y + (barBox.height - height) / 2 : root.vertical ? (root.height - height) / 2 : root.height - height - 12
        Behavior on x { SpringAnimation { spring: 3; damping: 0.4 } }
        Behavior on y { SpringAnimation { spring: 3; damping: 0.4 } }
        Grid {
            id: dockGrid
            x: 10; y: 10; spacing: 10
            columns: root.vertical ? 1 : 200
            move: Transition { NumberAnimation { properties: "x,y"; duration: 200; easing.type: Easing.OutCubic } }
            Rectangle {     // menu applicazioni (sempre presente)
                width: dockBox.cell; height: dockBox.cell; radius: width * 0.24
                gradient: Gradient { GradientStop { position: 0; color: "#64748b" } GradientStop { position: 1; color: "#334155" } }
                Tratto { anchors.centerIn: parent; kind: "grid"; size: parent.width * 0.55 }
            }
            Repeater {
                id: dockRep
                model: dockM
                Item {
                    id: di
                    readonly property bool held: root.heldKey === model.key && root.heldApp
                    readonly property real s: model.out ? 0.1 : dockBox.cell
                    width: root.vertical ? dockBox.cell : s; height: root.vertical ? s : dockBox.cell
                    opacity: model.out ? 0 : held ? 0.3 : 1
                    AppIcona {
                        id: dj; key: model.key; size: dockBox.cell
                        Trema { item: dj; phase: index; angle: 1.6; running: !root.ed.saving }
                    }
                    Trascina { anchors.fill: parent; key: model.key; app: true }
                    Meno { visible: !di.held && !model.out; x: -9; y: -9; onClicked: root.remove(dockM, model.key) }
                }
            }
            Item {
                visible: root.mac && root.trash
                width: dockBox.cell; height: dockBox.cell
                Image { anchors.fill: parent; source: "image://icona/user-trash"; sourceSize: Qt.size(96, 96) }
                Meno { x: -9; y: -9; onClicked: root.trash = false }
            }
        }
    }

    // ---------- galleria ----------
    Rectangle {
        id: gal
        width: Math.min(780, root.width - 200); height: col.implicitHeight + 34
        anchors.centerIn: parent
        radius: 24; color: root.ed.glass; border.width: 1; border.color: root.ed.line
        MouseArea { anchors.fill: parent }
        Column {
            id: col
            x: 18; y: 16; width: parent.width - 36; spacing: 12
            Item {
                width: parent.width; height: 34
                Text { id: t1; anchors.verticalCenter: parent.verticalCenter; text: root.mac ? "Barra e dock" : "Barra delle applicazioni"; color: root.ed.ink; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { anchors.left: t1.right; anchors.leftMargin: 14; anchors.right: btns.left; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                    text: "Trascina per riordinare, porta fuori per togliere"; color: root.ed.ink2; font.pixelSize: 13 }
                Row { id: btns; anchors.right: parent.right; spacing: 8
                    Pulsante { th: root.ed; text: "Annulla"; onClicked: root.ed.close() }
                    Pulsante { th: root.ed; text: "Fine"; primary: true; onClicked: root.ed.done() } }
            }
            Text { text: "Elementi della barra"; color: root.ed.ink2; font.pixelSize: 12; font.weight: Font.DemiBold }
            Flow {
                width: parent.width; spacing: 8
                Repeater {
                    model: root.allItems
                    Rectangle {
                        id: gi
                        readonly property bool present: root.version >= 0 && (modelData === "appmenu" ? root.appmenu : root.find(barM, modelData) >= 0)
                        width: gr.implicitWidth + 24; height: 36; radius: 12
                        color: gt.containsMouse && !present ? root.ed.chip : root.ed.line
                        opacity: present ? 0.45 : 1
                        Row { id: gr; anchors.centerIn: parent; spacing: 8
                            Tratto { kind: gi.present ? "check" : root.names[modelData][1]; size: 17; color: root.ed.ink; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: root.names[modelData][0]; color: root.ed.ink; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter } }
                        Trascina { id: gt; anchors.fill: parent; key: modelData; app: false; locked: (gi.present && !root.dragging) || modelData === "appmenu"; onTapped: if (!gi.present) root.add(false, modelData) }
                    }
                }
            }
            Text { text: "App"; color: root.ed.ink2; font.pixelSize: 12; font.weight: Font.DemiBold }
            GridView {
                id: gv
                width: parent.width; height: Math.min(contentHeight, root.height > 800 ? 252 : 168)
                clip: true
                cellWidth: Math.floor((width - 10) / 8); cellHeight: 84
                boundsBehavior: Flickable.StopAtBounds
                interactive: !root.dragging
                model: root.st.apps
                QQC2.ScrollBar.vertical: QQC2.ScrollBar {}
                delegate: Item {
                    id: ga
                    readonly property bool present: root.version >= 0 && root.find(dockM, modelData.id) >= 0
                    width: gv.cellWidth; height: gv.cellHeight
                    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: 14; color: root.ed.chip; opacity: gat.containsMouse && !ga.present ? 1 : 0 }
                    AppIcona { key: modelData.id; size: 40; y: 10; anchors.horizontalCenter: parent.horizontalCenter; opacity: ga.present ? 0.4 : 1 }
                    Text { y: 55; width: parent.width - 8; x: 4; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: modelData.name; color: ga.present ? root.ed.ink2 : root.ed.ink; font.pixelSize: 11 }
                    Tratto { visible: ga.present; kind: "check"; size: 16; color: root.ed.ink; x: parent.width - 24; y: 8 }
                    Trascina { id: gat; anchors.fill: parent; key: modelData.id; app: true; locked: ga.present && !root.dragging; onTapped: if (!ga.present) root.add(true, modelData.id) }
                }
            }
            Row {
                spacing: 12
                Text { anchors.verticalCenter: parent.verticalCenter; text: root.mac ? "Dock" : "App"; color: root.ed.ink; font.pixelSize: 13 }
                Scelta { visible: root.mac; th: root.ed; options: [["left", "Sinistra"], ["bottom", "In basso"], ["right", "Destra"]]; current: root.dockPos; onPicked: (i) => root.dockPos = i }
                Scelta { visible: !root.mac; th: root.ed; options: [["left", "A sinistra"], ["center", "Al centro"]]; current: root.winAlign; onPicked: (i) => root.winAlign = i }
                Item { visible: root.mac; width: 10; height: 1 }
                Text { visible: root.mac; anchors.verticalCenter: parent.verticalCenter; text: "Cestino"; color: root.ed.ink; font.pixelSize: 13 }
                Scelta { visible: root.mac; th: root.ed; options: [["1", "Visibile"], ["0", "Nascosto"]]; current: root.trash ? "1" : "0"; onPicked: (i) => root.trash = i === "1" }
            }
        }
    }

    // quello che si sta trascinando segue il puntatore
    Loader {
        active: root.dragging
        x: root.at.x - width / 2; y: root.at.y - height / 2; z: 90
        scale: 1.12
        sourceComponent: root.heldApp ? ghostApp : ghostItem
        Component { id: ghostApp; AppIcona { key: root.heldKey; size: 50 } }
        Component { id: ghostItem; Voce { key: root.heldKey || "stato" } }
    }
}
