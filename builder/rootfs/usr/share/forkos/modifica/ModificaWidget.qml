// Widget: si trascinano sulla griglia del desktop, "−" li toglie, dalla galleria
// si aggiungono (un widget per tipo).
import QtQuick

Item {
    id: root
    required property var ed
    readonly property var st: ed.st
    readonly property int grid: 16
    readonly property real ox: st.offsetX
    readonly property real oy: st.offsetY
    // sotto la dock (o la barra di Windows) non si mette niente
    readonly property real maxX: width - (st.mode === "mac" && st.dockPos === "right" ? 84 : 8)
    readonly property real maxY: height - (st.mode === "windows" ? 56 : st.dockPos === "bottom" ? 84 : 8)
    readonly property var kinds: [["clock", "Orologio", "clock"], ["weather", "Meteo", "sun"], ["calendar", "Calendario", "cal"], ["system", "Sistema", "cpu"],
                                  ["reminders", "Promemoria", "list"], ["music", "Musica", "note"], ["battery", "Batteria", "batt"], ["disks", "Dischi", "disk"]]
    property int dragIndex: -1
    property bool changed: false
    property int version: 0             // cresce a ogni aggiunta/rimozione

    ListModel { id: wids }
    Component.onCompleted: {
        for (var i = 0; i < st.widgets.length; i++) { var w = st.widgets[i]; wids.append({ kind: w.kind, wx: w.x + ox, wy: w.y + oy }); }
    }

    function result() {
        if (!changed) return null;
        var o = [];
        for (var i = 0; i < wids.count; i++) { var w = wids.get(i); o.push({ kind: w.kind, x: Math.round(w.wx - ox), y: Math.round(w.wy - oy) }); }
        return ["widgets", JSON.stringify(o)];
    }
    function find(kind) { for (var i = 0; i < wids.count; i++) if (wids.get(i).kind === kind) return i; return -1; }
    function snap(kind, x, y) {
        var s = st.sizes[kind];
        x = Math.max(ox, Math.min(maxX - s[0], x)); y = Math.max(oy, Math.min(maxY - s[1], y));
        return { x: ox + Math.round((x - ox) / grid) * grid, y: oy + Math.round((y - oy) / grid) * grid, w: s[0], h: s[1] };
    }
    function free(r, except) {
        for (var i = 0; i < wids.count; i++) {
            if (i === except) continue;
            var o = wids.get(i), s = st.sizes[o.kind];
            if (r.x < o.wx + s[0] && r.x + r.w > o.wx && r.y < o.wy + s[1] && r.y + r.h > o.wy) return false;
        }
        return r.x + r.w <= maxX + 1 && r.y + r.h <= maxY + 1;
    }
    function firstFree(kind) {
        var s = st.sizes[kind];
        for (var x = ox + grid; x + s[0] <= maxX; x += grid)
            for (var y = oy + grid; y + s[1] <= maxY; y += grid)
                if (free({ x: x, y: y, w: s[0], h: s[1] }, -1)) return { x: x, y: y };
        return null;
    }
    function add(kind) {
        if (find(kind) >= 0) return;
        var p = firstFree(kind);
        if (!p) { ed.message = "Non c'è più posto: togli o sposta un widget."; return; }
        wids.append({ kind: kind, wx: p.x, wy: p.y }); changed = true; version++; ed.message = "";
    }
    function remove(i) { wids.remove(i); changed = true; version++; ed.message = ""; }

    Rectangle {     // dove cadrà
        id: slot
        property var r: null
        property bool ok: true
        visible: r !== null && root.dragIndex >= 0
        x: r ? r.x : 0; y: r ? r.y : 0; width: r ? r.w : 0; height: r ? r.h : 0; radius: 20
        color: Qt.rgba(1, 1, 1, 0.08)
        Canvas {        // tratteggio
            anchors.fill: parent
            property bool ok: slot.ok
            onOkChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset();
                c.strokeStyle = ok ? "rgba(255,255,255,0.65)" : "#ff6b61"; c.lineWidth = 2; c.setLineDash([4, 3]);
                c.roundedRect(1, 1, width - 2, height - 2, 19, 19); c.stroke();
            }
        }
    }

    Repeater {
        id: rep
        model: wids
        Item {
            id: wd
            readonly property bool held: root.dragIndex === index
            property real hx: 0
            property real hy: 0
            x: held ? hx : wx; y: held ? hy : wy; z: held ? 50 : 1
            width: root.st.sizes[kind][0]; height: root.st.sizes[kind][1]
            Behavior on x { enabled: !wd.held; SpringAnimation { spring: 4; damping: 0.4 } }
            Behavior on y { enabled: !wd.held; SpringAnimation { spring: 4; damping: 0.4 } }
            Item {
                id: body
                anchors.fill: parent
                scale: wd.held ? 1.03 : 1
                Behavior on scale { NumberAnimation { duration: 140 } }
                CopiaWidget { anchors.fill: parent; ed: root.ed; kind: model.kind }
                Trema { item: body; phase: index; angle: 0.45; running: !wd.held && !root.ed.saving; onStopped: body.rotation = 0 }
                MouseArea {
                    anchors.fill: parent
                    property point grab
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: (m) => {
                        var p = mapToItem(root, m.x, m.y);
                        grab = Qt.point(p.x - wd.x, p.y - wd.y);
                        wd.hx = wd.x; wd.hy = wd.y; root.dragIndex = index;
                        root.moved(wd);
                    }
                    onPositionChanged: (m) => {
                        if (!wd.held) return;
                        var p = mapToItem(root, m.x, m.y);
                        wd.hx = p.x - grab.x; wd.hy = p.y - grab.y; root.moved(wd);
                    }
                    onReleased: root.drop(index)
                    onCanceled: { root.dragIndex = -1; slot.r = null; }
                }
                Meno { x: -8; y: -8; onClicked: root.remove(index) }
            }
        }
    }
    function moved(wd) {
        var i = dragIndex; if (i < 0) return;
        var k = wids.get(i).kind;
        slot.r = snap(k, wd.hx, wd.hy); slot.ok = free(slot.r, i);
    }
    function drop(i) {
        var r = slot.r, ok = slot.ok, o = wids.get(i);
        if (r && ok && (o.wx !== r.x || o.wy !== r.y)) { wids.setProperty(i, "wx", r.x); wids.setProperty(i, "wy", r.y); changed = true; }
        dragIndex = -1; slot.r = null;
    }

    // ---------- galleria ----------
    Rectangle {
        id: gal
        readonly property real side: root.width > 1100 ? 344 : 12
        width: Math.min(880, root.width - side - 16); height: col.implicitHeight + 32
        x: side + (root.width - side - width) / 2; y: root.height - height - 22; z: 60
        radius: 24; color: root.ed.glass; border.width: 1; border.color: root.ed.line
        // mentre si trascina lascia vedere il desktop sotto
        opacity: root.dragIndex >= 0 ? 0.12 : 1
        Behavior on opacity { NumberAnimation { duration: 160 } }
        transform: Translate { id: rise; y: 80 }
        NumberAnimation { target: rise; property: "y"; to: 0; duration: 380; easing.type: Easing.OutBack; running: true }
        MouseArea { anchors.fill: parent }
        Column {
            id: col
            x: 18; y: 16; width: parent.width - 36; spacing: 14
            Item {
                width: parent.width; height: 34
                Text { id: t1; anchors.verticalCenter: parent.verticalCenter; text: "Widget"; color: root.ed.ink; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { anchors.left: t1.right; anchors.leftMargin: 14; anchors.right: btns.left; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                    text: "Trascinali sul desktop, oppure cliccali per aggiungerli"; color: root.ed.ink2; font.pixelSize: 13 }
                Row { id: btns; anchors.right: parent.right; spacing: 8
                    Pulsante { th: root.ed; text: "Annulla"; onClicked: root.ed.close() }
                    Pulsante { th: root.ed; text: "Fine"; primary: true; onClicked: root.ed.done() } }
            }
            Grid {
                columns: Math.max(4, Math.min(8, Math.floor((parent.width + 10) / 104)))
                spacing: 10
                Repeater {
                    model: root.kinds
                    Rectangle {
                        id: tile
                        readonly property string kind: modelData[0]
                        readonly property bool present: root.version >= 0 && root.find(kind) >= 0
                        width: (col.width + 10) / parent.columns - 10; height: 76; radius: 14
                        color: gm.containsMouse && !present ? root.ed.chip : root.ed.line
                        opacity: present ? 0.45 : 1
                        Tratto { anchors.horizontalCenter: parent.horizontalCenter; y: 13; kind: modelData[2]; size: 24; color: root.ed.ink }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 47; text: modelData[1]; color: root.ed.ink; font.pixelSize: 12 }
                        Tratto { visible: tile.present; x: parent.width - 22; y: 6; kind: "check"; size: 15; color: root.ed.ink }
                        MouseArea {
                            id: gm
                            anchors.fill: parent; hoverEnabled: true; preventStealing: true
                            property point start
                            property bool dragging: false
                            onPressed: (m) => { start = Qt.point(m.x, m.y); dragging = false; }
                            onPositionChanged: (m) => {
                                if (!pressed) return;
                                if (!dragging && !tile.present && Math.abs(m.x - start.x) + Math.abs(m.y - start.y) > 10) {
                                    dragging = true;
                                    wids.append({ kind: tile.kind, wx: -999, wy: -999 });
                                    root.dragIndex = wids.count - 1;
                                }
                                if (!dragging) return;
                                var p = mapToItem(root, m.x, m.y), it = rep.itemAt(root.dragIndex);
                                it.hx = p.x - it.width / 2; it.hy = p.y - it.height / 2; root.moved(it);
                            }
                            onReleased: {
                                if (!dragging) { root.add(tile.kind); return; }
                                var i = root.dragIndex; root.drop(i); dragging = false;
                                if (wids.get(i).wx < -900) wids.remove(i);      // lasciato sopra un altro
                                root.changed = true; root.version++;
                            }
                        }
                    }
                }
            }
        }
    }
}
