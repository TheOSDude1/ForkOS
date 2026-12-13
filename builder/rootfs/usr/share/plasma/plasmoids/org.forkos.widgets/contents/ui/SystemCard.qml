// Sistema: anelli di CPU, RAM e disco (sensori di KDE).
import QtQuick
import QtQuick.Layouts
import org.kde.ksysguard.sensors as Sensors

Card {
    id: card
    implicitHeight: 112
    Sensors.Sensor { id: cpu; sensorId: "cpu/all/usage"; updateRateLimit: 2000 }
    Sensors.Sensor { id: memUsed; sensorId: "memory/physical/used"; updateRateLimit: 3000 }
    Sensors.Sensor { id: memTotal; sensorId: "memory/physical/total"; updateRateLimit: 30000 }
    Sensors.Sensor { id: diskUsed; sensorId: "disk/all/used"; updateRateLimit: 30000 }
    Sensors.Sensor { id: diskTotal; sensorId: "disk/all/total"; updateRateLimit: 60000 }
    function frac(a, b) { return b > 0 ? Math.max(0, Math.min(1, a / b)) : 0; }

    Text { x: 16; y: 12; text: "Sistema"; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 11; font.weight: Font.Medium }
    RowLayout {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.leftMargin: 16; anchors.rightMargin: 16; anchors.bottomMargin: 10
        Ring { w: card.w; label: "CPU"; value: (cpu.value || 0) / 100 }
        Item { Layout.fillWidth: true }
        Ring { w: card.w; label: "RAM"; value: card.frac(memUsed.value || 0, memTotal.value || 0) }
        Item { Layout.fillWidth: true }
        Ring { w: card.w; label: "Disco"; value: card.frac(diskUsed.value || 0, diskTotal.value || 0) }
    }
}
