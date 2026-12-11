// Fine del timer: notifica + suono. Caricato con un Loader (vedi MusicSource.qml).
import QtQuick
import org.kde.plasma.plasma5support as P5Support
import org.kde.notification

Item {
    Notification {
        id: done
        componentName: "plasma_workspace"
        eventId: "notification"
        title: "Timer finito"
        text: "Il tempo impostato in Fork Island è scaduto."
        iconName: "chronometer"
    }
    P5Support.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => disconnectSource(source)
    }
    function ring() {
        done.sendEvent();
        runner.connectSource("pw-play /usr/share/sounds/ocean/stereo/alarm-clock-elapsed.oga"
                             + " || paplay /usr/share/sounds/ocean/stereo/alarm-clock-elapsed.oga");
    }
    function run(cmd) { runner.connectSource(cmd); }
}
