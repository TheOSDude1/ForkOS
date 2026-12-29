// Una misura del computer. I sensori di KDE coprono quasi tutto; ventole e
// batteria si leggono dal kernel (il nome del sensore cambia a ogni computer).
import QtQuick
import QtQuick.Layouts
import org.kde.ksysguard.sensors as Sensors

Kv {
    id: m
    property string kind: "cpu"
    accent: island ? island.barColor : "#2563EB"
    readonly property var ids: ({ cpu: ["cpu/all/usage", ""], gpu: ["gpu/all/usage", ""], ram: ["memory/physical/used", "memory/physical/total"],
                                  temp: ["cpu/all/averageTemperature", ""], disk: ["disk/all/used", "disk/all/total"], net: ["network/all/download", ""] })
    Sensors.Sensor { id: a; sensorId: m.ids[m.kind] ? m.ids[m.kind][0] : ""; updateRateLimit: 1500 }
    Sensors.Sensor { id: b; sensorId: m.ids[m.kind] ? m.ids[m.kind][1] : ""; updateRateLimit: 10000 }
    readonly property real v: Number(a.value) || 0
    readonly property real tot: Number(b.value) || 0
    property real raw: -1               // ventole (giri/min) o batteria (%)
    readonly property string cmd: kind === "fan" ? "sh -c 'cat /sys/class/hwmon/hwmon*/fan*_input 2>/dev/null | sort -rn | head -1; echo'"
                                : kind === "batt" ? "sh -c 'cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1; echo'" : ""
    Loader { id: runner; active: m.cmd !== ""; source: "Reader.qml" }
    Timer { interval: 3000; repeat: true; running: m.cmd !== ""; triggeredOnStart: true; onTriggered: if (runner.item) runner.item.read(m.cmd, (t) => { m.raw = t.trim() === "" ? -1 : Number(t); }) }

    function num(n, d) { return Number(n).toLocaleString(Qt.locale("it_IT"), "f", d); }
    function size(n) { return n >= 1e12 ? num(n / 1e12, 1) + " TB" : n >= 1e9 ? num(n / 1e9, n >= 1e11 ? 0 : 1) + " GB" : n >= 1e6 ? num(n / 1e6, 1) + " MB" : num(n / 1e3, 0) + " kB"; }

    title: ({ cpu: "Processore", gpu: "Grafica", ram: "Memoria", temp: "Temperatura", fan: "Ventole", disk: "Disco", net: "Rete", batt: "Batteria" })[kind] || ""
    value: kind === "cpu" ? Math.round(v) + "%"
         : kind === "gpu" ? (a.value === undefined ? "—" : Math.round(v) + "%")
         : kind === "ram" ? num(v / 1073741824, 1) + " GB"
         : kind === "temp" ? (v > 0 ? Math.round(v) + " °C" : "—")
         : kind === "disk" ? size(v)
         : kind === "net" ? size(v) + "/s"
         : raw < 0 ? "—" : kind === "fan" ? raw + " g/m" : raw + "%"
    bar: kind === "cpu" || kind === "gpu" ? v / 100
       : kind === "ram" || kind === "disk" ? (tot > 0 ? v / tot : 0)
       : kind === "temp" ? v / 100
       : kind === "net" ? Math.min(1, v / 12.5e6)
       : kind === "fan" ? Math.max(0, raw) / 5000 : Math.max(0, raw) / 100
}
