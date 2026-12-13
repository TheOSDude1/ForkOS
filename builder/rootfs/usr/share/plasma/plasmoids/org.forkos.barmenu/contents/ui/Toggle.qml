// Interruttore arrotondato.
import QtQuick

Rectangle {
    id: sw
    property var th
    property bool on: false
    signal toggled(bool value)
    implicitWidth: 40; implicitHeight: 24
    radius: 12
    color: on ? th.accent : (th.dark ? "#4a4f5a" : "#cfd4de")
    Behavior on color { ColorAnimation { duration: 150 } }
    Rectangle {
        width: 18; height: 18; radius: 9; y: 3
        x: sw.on ? sw.width - width - 3 : 3
        color: "white"
        Behavior on x { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.2 } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sw.toggled(!sw.on) }
}
