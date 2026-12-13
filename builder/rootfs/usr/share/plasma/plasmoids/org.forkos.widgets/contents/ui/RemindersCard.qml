// Promemoria: si aggiungono qui, si spuntano con un clic, si tolgono con la ×.
// Salvati nella configurazione del widget.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid

Card {
    id: card
    implicitHeight: col.implicitHeight + 24
    property var items: { try { return JSON.parse(Plasmoid.configuration.reminders || "[]"); } catch (e) { return []; } }
    function save(list) { Plasmoid.configuration.reminders = JSON.stringify(list); }
    function toggle(i) { var l = items.slice(); l[i] = { text: l[i].text, done: !l[i].done }; save(l); }
    function remove(i) { var l = items.slice(); l.splice(i, 1); save(l); }
    function add(t) { t = t.trim(); if (t === "") return; var l = items.slice(); l.push({ text: t, done: false }); save(l); }

    ColumnLayout {
        id: col
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: 14
        spacing: 2
        Text { text: "Promemoria"; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 11; font.weight: Font.Medium; Layout.bottomMargin: 4 }
        Repeater {
            model: card.items
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Rectangle {
                    width: 18; height: 18; radius: 6
                    color: modelData.done ? (card.w ? card.w.accent : "blue") : "transparent"
                    border.width: 2
                    border.color: modelData.done ? (card.w ? card.w.accent : "blue") : (card.w ? card.w.ink2 : "gray")
                    Text { anchors.centerIn: parent; visible: modelData.done; text: "✓"; color: "white"; font.pixelSize: 12; font.weight: Font.Bold }
                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: card.toggle(index) }
                }
                Text {
                    Layout.fillWidth: true
                    text: modelData.text
                    font.pixelSize: 13; font.strikeout: modelData.done
                    color: modelData.done ? (card.w ? card.w.ink2 : "gray") : (card.w ? card.w.ink : "black")
                    elide: Text.ElideRight
                    Layout.topMargin: 4; Layout.bottomMargin: 4
                }
                Text {
                    text: "×"; font.pixelSize: 16
                    color: card.w ? card.w.ink2 : "gray"
                    opacity: rowHover.containsMouse ? 1 : 0.35
                    MouseArea { id: rowHover; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.remove(index) }
                }
            }
        }
        Text { visible: card.items.length === 0; text: "Nessun promemoria"; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 13; Layout.bottomMargin: 4 }
        QQC2.TextField {
            Layout.fillWidth: true
            Layout.topMargin: 4
            placeholderText: "Nuovo promemoria…"
            onAccepted: { card.add(text); text = ""; }
        }
    }
}
