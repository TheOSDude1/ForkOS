// Riquadro Sistema: tre misure scelte nelle Impostazioni (a sinistra, al centro, a destra).
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: sb
    property var island
    radius: 16
    color: island ? island.softColor : "transparent"
    implicitHeight: row.implicitHeight + 24
    RowLayout {
        id: row
        anchors.fill: parent; anchors.margins: 12; anchors.leftMargin: 14; anchors.rightMargin: 14
        spacing: 16
        uniformCellSizes: true
        Repeater {
            model: sb.island ? sb.island.metrics : []
            Metric { kind: modelData; island: sb.island }
        }
    }
}
