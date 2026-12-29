// Una misura del riquadro Sistema: titolo, valore e barra.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: kv
    property string title: ""
    property string value: ""
    property real bar: -1
    property color accent: "#2563EB"
    property var island
    spacing: 4
    Layout.fillWidth: true
    Text { text: kv.title; color: kv.island ? kv.island.subColor : "#a3a9b6"; font.pixelSize: 12 }
    Text { visible: kv.value !== ""; text: kv.value; color: kv.island ? kv.island.textColor : "#ffffff"; font.pixelSize: 17; font.weight: Font.DemiBold }
    Rectangle {
        visible: kv.bar >= 0
        Layout.fillWidth: true
        height: 5; radius: 3
        color: kv.island ? kv.island.softColor : Qt.rgba(1, 1, 1, 0.14)
        Rectangle {
            height: parent.height; radius: 3
            width: parent.width * Math.max(0, Math.min(1, kv.bar))
            color: kv.accent
            Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        }
    }
}
