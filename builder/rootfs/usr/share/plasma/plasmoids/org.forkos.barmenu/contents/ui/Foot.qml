// Riga in fondo: testo a sinistra (anche cliccabile) e collegamento a destra.
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: foot
    property var th
    property string leftText
    property string rightText
    signal leftClicked()
    signal rightClicked()
    Layout.fillWidth: true
    Layout.leftMargin: 6; Layout.rightMargin: 6; Layout.topMargin: 2
    Text {
        text: foot.leftText; font.pixelSize: 12; color: th.ink2
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: foot.leftClicked() }
    }
    Item { Layout.fillWidth: true }
    Text {
        text: foot.rightText; font.pixelSize: 12; color: th.ink2
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: foot.rightClicked() }
    }
}
