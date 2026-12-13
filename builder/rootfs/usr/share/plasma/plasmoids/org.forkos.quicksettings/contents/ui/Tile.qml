// Tessera del pannello rapido (stile mockup: pillola 22 px, accesa = colore d'accento).
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    id: tile
    property var th
    property string icon
    property string title
    property string subtitle
    property bool on: false
    property bool enabledTile: true
    property bool more: false          // ha una pagina di dettaglio (tieni premuto)
    signal clicked()
    signal held()
    Layout.fillWidth: true
    implicitHeight: 56
    radius: 22
    opacity: enabledTile ? 1 : 0.45
    color: on ? th.accent : th.chip
    Behavior on color { ColorAnimation { duration: 180 } }
    scale: area.pressed ? 0.96 : 1
    Behavior on scale { SpringAnimation { spring: 4; damping: 0.35; epsilon: 0.005 } }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14; anchors.rightMargin: 10
        spacing: 10
        Kirigami.Icon {
            source: tile.icon
            isMask: true
            color: tile.on ? "white" : th.ink
            Layout.preferredWidth: 20; Layout.preferredHeight: 20
        }
        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true
            Text { text: tile.title; font.pixelSize: 13; font.weight: Font.DemiBold; color: tile.on ? "white" : th.ink; elide: Text.ElideRight; Layout.fillWidth: true }
            Text { text: tile.subtitle; font.pixelSize: 11; color: tile.on ? "white" : th.ink; opacity: 0.75; elide: Text.ElideRight; Layout.fillWidth: true; visible: text !== "" }
        }
        Text {
            visible: tile.more
            text: "›"; font.pixelSize: 18
            color: tile.on ? "white" : th.ink; opacity: 0.6
            MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: tile.held() }
        }
    }
    MouseArea {
        id: area; anchors.fill: parent; enabled: tile.enabledTile; cursorShape: Qt.PointingHandCursor
        pressAndHoldInterval: 450
        property bool wasHeld: false
        onPressed: wasHeld = false
        onPressAndHold: { wasHeld = true; tile.held(); }
        onClicked: if (!wasHeld) tile.clicked()
    }
}
