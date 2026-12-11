// Barra di avanzamento "ondulata": la parte già ascoltata oscilla mentre la musica suona.
import QtQuick

Canvas {
    id: wave
    property real progress: 0      // 0..1
    property bool playing: false
    property color color: "#2563EB"
    property real phase: 0
    height: 16

    onProgressChanged: requestPaint()
    onPlayingChanged: requestPaint()
    onColorChanged: requestPaint()
    onPhaseChanged: requestPaint()

    Timer {
        interval: 33; repeat: true
        running: wave.playing && wave.visible
        onTriggered: wave.phase += 0.12
    }

    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        var mid = height / 2, w = width - 4;
        var p = 2 + Math.max(0, Math.min(1, progress)) * w;
        var amp = playing ? 3 : 0;
        ctx.lineCap = "round";
        ctx.lineWidth = 3.5;
        ctx.strokeStyle = color;
        ctx.beginPath();
        ctx.moveTo(2, mid);
        for (var x = 2; x <= p; x += 2)
            ctx.lineTo(x, mid + Math.sin(x / 5 + phase) * amp);
        ctx.stroke();
        ctx.lineWidth = 3;
        ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.18);
        ctx.beginPath();
        ctx.moveTo(Math.min(p + 6, width - 2), mid);
        ctx.lineTo(width - 2, mid);
        ctx.stroke();
    }
}
