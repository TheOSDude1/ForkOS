// Dischi montati con lo spazio libero (i primi tre). Un clic apre il disco.
import QtQuick
import QtQuick.Layouts

Card {
    id: card
    property var disks: []
    readonly property string cmd: "df -B1 --output=size,avail,target -x tmpfs -x devtmpfs -x efivarfs -x squashfs -x iso9660"
    function gb(n) { return n >= 1e12 ? (n / 1e12).toLocaleString(Qt.locale("it_IT"), "f", 1) + " TB" : Math.round(n / 1e9) + " GB"; }
    Loader { id: runner; source: "Runner.qml" }
    Timer { interval: 20000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (runner.item) runner.item.run(card.cmd) }
    Connections {
        target: runner.item
        ignoreUnknownSignals: true
        function onOutput(cmd, out) {
            if (cmd !== card.cmd) return;
            var r = [], l = out.split("\n");
            for (var i = 1; i < l.length; i++) {
                var m = l[i].match(/^\s*(\d+)\s+(\d+)\s+(\/.*)$/);
                if (!m || !(m[3] === "/" || m[3] === "/home" || /^\/(media|mnt|run\/media)\//.test(m[3])) || Number(m[1]) <= 0) continue;
                r.push({ path: m[3], name: m[3] === "/" ? "Sistema" : m[3] === "/home" ? "Home" : m[3].split("/").pop(), size: Number(m[1]), free: Number(m[2]) });
            }
            card.disks = r.slice(0, 3);
        }
    }
    ColumnLayout {
        anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16; anchors.topMargin: 10; anchors.bottomMargin: 10
        spacing: 4
        Text { text: "Dischi"; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 11; font.weight: Font.Medium }
        Repeater {
            model: card.disks
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                RowLayout {
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight; color: card.w ? card.w.ink : "black"; font.pixelSize: 12 }
                    Text { text: card.gb(modelData.free) + " liberi"; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 11 }
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 4; radius: 2
                    color: card.w ? card.w.line : "gray"
                    Rectangle {
                        readonly property real used: 1 - modelData.free / modelData.size
                        height: 4; radius: 2; width: Math.max(4, parent.width * used)
                        color: used > 0.92 ? "#FF453A" : (card.w ? card.w.accent : "#2563EB")
                    }
                }
                TapHandler { onTapped: runner.item.run("xdg-open '" + modelData.path.replace(/'/g, "'\\''") + "'") }
            }
        }
        Item { Layout.fillHeight: true }
    }
}
