// Dock: ingrandimento lieve delle icone vicino al puntatore, come su macOS, e un
// piccolo "rimbalzo" quando si clicca (docs/mockups/forkos-animazioni-spotlight.html).
// La dock resta quella di KDE (org.kde.plasma.icontasks): qui si aggiungono solo
// trasformazioni alle sue icone, da fuori. Se Plasma cambiasse, le icone restano ferme.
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
    property real k: hover.hovered ? 1 : 0   // 0 = ferma, 1 = ingrandita
    Behavior on k { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
    onKChanged: apply()
    onAtChanged: apply()

    HoverHandler {
        id: hover
        onHoveredChanged: if (hovered) { zoom.collect(); zoom.move(point.position); }
        onPointChanged: if (hovered) zoom.move(point.position)
    }
    // app aperte o chiuse mentre il puntatore è sulla dock
    Timer { interval: 500; repeat: true; running: hover.hovered; onTriggered: { zoom.collect(); zoom.apply(); } }
    // PointHandler osserva soltanto: clic e trascinamenti arrivano alla dock
    // (un TapHandler qui li toglierebbe alle icone)
    PointHandler {
        acceptedButtons: Qt.LeftButton
        onActiveChanged: if (active) zoom.bounce(point.position)
    }
    function move(p) { at = vertical ? p.y : p.x; }

    component Part: QtObject {
        id: part
        property Item it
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

    function isTask(it) { return it.tasksRoot !== undefined && typeof it.modelIndex === "function" && it.inPopup === false; }
    function isTrash(it) {
        var a = it.applet;
        return !!a && !!a.plasmoid && a.plasmoid.pluginName === "org.kde.plasma.trash";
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
                p = partComponent.createObject(it, { it: it });
                var l = [];
                for (var n = 0; n < it.transform.length; n++) l.push(it.transform[n]);
                it.transform = l.concat([p.s, p.t]);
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
    function bounce(p) {
        for (var i = 0; i < parts.length; i++) {
            var it = parts[i].it;
            if (it && it.contains(it.mapFromItem(zoom, p.x, p.y))) { parts[i].jump.restart(); return; }
        }
    }
    Component.onDestruction: known.forEach(p => { if (p && p.it) { p.s.xScale = p.s.yScale = 1; p.t.x = p.t.y = 0; } })
}
