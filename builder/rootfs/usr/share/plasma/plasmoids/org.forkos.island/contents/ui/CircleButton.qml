// Pulsante rotondo dell'isola (40 px, o 48 px bianco per l'azione principale).
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: btn
    property string icon: ""
    property string label: ""
    property bool primary: false
    signal clicked()
    width: label !== "" ? labelText.implicitWidth + 28 : (primary ? 48 : 40)
    height: primary ? 48 : 40
    radius: height / 2
    color: primary ? "#ffffff" : (area.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.10))
    Kirigami.Icon {
        anchors.centerIn: parent
        visible: btn.icon !== ""
        source: btn.icon
        isMask: true
        color: btn.primary ? "#0a0b0e" : "#ffffff"
        width: 18; height: 18
    }
    Text {
        id: labelText
        anchors.centerIn: parent
        visible: btn.label !== ""
        text: btn.label
        color: "#ffffff"
        font.pixelSize: 13
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
