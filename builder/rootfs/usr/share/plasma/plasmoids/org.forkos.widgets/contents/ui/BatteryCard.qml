// Batteria: percentuale, stato e anello che si colora quando è scarica.
import QtQuick

Card {
    id: card
    property int level: -1
    property string status: ""
    readonly property string cmd: "sh -c 'cat /sys/class/power_supply/BAT*/capacity /sys/class/power_supply/BAT*/status 2>/dev/null; echo'"
    readonly property color tone: status === "Charging" ? "#34C759" : level >= 0 && level <= 10 ? "#FF453A" : level >= 0 && level <= 20 ? "#FDBC2F" : (w ? w.accent : "#2563EB")
    Loader { id: runner; source: "Runner.qml" }
    Timer { interval: 15000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (runner.item) runner.item.run(card.cmd) }
    Connections {
        target: runner.item
        ignoreUnknownSignals: true
        function onOutput(cmd, out) {
            if (cmd !== card.cmd) return;
            var l = out.split("\n").filter(x => x.trim() !== ""), n = l.filter(x => /^\d+$/.test(x));
            if (!n.length) { card.level = -1; return; }
            card.level = Math.round(n.reduce((a, b) => a + Number(b), 0) / n.length);
            card.status = l.indexOf("Charging") >= 0 ? "Charging" : (l[l.length - 1] || "");
        }
    }
    Text { x: 14; y: 10; text: "Batteria"; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 11; font.weight: Font.Medium }
    Canvas {
        id: ring
        anchors.horizontalCenter: parent.horizontalCenter; y: 32
        width: 76; height: 76
        property real shown: Math.max(0, card.level) / 100
        property color tone: card.tone
        Behavior on shown { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        onShownChanged: requestPaint()
        onToneChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset();
            c.lineWidth = 7; c.lineCap = "round";
            c.strokeStyle = card.w && card.w.dark ? "rgba(255,255,255,0.12)" : "rgba(15,20,30,0.10)";
            c.beginPath(); c.arc(38, 38, 33, 0, 2 * Math.PI); c.stroke();
            if (shown > 0.001) {
                c.strokeStyle = tone;
                c.beginPath(); c.arc(38, 38, 33, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * shown); c.stroke();
            }
        }
        Text { anchors.centerIn: parent; text: card.level >= 0 ? card.level + "%" : "—"; color: card.w ? card.w.ink : "black"; font.pixelSize: 19; font.weight: Font.DemiBold }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter; y: 116
        text: card.level < 0 ? "Nessuna batteria" : card.status === "Charging" ? "In carica" : card.status === "Full" ? "Carica" : card.status === "Not charging" ? "Collegata" : "A batteria"
        color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 11
    }
}
