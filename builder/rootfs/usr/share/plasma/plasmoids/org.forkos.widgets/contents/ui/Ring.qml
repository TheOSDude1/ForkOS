// Anello di percentuale (56 px) con etichetta.
import QtQuick

Column {
    id: r
    property var w
    property string label
    property real value: 0
    spacing: 2
    Canvas {
        id: cv
        width: 56; height: 56
        property real shown: r.value
        Behavior on shown { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        onShownChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d"); ctx.reset();
            ctx.lineWidth = 6; ctx.lineCap = "round";
            ctx.strokeStyle = r.w && r.w.dark ? "rgba(255,255,255,0.12)" : "rgba(15,20,30,0.10)";
            ctx.beginPath(); ctx.arc(28, 28, 23, 0, 2 * Math.PI); ctx.stroke();
            if (shown > 0.001) {
                ctx.strokeStyle = r.w ? r.w.accent : "#2563EB";
                ctx.beginPath(); ctx.arc(28, 28, 23, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * shown); ctx.stroke();
            }
        }
        Text {
            anchors.centerIn: parent
            text: Math.round(r.value * 100) + "%"
            color: r.w ? r.w.ink : "black"; font.pixelSize: 12; font.weight: Font.DemiBold
        }
    }
    Text { anchors.horizontalCenter: parent.horizontalCenter; text: r.label; color: r.w ? r.w.ink2 : "gray"; font.pixelSize: 11 }
}
