// Un'app o una cartella nella griglia: clic, tasto destro, trascinamento.
import QtQuick
import org.kde.kirigami as Kirigami

MouseArea {
    id: cell
    property var entry
    property bool current: false
    property bool pressable: true
    property bool canArrange: true          // non nei risultati della ricerca
    signal activated()
    signal menuWanted(real x, real y)
    signal droppedOn(string id, int where)  // -1 prima, 0 sopra, 1 dopo
    readonly property bool isFolder: !!entry && !!entry.folder
    property point start
    property int over: -2                   // dove si trova ciò che si sta trascinando

    enabled: pressable
    hoverEnabled: true
    preventStealing: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onPressed: (m) => start = Qt.point(m.x, m.y)
    onClicked: (m) => m.button === Qt.RightButton ? menuWanted(m.x, m.y) : activated()
    onPositionChanged: (m) => {
        if (!(pressedButtons & Qt.LeftButton) || grabbing || Drag.active || Math.abs(m.x - start.x) + Math.abs(m.y - start.y) < 12) return;
        // trascinamento vero (Automatic): funziona nella griglia e fuori, sulla dock
        grabbing = true;
        tile.grabToImage((r) => {
            cell.grabbing = false;
            if (!cell.pressed) return;
            cell.Drag.imageSource = r.url;
            cell.Drag.active = true;
        }, Qt.size(tile.width, tile.height));
    }
    property bool grabbing: false
    Drag.dragType: Drag.Automatic
    Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
    Drag.hotSpot: Qt.point(24, 24)
    Drag.mimeData: isFolder || !entry ? ({ "application/x-forkos-app": entry ? entry.id : "" })
                                      : ({ "application/x-forkos-app": entry.id, "text/uri-list": "file://" + encodeURI(entry.file) })
    Drag.onDragFinished: Drag.active = false

    DropArea {
        anchors.fill: parent
        enabled: cell.canArrange
        keys: ["application/x-forkos-app"]
        function where(x) { return x < width * 0.24 ? -1 : x > width * 0.76 ? 1 : 0; }
        onPositionChanged: (d) => cell.over = where(d.x)
        onExited: cell.over = -2
        onDropped: (d) => {
            var id = d.getDataAsString("application/x-forkos-app"), w = where(d.x);
            cell.over = -2;
            d.accept(Qt.CopyAction);
            // una cartella non entra in un'altra: si sposta soltanto
            if (id !== "" && id !== cell.entry.id) Qt.callLater(cell.droppedOn, id, id.indexOf("cartella:") === 0 && w === 0 ? 1 : w);
        }
    }

    Rectangle {
        anchors.fill: parent; anchors.margins: 3
        radius: 14
        color: Kirigami.Theme.highlightColor
        opacity: cell.over === 0 ? 0.4 : cell.containsMouse || cell.current ? 0.16 : 0
        scale: cell.over === 0 ? 1.04 : 1
        Behavior on opacity { NumberAnimation { duration: 100 } }
    }
    Rectangle {     // riga: verrà messa prima o dopo
        visible: cell.over === -1 || cell.over === 1
        width: 3; height: 56; radius: 1.5; y: 12
        x: cell.over === -1 ? 0 : cell.width - 3
        color: Kirigami.Theme.highlightColor
    }
    Item {
        id: tile
        anchors.horizontalCenter: parent.horizontalCenter
        y: 10
        width: 48; height: 48
        scale: cell.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: 120 } }
        Kirigami.Icon { anchors.fill: parent; visible: !cell.isFolder; source: cell.entry && !cell.isFolder ? cell.entry.icon : "" }
        Rectangle {
            visible: cell.isFolder
            anchors.fill: parent; radius: 13
            color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.14)
            Grid {
                anchors.centerIn: parent
                columns: 2; spacing: 4
                Repeater {
                    model: cell.isFolder ? cell.entry.items.slice(0, 4) : []
                    Kirigami.Icon { width: 17; height: 17; source: modelData.icon }
                }
            }
        }
    }
    Text {
        anchors.top: tile.bottom; anchors.topMargin: 6
        anchors.left: parent.left; anchors.right: parent.right
        anchors.leftMargin: 4; anchors.rightMargin: 4
        horizontalAlignment: Text.AlignHCenter
        text: cell.entry ? cell.entry.name : ""
        elide: Text.ElideRight
        maximumLineCount: 2
        wrapMode: Text.Wrap
        font.pixelSize: 12
        color: Kirigami.Theme.textColor
    }
}
