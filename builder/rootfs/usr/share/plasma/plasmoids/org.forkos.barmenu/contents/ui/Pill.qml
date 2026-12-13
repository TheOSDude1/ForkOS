// Riga "a pillola" (come le tessere del Centro di controllo); accesa = colore d'accento.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    id: row
    property var th
    property string icon
    property string title
    property string subtitle
    property bool on: false
    property string action: ""          // pulsante a destra (vuoto = nessuno)
    property string mark: ""            // icona piccola a destra
    property bool busy: false
    property real level: -1             // barra di riempimento (0-100), -1 = nessuna
    signal clicked()
    signal actionClicked()
    Layout.fillWidth: true
    implicitHeight: Math.max(52, inner.implicitHeight + 18)
    radius: 20
    color: on ? th.accent : (area.containsMouse ? Qt.darker(th.chip, th.dark ? 0.85 : 1.04) : th.chip)
    Behavior on color { ColorAnimation { duration: 150 } }
    scale: area.pressed ? 0.97 : 1
    Behavior on scale { SpringAnimation { spring: 4; damping: 0.35; epsilon: 0.005 } }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.clicked() }
    RowLayout {
        id: inner
        anchors.fill: parent
        anchors.leftMargin: 10; anchors.rightMargin: 10
        spacing: 10
        Rectangle {
            Layout.preferredWidth: 32; Layout.preferredHeight: 32
            radius: 16
            color: row.on ? Qt.rgba(1, 1, 1, 0.22) : (th.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.75))
            Kirigami.Icon {
                anchors.centerIn: parent; width: 18; height: 18
                source: row.icon; isMask: true
                color: row.on ? "white" : th.ink
            }
        }
        ColumnLayout {
            spacing: 1
            Layout.fillWidth: true
            Text { text: row.title; font.pixelSize: 13; font.weight: Font.DemiBold; color: row.on ? "white" : th.ink; elide: Text.ElideRight; Layout.fillWidth: true }
            Text { text: row.subtitle; visible: text !== ""; font.pixelSize: 11; color: row.on ? Qt.rgba(1, 1, 1, 0.85) : th.ink2; elide: Text.ElideRight; Layout.fillWidth: true }
            Rectangle {
                visible: row.level >= 0
                Layout.preferredWidth: 150; Layout.preferredHeight: 5; radius: 2.5
                color: th.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.08)
                Rectangle { width: parent.width * Math.max(0, Math.min(100, row.level)) / 100; height: parent.height; radius: 2.5; color: row.on ? "white" : th.accent }
            }
        }
        Kirigami.Icon {
            visible: row.mark !== "" && !row.busy
            source: row.mark; isMask: true
            color: row.on ? "white" : th.ink2
            Layout.preferredWidth: 14; Layout.preferredHeight: 14
        }
        Text {
            visible: row.busy
            text: "…"; font.pixelSize: 16; color: row.on ? "white" : th.ink2
        }
        Rectangle {
            visible: row.action !== "" && !row.busy
            Layout.preferredHeight: 28
            Layout.preferredWidth: actText.implicitWidth + 24
            radius: 14
            color: th.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.9)
            Text { id: actText; anchors.centerIn: parent; text: row.action; font.pixelSize: 12; color: th.ink }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: row.actionClicked() }
        }
    }
}
