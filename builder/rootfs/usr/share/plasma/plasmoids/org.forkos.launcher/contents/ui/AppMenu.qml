// Menu del tasto destro su un'app o una cartella del menu Applicazioni.
import QtQuick
import org.kde.kirigami as Kirigami

MouseArea {
    id: m
    z: 10
    property var entry
    property string folder: ""          // cartella aperta che contiene l'app
    property string dockWord: "dock"
    property var pins: []
    signal opened(var e)
    signal pinned(string id, bool on)
    signal folderWanted(string id)
    signal dissolved(string id)
    signal takenOut(string folder, string id)
    visible: false
    acceptedButtons: Qt.AllButtons
    onPressed: visible = false          // un clic fuori lo chiude

    readonly property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    readonly property bool pinnedNow: !!entry && !entry.folder && pins.indexOf(entry.id) >= 0
    readonly property var rows: {
        if (!entry) return [];
        if (entry.folder) return [["open", "Apri e rinomina", "document-edit"], ["dissolve", "Sciogli la cartella", "edit-delete-remove"]];
        var r = [["open", "Apri", "document-open"],
                 pinnedNow ? ["unpin", "Rimuovi dalla " + dockWord, "window-unpin"]
                           : ["pin", "Aggiungi alla " + dockWord, "window-pin"]];
        r.push(folder !== "" ? ["out", "Togli dalla cartella", "edit-delete-remove"] : ["folder", "Crea cartella", "folder-new"]);
        return r;
    }
    function openFor(e, inFolder, p) {
        entry = e; folder = inFolder;
        box.x = Math.max(4, Math.min(width - box.width - 4, p.x));
        box.y = Math.max(4, Math.min(height - box.height - 4, p.y));
        visible = true;
        pop.restart();
    }
    function pick(what) {
        visible = false;
        if (what === "open") opened(entry);
        else if (what === "pin") pinned(entry.id, true);
        else if (what === "unpin") pinned(entry.id, false);
        else if (what === "folder") folderWanted(entry.id);
        else if (what === "dissolve") dissolved(entry.id);
        else if (what === "out") takenOut(folder, entry.id);
    }

    Rectangle {
        id: box
        width: 214; height: col.implicitHeight + 12
        radius: 18
        color: m.dark ? "#272b34" : "#fcfcfe"
        border.width: 1; border.color: m.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0.06, 0.08, 0.12, 0.14)
        ParallelAnimation {
            id: pop
            NumberAnimation { target: box; property: "scale"; from: 0.94; to: 1; duration: 120; easing.type: Easing.OutCubic }
            NumberAnimation { target: box; property: "opacity"; from: 0; to: 1; duration: 100 }
        }
        Column {
            id: col
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: m.rows
                Rectangle {
                    width: col.width; height: 34; radius: 12
                    color: ra.containsMouse ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.11) : "transparent"
                    Kirigami.Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; source: modelData[2] + "-symbolic"; fallback: modelData[2]; isMask: true; color: Kirigami.Theme.textColor }
                    Text { x: 36; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; color: Kirigami.Theme.textColor; font.pixelSize: 13 }
                    MouseArea { id: ra; anchors.fill: parent; hoverEnabled: true; onClicked: m.pick(modelData[0]) }
                }
            }
        }
    }
}
