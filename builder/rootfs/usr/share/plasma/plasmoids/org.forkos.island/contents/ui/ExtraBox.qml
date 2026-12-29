// Riquadro libero: avvio rapido del timer, prossimo promemoria, prossimo
// impegno (promemoria con data e ora) o meteo.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    // non "x": dentro i pulsanti sarebbe la loro posizione, e i clic non funzionavano
    id: extra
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
                             (t) => { try { extra.wx = JSON.parse(t); } catch (e) {} });
        else if (kind === "reminder" || kind === "event")
            reader.item.read("/usr/bin/forkos-promemoria json", (t) => {
                var l = [];
                try { l = JSON.parse(t).items || []; } catch (e) {}
                var now = Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm");
                l = l.filter(i => !i.done && (extra.kind === "reminder" || (i.due && i.time && i.due + " " + i.time >= now)));
                l.sort((a, b) => ((a.due || "9") + (a.time || "99")).localeCompare((b.due || "9") + (b.time || "99")));
                extra.item = l.length ? l[0] : null;
            });
    }
    onKindChanged: refresh()
    Timer { interval: 60000; repeat: true; running: extra.kind !== "timer"; triggeredOnStart: true; onTriggered: extra.refresh() }
    function when(i) {
        if (!i || !i.due) return "Senza data";
        var d = new Date(i.due + "T00:00:00"), t = new Date(); t.setHours(0, 0, 0, 0);
        var n = Math.round((d - t) / 86400000);
        var s = n === 0 ? "Oggi" : n === 1 ? "Domani" : n < 0 ? "Scaduto" : d.toLocaleDateString(Qt.locale("it_IT"), "ddd d MMMM");
        return s + (i.time ? " alle " + i.time : "");
    }

    RowLayout {
        visible: extra.kind === "timer"
        anchors.fill: parent
        spacing: 8
        Text { text: "Timer"; color: extra.island ? extra.island.subColor : "gray"; font.pixelSize: 12; Layout.rightMargin: 4 }
        Repeater {
            model: [1, 5, 10, 25]
            CircleButton { island: extra.island; label: modelData + " min"; onClicked: extra.island.startTimer(modelData) }
        }
        Item { Layout.fillWidth: true }
    }
    RowLayout {
        visible: extra.kind !== "timer"
        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
        spacing: 12
        Kirigami.Icon {
            Layout.preferredWidth: 26; Layout.preferredHeight: 26
            source: extra.kind === "weather" ? (extra.wx.icon || "weather-none-available") : extra.kind === "event" ? "view-calendar-symbolic" : "view-task-symbolic"
            isMask: extra.kind !== "weather"; color: extra.island ? extra.island.textColor : "white"
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true; elide: Text.ElideRight
                text: extra.kind === "weather" ? (extra.wx.error || (extra.wx.temp !== undefined ? extra.wx.temp + "° · " + extra.wx.text : "Carico il meteo…"))
                    : extra.item ? extra.item.text : extra.kind === "event" ? "Nessun impegno in arrivo" : "Nessun promemoria"
                color: extra.island ? extra.island.textColor : "white"; font.pixelSize: 14; font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true; elide: Text.ElideRight
                visible: text !== ""
                text: extra.kind === "weather" ? (extra.wx.max !== undefined ? extra.wx.city + " · Max " + extra.wx.max + "° · Min " + extra.wx.min + "°" : "") : extra.item ? extra.when(extra.item) : ""
                color: extra.island ? extra.island.subColor : "gray"; font.pixelSize: 12
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: extra.kind === "reminder" || extra.kind === "event"
        onClicked: { extra.island.islandOpen = false; extra.island.runCommand("forkos-promemoria"); }
    }
}
