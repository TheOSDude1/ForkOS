// Tasto destro su barra, dock e desktop: al posto della configurazione di KDE
// ("Mostra configurazione pannello", "Entra in modalità di modifica") si apre la
// modalità modifica di ForkOS (forkos-modifica). Usato da launcher, menu ForkOS e
// widget (gli altri due sono collegamenti a questo file). Caricato con un Loader:
// se Plasma cambiasse, restano le voci di KDE.
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

Item {
    id: hook
    property string what: "barra"               // barra | widget
    property string label: "Modifica barra e dock"
    property bool watchEditMode: false          // uno solo: il launcher, che c'è sempre
    signal run(string cmd)

    // staccato da plasmashell: la modalità modifica ricrea proprio questi pannelli
    function edit(w) { hook.run("setsid -f forkos-modifica " + w + " >/dev/null 2>&1"); }
    function settings(p) { hook.run("setsid -f forkos-impostazioni " + p + " >/dev/null 2>&1"); }

    PlasmaCore.Action {
        id: editAction
        text: hook.label
        icon.name: "document-edit"
        onTriggered: hook.edit(hook.what)
        // Plasma riscrive il testo quando il pannello compare
        onChanged: if (text !== hook.label) text = hook.label
    }
    PlasmaCore.Action {
        id: settingsAction
        text: hook.what === "widget" ? "Impostazioni widget" : "Impostazioni barra e dock"
        icon.name: "configure"
        onTriggered: hook.settings(hook.what)
    }
    function install() {
        var c = Plasmoid.containment;
        if (!c) return;
        var name = hook.what === "widget" ? "desktop edit mode" : "configure";
        if (c.internalAction(name) !== editAction) c.setInternalAction(name, editAction);
        if (c.internalAction("add widgets") !== settingsAction) c.setInternalAction("add widgets", settingsAction);
        // voci di KDE che farebbero la stessa cosa
        var a = c.corona ? c.corona.action("edit mode") : null;
        if (a) a.visible = false;
    }
    // Plasma crea le sue voci anche dopo il caricamento dei widget
    property int tries: 0
    Timer { interval: 1500; running: hook.tries < 6; repeat: true; triggeredOnStart: true; onTriggered: { hook.tries++; hook.install(); } }

    // pressione prolungata su un widget, scorciatoie di KDE…
    Connections {
        target: hook.watchEditMode && Plasmoid.containment ? Plasmoid.containment.corona : null
        ignoreUnknownSignals: true
        function onEditModeChanged() {
            if (!target.editMode) return;
            var co = target;
            Qt.callLater(() => { co.editMode = false; });
            hook.edit("widget");
        }
    }
}
