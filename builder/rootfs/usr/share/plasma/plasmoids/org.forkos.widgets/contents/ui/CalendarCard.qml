// Calendario del mese, settimana da lunedì, oggi evidenziato.
import QtQuick
import QtQuick.Layouts

Card {
    id: card
    implicitHeight: grid.implicitHeight + head.implicitHeight + 24
    property date today: new Date()
    Timer { interval: 60000; running: true; repeat: true; onTriggered: card.today = new Date() }
    readonly property var cells: {
        var y = today.getFullYear(), m = today.getMonth();
        var first = (new Date(y, m, 1).getDay() + 6) % 7;      // lunedì = 0
        var days = new Date(y, m + 1, 0).getDate();
        var out = ["L", "M", "M", "G", "V", "S", "D"];
        for (var i = 0; i < first; i++) out.push("");
        for (var d = 1; d <= days; d++) out.push(d);
        return out;
    }
    Text {
        id: head
        x: 12; y: 8
        text: { var s = card.today.toLocaleDateString(Qt.locale("it_IT"), "MMMM"); return s.charAt(0).toUpperCase() + s.slice(1); }
        color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 11; font.weight: Font.Medium
    }
    Grid {
        id: grid
        x: Math.round((card.width - width) / 2); y: head.y + head.height + 2
        columns: 7; columnSpacing: 1; rowSpacing: 0
        Repeater {
            model: card.cells
            Rectangle {
                readonly property bool isToday: modelData === card.today.getDate()
                width: 16; height: 15.5; radius: 7.75
                color: isToday ? (card.w ? card.w.accent : "blue") : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: modelData
                    font.pixelSize: 10
                    font.weight: index < 7 || parent.isToday ? Font.DemiBold : Font.Normal
                    color: parent.isToday ? "white" : (index < 7 ? (card.w ? card.w.ink2 : "gray") : (card.w ? card.w.ink : "black"))
                }
            }
        }
    }
}
