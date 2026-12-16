// Stato di Claude Code per la Fork Island: lo scrive /usr/libexec/forkos/forkos-claude-hook
// (chiamato da Claude Code) in $XDG_RUNTIME_DIR/forkos/claude.json. Letto ogni secondo.
// Caricato con un Loader: se il modulo di Plasma cambiasse, l'isola funziona senza Claude.
import QtQuick
import org.kde.plasma.plasma5support as P5Support

Item {
    id: src
    property string state: "idle"        // idle | run | wait | done
    property double start: 0             // ms
    property double end: 0
    property string cwd: ""
    property int running: 0
    readonly property string cmd: "cat \"${XDG_RUNTIME_DIR:-/tmp/forkos-$(id -u)}/forkos/claude.json\" 2>/dev/null; echo"
    P5Support.DataSource {
        id: ds
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            var t = (data["stdout"] || "").trim();
            if (t === "") { src.state = "idle"; return; }
            try {
                var j = JSON.parse(t), s = j.show || {};
                src.start = s.start || 0;
                src.end = s.end || 0;
                src.cwd = s.cwd || "";
                src.running = j.running || 0;
                src.state = s.state || "idle";
            } catch (e) { }
        }
    }
    Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: ds.connectSource(src.cmd) }
}
