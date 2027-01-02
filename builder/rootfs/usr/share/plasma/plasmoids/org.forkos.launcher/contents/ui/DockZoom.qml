// Dock: ingrandimento lieve delle icone vicino al puntatore, come su macOS, e un
// piccolo "rimbalzo" quando si clicca (docs/mockups/forkos-animazioni-spotlight.html).
// La dock resta quella di KDE (org.kde.plasma.icontasks): qui si aggiungono solo
// trasformazioni alle sue icone, da fuori. Se Plasma cambiasse, le icone restano ferme.
// Il puntatore lo segnalano le icone stesse: uno strato sopra la dock, anche
// trasparente, toglierebbe loro il passaggio del mouse (e quindi i nomi delle app).
// L'ingrandimento dura quanto l'evidenziazione di KDE: finisce quando finisce quella.
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

Item {
    id: zoom
    property Item button                     // il pulsante Applicazioni
    property real maxScale: 1.25
    property real reach: 125                 // fin dove arriva l'effetto, in pixel
    readonly property int edge: Plasmoid.location
    readonly property bool vertical: edge === PlasmaCore.Types.LeftEdge || edge === PlasmaCore.Types.RightEdge
    readonly property var win: button && button.Window ? button.Window.window : null
    parent: win ? win.contentItem : null
    anchors.fill: parent
    z: 100000

    property var parts: []                   // { it, s (Scale), t (Translate), p (rimbalzo) }
    property real at: 0                      // puntatore lungo la dock
    property bool on: false                  // puntatore sulla dock
    property real k: on ? 1 : 0              // 0 = ferma, 1 = ingrandita
    Behavior on k { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
    onKChanged: apply()
    onAtChanged: apply()

    // La dock può comparire e riempirsi dopo di noi, e le app si aprono e si chiudono
    Timer { interval: 700; repeat: true; running: true; triggeredOnStart: true; onTriggered: { zoom.collect(); if (zoom.k > 0) zoom.apply(); } }
    // Il puntatore è uscito quando nessuna icona lo ha più (due controlli di
    // seguito: tra un'icona e l'altra può esserci un pixel vuoto)
    property int misses: 0
    Timer {
        interval: 60; repeat: true; running: zoom.on
        onTriggered: {
            if (zoom.parts.some(p => p && p.probe && p.probe.containsMouse)) zoom.misses = 0;
            else if (++zoom.misses > 1) zoom.on = false;
        }
    }
    function move(item, x, y) {
        var p = item.mapToItem(zoom, x, y);
        at = vertical ? p.y : p.x;
        misses = 0;
        on = true;
    }

    component Part: QtObject {
        id: part
        property Item it
        property Item probe                  // chi sa se il puntatore è sopra (di solito l'icona stessa)
        property real press: 1
        onPressChanged: zoom.apply()
        property Scale s: Scale {
            origin.x: zoom.edge === PlasmaCore.Types.LeftEdge ? 0 : zoom.edge === PlasmaCore.Types.RightEdge ? part.it.width : part.it.width / 2
            origin.y: zoom.vertical ? part.it.height / 2 : zoom.edge === PlasmaCore.Types.TopEdge ? 0 : part.it.height
        }
        property Translate t: Translate {}
        property var jump: SequentialAnimation {
            NumberAnimation { target: part; property: "press"; to: 0.84; duration: 110; easing.type: Easing.OutCubic }
            NumberAnimation { target: part; property: "press"; to: 1; duration: 410; easing.type: Easing.OutBack; easing.overshoot: 2.6 }
        }
    }
    Component { id: partComponent; Part {} }
    Component {
        id: hoverComponent
        HoverHandler {
            property var part
            onPointChanged: if (part && part.probe && part.probe.containsMouse) zoom.move(part.probe, point.position.x, point.position.y)
        }
    }
    // PointHandler osserva soltanto: clic e trascinamenti arrivano alla dock
    // (un TapHandler li toglierebbe alle icone)
    Component {
        id: pressComponent
        PointHandler {
            property var part
            acceptedButtons: Qt.LeftButton
            onActiveChanged: if (active && part) part.jump.restart()
        }
    }

    function isTask(it) { return it.tasksRoot !== undefined && typeof it.modelIndex === "function" && it.inPopup === false; }
    function isTrash(it) {
        var a = it.applet;
        return !!a && !!a.plasmoid && a.plasmoid.pluginName === "org.kde.plasma.trash";
    }
    function probeOf(it, depth) {
        if (!it || depth > 8) return null;
        if (it.containsMouse !== undefined) return it;
        for (var i = 0; i < it.children.length; i++) { var r = probeOf(it.children[i], depth + 1); if (r) return r; }
        return null;
    }
    function find(it, depth, out) {
        if (!it || it === zoom || depth > 24) return;
        if (it === button || isTask(it) || isTrash(it)) { if (it.visible && it.width > 8) out.push(it); return; }
        for (var i = 0; i < it.children.length; i++) find(it.children[i], depth + 1, out);
    }
    function collect() {
        if (!parent) return;
        var found = [], kept = [];
        find(parent, 0, found);
        for (var i = 0; i < parts.length; i++) {
            var old = parts[i];
            if (old.it && found.indexOf(old.it) >= 0) kept.push(old);
            else { if (old.it) { old.s.xScale = old.s.yScale = 1; old.t.x = old.t.y = 0; } }
        }
        for (var j = 0; j < found.length; j++) {
            var it = found[j];
            if (kept.some(x => x.it === it)) continue;
            // la stessa icona può tornare: le trasformazioni si aggiungono una volta sola
            var p = known.find(x => x.it === it);
            if (!p) {
                p = partComponent.createObject(it, { it: it, probe: probeOf(it, 0) });
                var l = [];
                for (var n = 0; n < it.transform.length; n++) l.push(it.transform[n]);
                it.transform = l.concat([p.s, p.t]);
                if (p.probe) p.probe.data.push(hoverComponent.createObject(p, { part: p }), pressComponent.createObject(p, { part: p }));
                known = known.filter(x => x && x.it).concat([p]);
            }
            kept.push(p);
        }
        kept.sort((a, b) => center(a.it) - center(b.it));
        parts = kept;
    }
    property var known: []
    // centro dell'icona a riposo, senza le nostre trasformazioni
    function center(it) {
        var p = it.parent.mapToItem(zoom, it.x + it.width / 2, it.y + it.height / 2);
        return vertical ? p.y : p.x;
    }
    function apply() {
        var l = parts.filter(p => p && p.it), n = l.length;
        if (!n) return;
        var c = [], w = [], s = [], i;
        for (i = 0; i < n; i++) {
            c.push(center(l[i].it));
            w.push(vertical ? l[i].it.height : l[i].it.width);
            var d = Math.abs(c[i] - at);
            s.push(1 + (d < reach ? (maxScale - 1) * k * (1 + Math.cos(Math.PI * d / reach)) / 2 : 0));
        }
        // le vicine si scostano un po'; la prima e l'ultima restano dove sono,
        // così la dock non cambia larghezza
        var off = [0];
        for (i = 1; i < n; i++) off.push(off[i - 1] + (w[i - 1] * (s[i - 1] - 1) + w[i] * (s[i] - 1)) / 2);
        var total = off[n - 1], len = c[n - 1] - c[0];
        for (i = 0; i < n; i++) {
            var shift = len > 0 ? off[i] - total * (c[i] - c[0]) / len : 0;
            l[i].s.xScale = l[i].s.yScale = s[i] * l[i].press;
            l[i].t.x = vertical ? 0 : shift;
            l[i].t.y = vertical ? shift : 0;
        }
    }
    Component.onDestruction: known.forEach(p => { if (p && p.it) { p.s.xScale = p.s.yScale = 1; p.t.x = p.t.y = 0; } })
}
