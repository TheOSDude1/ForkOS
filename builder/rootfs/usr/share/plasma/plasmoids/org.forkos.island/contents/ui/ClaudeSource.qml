// Stato di Claude Code per la Fork Island: lo scrive /usr/libexec/forkos/forkos-claude-hook
// (chiamato da Claude Code) in $XDG_RUNTIME_DIR/forkos/claude.json. Letto ogni secondo.
// Se gli hook non vengono chiamati (es. dall'app di Claude) vale claude-log.json,
// che forkos-stato ricava dai registri delle conversazioni.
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
    readonly property string cmd: "d=\"${XDG_RUNTIME_DIR:-/tmp/forkos-$(id -u)}/forkos\"; cat \"$d/claude.json\" 2>/dev/null; echo; cat \"$d/claude-log.json\" 2>/dev/null; echo"
    // hook e registro raccontano la stessa cosa: si sceglie quello giusto
    function pick(hook, log) {
        var h = hook.show || { state: "idle" }, l = log.show || { state: "idle" };
        function busy(s) { return s.state === "run" || s.state === "wait"; }
        if (busy(h) && !(l.state === "done" && (l.end || 0) > (h.start || 0))) return hook;
        if (busy(l) && !(h.state === "done" && (h.end || 0) > (l.start || 0))) return log;
        return (l.end || 0) > (h.end || 0) ? log : hook;
    }
    function parse(t) { try { return JSON.parse(t) || {}; } catch (e) { return {}; } }
    P5Support.DataSource {
        id: ds
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            var t = (data["stdout"] || "").split("\n");
            var j = src.pick(src.parse(t[0]), src.parse(t[1])), s = j.show || {};
            src.start = s.start || 0;
            src.end = s.end || 0;
            src.cwd = s.cwd || "";
            src.running = j.running || 0;
            src.state = s.state || "idle";
        }
    }
    Timer { interval: 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: ds.connectSource(src.cmd) }
}
