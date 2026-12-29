// Scelta tra poche voci (pulsanti uniti).
import QtQuick

Rectangle {
    id: s
    property var options: []            // [[id, nome], …]
    property string current: ""
    property var th
    signal picked(string id)
    implicitWidth: row.implicitWidth + 6; implicitHeight: 34
    radius: 12; color: th.chip
    Row {
        id: row
        x: 3; y: 3
        Repeater {
            model: s.options
            Rectangle {
                readonly property bool on: modelData[0] === s.current
                width: t.implicitWidth + 24; height: 28; radius: 10
                color: on ? s.th.accent : ma.containsMouse ? s.th.line : "transparent"
                Behavior on color { ColorAnimation { duration: 140 } }
                Text { id: t; anchors.centerIn: parent; text: modelData[1]; color: parent.on ? "white" : s.th.ink; font.pixelSize: 13 }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: s.picked(modelData[0]) }
            }
        }
    }
}
