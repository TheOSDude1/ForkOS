// Riquadro libero: avvio rapido del timer, prossimo promemoria, prossimo
// impegno (promemoria con data e ora) o meteo.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    id: x
    property var island
    readonly property string kind: island ? island.extraBox : "timer"
    radius: 16
    color: kind === "timer" || !island ? "transparent" : island.softColor
    implicitHeight: kind === "timer" ? 40 : 62

    property var item: null             // promemoria mostrato
    property var wx: ({})
    Loader { id: reader; source: "Reader.qml" }
    function refresh() {
        if (!reader.item) return;
        if (kind === "weather")
            reader.item.read("sh -c 'c=$(sed -n \"/^\\[Widgets\\]/,/^\\[/s/^City=//p\" \"$HOME/.config/forkosrc\" 2>/dev/null); /usr/libexec/forkos/forkos-meteo \"${c:-Roma}\"'",
                             (t) => { try { x.wx = JSON.parse(t); } catch (e) {} });
        else if (kind === "reminder" || kind === "event")
            reader.item.read("/usr/bin/forkos-promemoria json", (t) => {
                var l = [];
                try { l = JSON.parse(t).items || []; } catch (e) {}
                var now = Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm");
                l = l.filter(i => !i.done && (x.kind === "reminder" || (i.due && i.time && i.due + " " + i.time >= now)));
                l.sort((a, b) => ((a.due || "9") + (a.time || "99")).localeCompare((b.due || "9") + (b.time || "99")));
                x.item = l.length ? l[0] : null;
            });
    }
    onKindChanged: refresh()
    Timer { interval: 60000; repeat: true; running: x.kind !== "timer"; triggeredOnStart: true; onTriggered: x.refresh() }
    function when(i) {
        if (!i || !i.due) return "Senza data";
        var d = new Date(i.due + "T00:00:00"), t = new Date(); t.setHours(0, 0, 0, 0);
        var n = Math.round((d - t) / 86400000);
        var s = n === 0 ? "Oggi" : n === 1 ? "Domani" : n < 0 ? "Scaduto" : d.toLocaleDateString(Qt.locale("it_IT"), "ddd d MMMM");
        return s + (i.time ? " alle " + i.time : "");
    }

    RowLayout {
        visible: x.kind === "timer"
        anchors.fill: parent
        spacing: 8
        Text { text: "Timer"; color: x.island ? x.island.subColor : "gray"; font.pixelSize: 12; Layout.rightMargin: 4 }
        Repeater {
            model: [1, 5, 10, 25]
            CircleButton { island: x.island; label: modelData + " min"; onClicked: x.island.startTimer(modelData) }
        }
        Item { Layout.fillWidth: true }
    }
    RowLayout {
        visible: x.kind !== "timer"
        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
        spacing: 12
        Kirigami.Icon {
            Layout.preferredWidth: 26; Layout.preferredHeight: 26
            source: x.kind === "weather" ? (x.wx.icon || "weather-none-available") : x.kind === "event" ? "view-calendar-symbolic" : "view-task-symbolic"
            isMask: x.kind !== "weather"; color: x.island ? x.island.textColor : "white"
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true; elide: Text.ElideRight
                text: x.kind === "weather" ? (x.wx.error || (x.wx.temp !== undefined ? x.wx.temp + "° · " + x.wx.text : "Carico il meteo…"))
                    : x.item ? x.item.text : x.kind === "event" ? "Nessun impegno in arrivo" : "Nessun promemoria"
                color: x.island ? x.island.textColor : "white"; font.pixelSize: 14; font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true; elide: Text.ElideRight
                visible: text !== ""
                text: x.kind === "weather" ? (x.wx.max !== undefined ? x.wx.city + " · Max " + x.wx.max + "° · Min " + x.wx.min + "°" : "") : x.item ? x.when(x.item) : ""
                color: x.island ? x.island.subColor : "gray"; font.pixelSize: 12
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: x.kind === "reminder" || x.kind === "event"
        onClicked: { x.island.islandOpen = false; x.island.runCommand("forkos-promemoria"); }
    }
}
