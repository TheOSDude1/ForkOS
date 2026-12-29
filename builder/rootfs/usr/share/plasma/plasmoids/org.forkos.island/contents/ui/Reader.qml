// Legge l'uscita di un comando (caricato con un Loader, vedi IslandPrefs.qml).
import QtQuick
import org.kde.plasma.plasma5support as P5Support

P5Support.DataSource {
    id: r
    engine: "executable"
    connectedSources: []
    property var waiting: ({})
    function read(cmd, done) { waiting[cmd] = done; connectSource(cmd); }
    onNewData: (source, data) => {
        disconnectSource(source);
        var f = waiting[source];
        delete waiting[source];
        if (f) f(data["stdout"] || "");
    }
}
