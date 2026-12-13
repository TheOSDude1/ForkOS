// Cursore a pillola alto 40 px con l'etichetta dentro (stile Material 3 del mockup).
import QtQuick
import QtQuick.Layouts

Item {
    id: sl
    property var th
    property string label
    property real value: 0          // 0..100
    signal moved(real value)
    signal released(real value)
    Layout.fillWidth: true
    implicitHeight: 40
    Rectangle { anchors.fill: parent; radius: 20; color: Qt.tint(th.panel, Qt.rgba(th.accent.r, th.accent.g, th.accent.b, 0.20)) }
    Rectangle {
        id: fill
        height: parent.height; radius: 20
        width: Math.max(40, parent.width * sl.value / 100)
        color: th.accent
        Behavior on width { enabled: !area.pressed; NumberAnimation { duration: 150 } }
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        x: 14
        text: sl.label + "  " + Math.round(sl.value) + "%"
        font.pixelSize: 12; font.weight: Font.DemiBold
        color: "white"
    }
    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function pick(mx) { return Math.max(0, Math.min(100, mx / width * 100)); }
        onPressed: (m) => { sl.value = pick(m.x); sl.moved(sl.value); }
        onPositionChanged: (m) => { if (pressed) { sl.value = pick(m.x); sl.moved(sl.value); } }
        onReleased: sl.released(sl.value)
    }
}
