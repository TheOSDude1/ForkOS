// Orologio grande sul desktop (bianco con ombra leggera, come nel mockup).
import QtQuick
import QtQuick.Effects

Item {
    id: c
    property var w
    property date now: new Date()
    implicitHeight: col.implicitHeight + 4
    Timer { interval: 1000; running: true; repeat: true; onTriggered: c.now = new Date() }
    Column {
        id: col
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.8; shadowColor: Qt.rgba(0, 0, 0, 0.35); shadowVerticalOffset: 1; shadowHorizontalOffset: 0 }
        Text {
            text: Qt.formatTime(c.now, "HH:mm")
            color: "white"; font.pixelSize: 64; font.weight: Font.Light; font.letterSpacing: -2
        }
        Text {
            text: { var s = c.now.toLocaleDateString(Qt.locale("it_IT"), "dddd d MMMM"); return s.charAt(0).toUpperCase() + s.slice(1); }
            color: "white"; font.pixelSize: 16; font.weight: Font.Medium
        }
    }
}
