// Cartella aperta sopra la griglia: nome modificabile e le sue app.
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Item {
    id: fv
    property var folder: null
    z: 5
    signal closed()
    signal renamed(string name)
    signal launched(string file)
    signal menuWanted(var e, Item item, real x, real y)
    readonly property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    visible: folder !== null
    property string shownId: ""
    onFolderChanged: {
        if (!folder) { shownId = ""; return; }
        if (folder.id === shownId) return;          // è cambiato solo il contenuto
        shownId = folder.id;
        nameField.text = folder.name;
        nameField.forceActiveFocus(); nameField.selectAll();
        pop.restart();
    }
    MouseArea {     // un clic fuori la chiude
        parent: fv.parent; anchors.fill: parent; z: fv.z - 1
        visible: fv.visible
        acceptedButtons: Qt.AllButtons
        onClicked: { fv.renamed(nameField.text); fv.closed(); }
    }
    Rectangle {
        id: box
        anchors.fill: parent
        radius: 22
        color: fv.dark ? "#2b2f39" : "#f6f7fb"
        border.width: 1; border.color: fv.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0.06, 0.08, 0.12, 0.14)
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        ParallelAnimation {
            id: pop
            NumberAnimation { target: box; property: "scale"; from: 0.9; to: 1; duration: 200; easing.type: Easing.OutBack }
            NumberAnimation { target: box; property: "opacity"; from: 0; to: 1; duration: 130 }
        }
        QQC2.TextField {
            id: nameField
            anchors.horizontalCenter: parent.horizontalCenter; y: 12
            width: 280; height: 34
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 17; font.weight: Font.DemiBold
            color: Kirigami.Theme.textColor
            background: Rectangle { radius: 10; color: Kirigami.Theme.textColor; opacity: nameField.activeFocus ? 0.09 : 0 }
            onAccepted: { fv.renamed(text); fv.closed(); }
            onEditingFinished: if (fv.folder) fv.renamed(text)
        }
        GridView {
            id: g
            anchors.fill: parent; anchors.margins: 14; anchors.topMargin: 56
            clip: true
            cellWidth: Math.floor(width / 5); cellHeight: 96
            boundsBehavior: Flickable.StopAtBounds
            model: fv.folder ? fv.folder.items : []
            delegate: AppCell {
                width: g.cellWidth; height: g.cellHeight
                entry: modelData
                canArrange: false
                onActivated: fv.launched(modelData.file)
                onMenuWanted: (x, y) => fv.menuWanted(modelData, this, x, y)
            }
        }
    }
}
