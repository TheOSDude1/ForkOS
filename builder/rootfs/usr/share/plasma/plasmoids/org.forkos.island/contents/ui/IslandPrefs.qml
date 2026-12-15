// Opzioni di Fork Island scelte nelle Impostazioni ForkOS (~/.config/forkosrc,
// gruppo [Island]). Lette ogni 2 secondi: le modifiche si vedono subito.
// Caricato con un Loader: se il modulo di Plasma cambiasse, l'isola funziona
// con le opzioni predefinite.
import QtQuick
import org.kde.plasma.plasma5support as P5Support

Item {
    property var values: ({})
    readonly property string cmd: "sed -n '/^\\[Island\\]/,/^\\[/p' \"$HOME/.config/forkosrc\" 2>/dev/null; echo"
    P5Support.DataSource {
        id: src
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            var v = {}, lines = (data["stdout"] || "").split("\n");
            for (var i = 0; i < lines.length; i++) {
                var m = lines[i].match(/^\s*([A-Za-z]+)\s*=\s*(.*?)\s*$/);
                if (m) v[m[1]] = m[2];
            }
            if (JSON.stringify(v) !== JSON.stringify(values)) values = v;
            disconnectSource(source);
        }
    }
    Timer { interval: 2000; repeat: true; running: true; triggeredOnStart: true; onTriggered: src.connectSource(cmd) }
}
