// Copia di un widget per la modalità modifica (dati veri, ma ferma).
import QtQuick

Rectangle {
    id: c
    property var ed
    property string kind
    readonly property var d: ed.st.preview
    readonly property color ink: ed.ink
    readonly property color ink2: ed.ink2
    readonly property var names: ({ weather: "Meteo", calendar: "Calendario", system: "Sistema", reminders: "Promemoria", music: "Musica", battery: "Batteria", disks: "Dischi" })
    radius: 20
    color: kind === "clock" ? Qt.rgba(1, 1, 1, 0.08) : ed.card
    border.width: 1; border.color: ed.line

    component Anello: Column {
        property string label
        property real value: 0
        property real size: 54
        spacing: 2
        Canvas {
            width: parent.size; height: parent.size
            onPaint: {
                var x = getContext("2d"), r = width / 2; x.reset(); x.lineWidth = 6; x.lineCap = "round";
                x.strokeStyle = c.ed.dark ? "rgba(255,255,255,0.13)" : "rgba(15,20,30,0.10)";
                x.beginPath(); x.arc(r, r, r - 5, 0, 2 * Math.PI); x.stroke();
                x.strokeStyle = c.ed.accent;
                x.beginPath(); x.arc(r, r, r - 5, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.max(0.01, parent.value)); x.stroke();
            }
            Text { anchors.centerIn: parent; text: parent.parent.value < 0 ? "—" : Math.round(parent.parent.value * 100) + "%"; color: c.ink; font.pixelSize: parent.width > 60 ? 18 : 12; font.weight: Font.DemiBold }
        }
        Text { visible: parent.label !== ""; anchors.horizontalCenter: parent.horizontalCenter; text: parent.label; color: c.ink2; font.pixelSize: 11 }
    }

    Text { visible: c.kind !== "clock" && c.kind !== "music"; x: 14; y: 11; text: c.kind === "weather" ? (c.d.weather.city || "Meteo") : c.names[c.kind] || ""; color: c.ink2; font.pixelSize: 11; font.weight: Font.Medium }

    Column {
        visible: c.kind === "clock"
        x: 12; anchors.verticalCenter: parent.verticalCenter
        Text { text: Qt.formatTime(new Date(), "HH:mm"); color: "white"; font.pixelSize: 60; font.weight: Font.Light; font.letterSpacing: -2 }
        Text { text: { var s = new Date().toLocaleDateString(Qt.locale("it_IT"), "dddd d MMMM"); return s.charAt(0).toUpperCase() + s.slice(1); } color: "white"; font.pixelSize: 15; font.weight: Font.Medium }
    }
    Column {
        visible: c.kind === "weather"
        x: 14; y: 36
        Text { text: c.d.weather.temp !== undefined ? c.d.weather.temp + "°" : "—"; color: c.ink; font.pixelSize: 36; font.weight: Font.Light }
        Text { text: c.d.weather.text || "Meteo"; color: c.ink; font.pixelSize: 13 }
    }
    Grid {
        visible: c.kind === "calendar"
        x: 12; y: 30; columns: 7; columnSpacing: 1
        Repeater {
            model: {
                if (c.kind !== "calendar") return [];
                var t = new Date(), f = (new Date(t.getFullYear(), t.getMonth(), 1).getDay() + 6) % 7, n = new Date(t.getFullYear(), t.getMonth() + 1, 0).getDate(), o = [];
                for (var i = 0; i < f; i++) o.push(0);
                for (var d = 1; d <= n; d++) o.push(d);
                return o;
            }
            Rectangle {
                width: 16; height: 16; radius: 8
                readonly property bool today: modelData === new Date().getDate()
                color: today ? c.ed.accent : "transparent"
                Text { anchors.centerIn: parent; text: modelData || ""; color: parent.today ? "white" : c.ink; font.pixelSize: 10 }
            }
        }
    }
    Row {
        visible: c.kind === "system"
        anchors.horizontalCenter: parent.horizontalCenter; y: 28; spacing: 40
        Anello { label: "CPU"; value: 0.18 }
        Anello { label: "RAM"; value: 0.42 }
        Anello { label: "Disco"; value: c.d.disks.length ? c.d.disks[0].used : 0.3 }
    }
    Column {
        visible: c.kind === "reminders"
        x: 14; y: 36; spacing: 10; width: parent.width - 28
        Repeater {
            model: c.d.reminders.length ? c.d.reminders : ["Nessun promemoria"]
            Row {
                spacing: 10
                Rectangle { visible: c.d.reminders.length > 0; width: 18; height: 18; radius: 6; color: "transparent"; border.width: 2; border.color: c.ink2 }
                Text { text: modelData; color: c.ink; font.pixelSize: 13; width: 230; elide: Text.ElideRight }
            }
        }
    }
    Row {
        visible: c.kind === "music"
        anchors.verticalCenter: parent.verticalCenter; x: 16; spacing: 14
        Rectangle {
            width: 76; height: 76; radius: 14
            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#f97316" } GradientStop { position: 0.55; color: "#db2777" } GradientStop { position: 1; color: "#4f46e5" } }
            Tratto { anchors.centerIn: parent; kind: "note"; size: 28 }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: 3
            Text { text: "Musica"; color: c.ink; font.pixelSize: 14; font.weight: Font.DemiBold }
            Text { text: "Il brano in riproduzione"; color: c.ink2; font.pixelSize: 12 }
        }
    }
    Anello { visible: c.kind === "battery"; size: 78; anchors.horizontalCenter: parent.horizontalCenter; y: 38; value: c.d.battery < 0 ? -1 : c.d.battery / 100 }
    Column {
        visible: c.kind === "disks"
        x: 16; y: 34; width: parent.width - 32; spacing: 6
        Repeater {
            model: c.d.disks
            Column {
                width: parent.width; spacing: 5
                Text { text: modelData.name + " · " + modelData.free + " GB liberi"; color: c.ink; font.pixelSize: 12 }
                Rectangle { width: parent.width; height: 5; radius: 2.5; color: c.ed.line
                    Rectangle { height: 5; radius: 2.5; width: parent.width * modelData.used; color: c.ed.accent } }
            }
        }
    }
}
