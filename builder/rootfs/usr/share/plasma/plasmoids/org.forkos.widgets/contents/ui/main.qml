/*
 * Widget ForkOS (GPL-3.0-or-later): un widget del desktop. Quale mostrare lo dice
 * "kind"; posizioni, aggiunte e rimozioni le fa la modalità modifica
 * (forkos-modifica widget), che si apre anche col tasto destro.
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property color ink: dark ? "#eceef3" : "#15171c"
    readonly property color ink2: dark ? "#99a0ad" : "#5d6472"
    readonly property color glass: dark ? Qt.rgba(32/255, 35/255, 43/255, 0.72) : Qt.rgba(252/255, 252/255, 254/255, 0.76)
    readonly property color line: dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0.06, 0.08, 0.12, 0.10)

    Loader { id: runner; source: "Runner.qml" }
    function run(cmd) { if (runner.item) runner.item.run(cmd); }

    readonly property string kind: Plasmoid.configuration.kind || "clock"
    readonly property var cards: ({ clock: "ClockCard", weather: "WeatherCard", calendar: "CalendarCard", system: "SystemCard",
                                    reminders: "RemindersCard", music: "MusicCard", battery: "BatteryCard", disks: "DisksCard" })
    readonly property bool small: kind === "weather" || kind === "calendar" || kind === "battery"

    // ---------- tasto destro ----------
    Loader {
        id: hook
        source: "EditHook.qml"
        onLoaded: { item.what = "widget"; item.label = "Modifica widget"; item.run.connect(root.run); }
        onStatusChanged: if (status === Loader.Error) console.warn("forkos-widgets: menu ForkOS non caricato")
    }
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: "Modifica widget"; icon.name: "document-edit"
            onTriggered: if (hook.item) hook.item.edit("widget")
        },
        PlasmaCore.Action {
            text: "Rimuovi widget"; icon.name: "edit-delete-remove"
            onTriggered: root.run("setsid -f /usr/libexec/forkos/forkos-desktop widget-remove " + root.kind + " >/dev/null 2>&1")
        }
    ]
    // le voci di KDE equivalenti ("Configura…", "Alternative…", "Rimuovi…")
    function hideKde() {
        var l = ["configure", "alternatives", "remove"];
        for (var i = 0; i < l.length; i++) {
            var a = Plasmoid.internalAction(l[i]);
            if (a) { a.visible = false; a.enabled = false; }
        }
    }
    Timer { interval: 1500; running: true; onTriggered: root.hideKde() }
    Component.onCompleted: hideKde()

    fullRepresentation: Item {
        Layout.preferredWidth: root.small ? 144 : 304
        Layout.preferredHeight: root.kind === "clock" ? 128 : root.kind === "reminders" ? 176 : root.small ? 144 : 112
        Layout.minimumWidth: 100
        Layout.minimumHeight: 80
        Loader {
            anchors.fill: parent
            source: (root.cards[root.kind] || "ClockCard") + ".qml"
            onLoaded: item.w = root
        }
    }
}
