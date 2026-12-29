// Pulsante rotondo dell'isola (40 px, o 48 px bianco per l'azione principale).
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: btn
    property string icon: ""
    property string label: ""
    property bool primary: false
    property var island                 // per i colori con uno sfondo chiaro
    readonly property bool light: !!island && !!island.lightIsland
    readonly property color ink: light ? "#15171c" : "#ffffff"
    signal clicked()
    width: label !== "" ? labelText.implicitWidth + 28 : (primary ? 48 : 40)
    height: primary ? 48 : 40
    radius: height / 2
    color: primary ? ink : Qt.rgba(ink.r, ink.g, ink.b, area.containsMouse ? 0.18 : 0.10)
    Kirigami.Icon {
        anchors.centerIn: parent
        visible: btn.icon !== ""
        source: btn.icon
        isMask: true
        color: btn.primary ? (btn.light ? "#ffffff" : "#0a0b0e") : btn.ink
        width: 18; height: 18
    }
    Text {
        id: labelText
        anchors.centerIn: parent
        visible: btn.label !== ""
        text: btn.label
        color: btn.ink
        font.pixelSize: 13
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.ArrowCursor
        onClicked: btn.clicked()
    }
}
