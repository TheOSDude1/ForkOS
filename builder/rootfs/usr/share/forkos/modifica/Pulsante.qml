import QtQuick

Rectangle {
    id: b
    property string text
    property bool primary: false
    property var th
    signal clicked()
    implicitWidth: t.implicitWidth + 32; implicitHeight: 34; radius: 11
    color: primary ? th.accent : th.chip
    opacity: enabled ? (ma.pressed ? 0.75 : ma.containsMouse ? 0.9 : 1) : 0.5
    Text { id: t; anchors.centerIn: parent; text: b.text; color: b.primary ? "white" : b.th.ink; font.pixelSize: 13; font.weight: b.primary ? Font.DemiBold : Font.Normal }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
}
