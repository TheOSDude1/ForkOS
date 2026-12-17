// ForkOS: anteprima dell'aggancio delle finestre ai bordi (quando trascini una
// finestra contro il bordo in alto, a sinistra o a destra).
// Approvato: docs/mockups/forkos-ritocchi-barra-menu-snap.html. Al posto del
// contorno blu di Plasma: un riquadro di vetro arrotondato che nasce dalla
// finestra e cresce fino alla zona dove andrà. KWin lo carica perché in kwinrc
// [Outline] QmlPath=forkos/kwin-outline.qml; "outline" lo fornisce KWin
// (geometry, visualParentGeometry, unifiedGeometry, active).
// Licenza GPL-3.0-or-later.
import QtQuick
import QtQuick.Window

Window {
    id: win
    flags: Qt.BypassWindowManagerHint | Qt.FramelessWindowHint
    color: "transparent"
    x: outline.unifiedGeometry.x
    y: outline.unifiedGeometry.y
    width: outline.unifiedGeometry.width
    height: outline.unifiedGeometry.height
    visible: outline.active

    readonly property int gap: 8          // distanza dai bordi della zona
    property bool animate: false

    function put(g, inset) {
        box.x = g.x - outline.unifiedGeometry.x + inset;
        box.y = g.y - outline.unifiedGeometry.y + inset;
        box.width = Math.max(1, g.width - 2 * inset);
        box.height = Math.max(1, g.height - 2 * inset);
    }
    function start() {
        var p = outline.visualParentGeometry;
        animate = false;
        if (p.width > 0 && p.height > 0) {
            put(p, 0);
            box.opacity = 0.2;
            animate = true;
        }
        put(outline.geometry, gap);
        box.opacity = 1;
        animate = true;
    }
    onVisibleChanged: if (visible) start()
    Connections {
        target: outline
        function onGeometryChanged() { if (win.visible) win.put(outline.geometry, win.gap); }
        function onUnifiedGeometryChanged() { if (win.visible) { win.animate = false; win.put(outline.geometry, win.gap); win.animate = true; } }
    }

    Rectangle {
        id: box
        radius: 14
        color: Qt.rgba(1, 1, 1, 0.10)
        border.width: 1.5
        border.color: Qt.rgba(1, 1, 1, 0.30)
        antialiasing: true
        Behavior on x { enabled: win.animate; NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: win.animate; NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        Behavior on width { enabled: win.animate; NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        Behavior on height { enabled: win.animate; NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        Behavior on opacity { enabled: win.animate; NumberAnimation { duration: 150 } }
        // riflesso in alto, come il vetro
        Rectangle {
            anchors.fill: parent; anchors.margins: 1.5
            radius: parent.radius - 1.5
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.10) }
                GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }
    }
}
