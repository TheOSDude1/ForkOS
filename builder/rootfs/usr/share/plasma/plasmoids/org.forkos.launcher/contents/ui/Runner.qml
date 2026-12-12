// Esegue comandi (aprire app, spegnere, ecc.). Caricato con un Loader: se il
// modulo di Plasma cambiasse, il widget resta visibile.
import QtQuick
import org.kde.plasma.plasma5support as P5Support

P5Support.DataSource {
    id: runner
    engine: "executable"
    connectedSources: []
    signal output(string cmd, string stdout)
    onNewData: (source, data) => {
        runner.output(source, data["stdout"] || "");
        disconnectSource(source);
    }
    function run(cmd) { connectSource(cmd); }
}
