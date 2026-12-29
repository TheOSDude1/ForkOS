// Isola grande con il timer: tempo rimasto, anello di avanzamento e comandi.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: tv
    property var island
    spacing: 12

    RowLayout {
        Layout.fillWidth: true
        ColumnLayout {
            spacing: 2
            Text { text: tv.island.timerRunning ? "Timer" : "Timer in pausa"; color: tv.island.subColor; font.pixelSize: 12 }
            Text { text: tv.island.fmt(tv.island.timerLeft); color: tv.island.timerColor; font.pixelSize: 44; font.weight: Font.Light }
        }
        Item { Layout.fillWidth: true }
        Canvas {
            id: ring
            width: 70; height: 70
            property real progress: tv.island.timerTotal > 0 ? tv.island.timerLeft / tv.island.timerTotal : 0
            onProgressChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                ctx.lineWidth = 7;
                ctx.lineCap = "round";
                ctx.strokeStyle = tv.island.softColor;
                ctx.beginPath(); ctx.arc(35, 35, 29, 0, 2 * Math.PI); ctx.stroke();
                if (progress > 0) {
                    ctx.strokeStyle = tv.island.timerColor;
                    ctx.beginPath();
                    ctx.arc(35, 35, 29, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * progress);
                    ctx.stroke();
                }
            }
        }
    }
    RowLayout {
        spacing: 10
        CircleButton {
            island: tv.island
            primary: true
            icon: tv.island.timerRunning ? "media-playback-pause" : "media-playback-start"
            onClicked: tv.island.toggleTimer()
        }
        CircleButton { island: tv.island; label: "+1 min"; onClicked: tv.island.addMinute() }
        CircleButton { island: tv.island; icon: "window-close"; onClicked: tv.island.cancelTimer() }
    }
}
