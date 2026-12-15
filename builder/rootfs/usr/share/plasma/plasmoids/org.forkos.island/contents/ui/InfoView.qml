// Isola grande a riposo: stato del sistema e avvio rapido del timer.
import QtQuick
import QtQuick.Layouts
import org.kde.ksysguard.sensors as Sensors

ColumnLayout {
    id: info
    property var island
    spacing: 12

    Sensors.Sensor { id: cpuTemp; sensorId: "cpu/all/averageTemperature"; updateRateLimit: 2000 }
    Sensors.Sensor { id: gpuTemp; sensorId: "gpu/gpu0/temperature"; updateRateLimit: 2000 }
    Sensors.Sensor { id: cpuUse; sensorId: "cpu/all/usage"; updateRateLimit: 1000 }
    Sensors.Sensor { id: memUsed; sensorId: "memory/physical/used"; updateRateLimit: 2000 }
    Sensors.Sensor { id: memTotal; sensorId: "memory/physical/total"; updateRateLimit: 10000 }

    function temp(s) { return (s.value !== undefined && s.value > 0) ? Math.round(s.value) + " °C" : "—"; }
    function gb(v) { return (v / 1073741824).toLocaleString(Qt.locale("it_IT"), "f", 1); }

    Text { text: "Sistema"; visible: info.island.showSystem; color: info.island.textColor; font.pixelSize: 15; font.weight: Font.DemiBold }

    GridLayout {
        visible: info.island.showSystem
        columns: 2; columnSpacing: 18; rowSpacing: 10
        Layout.fillWidth: true
        Kv { title: "Temp. CPU"; value: info.temp(cpuTemp) }
        Kv { title: "Temp. GPU"; value: info.temp(gpuTemp) }
        Kv { title: "CPU " + Math.round(cpuUse.value || 0) + "%"; bar: (cpuUse.value || 0) / 100; accent: info.island.accent }
        Kv {
            title: "RAM " + (memTotal.value > 0 ? info.gb(memUsed.value) + " / " + info.gb(memTotal.value) + " GB" : "")
            bar: memTotal.value > 0 ? memUsed.value / memTotal.value : 0
            accent: info.island.accent
        }
    }

    RowLayout {
        spacing: 8
        visible: info.island.showQuick && info.island.showTimer
        Text { text: "Timer"; color: info.island.subColor; font.pixelSize: 12; Layout.rightMargin: 4 }
        Repeater {
            model: [1, 5, 10, 25]
            CircleButton {
                label: modelData + " min"
                onClicked: info.island.startTimer(modelData)
            }
        }
    }
    Text {
        visible: !info.island.showSystem && !(info.island.showQuick && info.island.showTimer)
        text: "Scegli cosa mostrare qui in Impostazioni → Fork Island"
        color: info.island.subColor; font.pixelSize: 12
        wrapMode: Text.Wrap; Layout.fillWidth: true
    }
}
