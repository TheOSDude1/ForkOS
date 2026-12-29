// Meteo (Open-Meteo). Clic sulla card: cambia città.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Card {
    id: card
    implicitHeight: 136
    property var wx: ({})
    property bool editing: false
    // la città vale anche per l'isola e per la barra: forkosrc, [Widgets] City
    property string city: ""
    readonly property string cityCmd: "sed -n '/^\\[Widgets\\]/,/^\\[/s/^City=//p' \"$HOME/.config/forkosrc\" 2>/dev/null; echo"
    Timer { interval: 8000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (runner.item) runner.item.run(card.cityCmd) }
    Loader { id: runner; source: "Runner.qml" }
    function load() { if (city !== "" && runner.item) runner.item.run("/usr/libexec/forkos/forkos-meteo '" + city.replace(/'/g, "") + "'"); }
    onCityChanged: load()
    Timer { interval: 20 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: card.load() }
    Connections {
        target: runner.item
        function onOutput(cmd, out) {
            if (cmd === card.cityCmd) { card.city = out.trim().split("\n")[0] || "Roma"; return; }
            if (cmd.indexOf("forkos-meteo") < 0) return;
            try { card.wx = JSON.parse(out); } catch (e) {}
        }
    }

    ColumnLayout {
        anchors.fill: parent; anchors.margins: 14
        spacing: 2
        visible: !card.editing
        RowLayout {
            Layout.fillWidth: true
            Text { text: card.wx.city || card.city; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 11; font.weight: Font.Medium; Layout.fillWidth: true; elide: Text.ElideRight }
            Kirigami.Icon { source: card.wx.icon || "weather-none-available"; Layout.preferredWidth: 22; Layout.preferredHeight: 22 }
        }
        Text { text: card.wx.temp !== undefined ? card.wx.temp + "°" : "—"; color: card.w ? card.w.ink : "black"; font.pixelSize: 34; font.weight: Font.Light }
        Text { text: card.wx.error || card.wx.text || "Carico…"; color: card.w ? card.w.ink : "black"; font.pixelSize: 13; elide: Text.ElideRight; Layout.fillWidth: true }
        Text {
            visible: card.wx.max !== undefined
            text: "Max " + card.wx.max + "° · Min " + card.wx.min + "°"
            color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 11; font.weight: Font.Medium
        }
        Item { Layout.fillHeight: true }
    }
    MouseArea { anchors.fill: parent; visible: !card.editing; cursorShape: Qt.ArrowCursor; onClicked: { card.editing = true; field.text = card.city; field.forceActiveFocus(); field.selectAll(); } }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 12
        visible: card.editing
        Text { text: "Città per il meteo"; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 11 }
        QQC2.TextField {
            id: field
            Layout.fillWidth: true
            onAccepted: {
                card.city = text.trim().replace(/'/g, "") || "Roma"; card.editing = false;
                runner.item.run("kwriteconfig6 --file forkosrc --group Widgets --key City -- '" + card.city + "'");
            }
            Keys.onEscapePressed: card.editing = false
        }
        Text { text: "Invio per salvare"; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 10 }
        Item { Layout.fillHeight: true }
    }
}
