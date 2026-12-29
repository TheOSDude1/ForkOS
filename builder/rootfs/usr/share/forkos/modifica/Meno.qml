// Pulsante rotondo "−" per togliere un elemento.
import QtQuick

Rectangle {
    signal clicked()
    width: 22; height: 22; radius: 11; z: 5
    color: ma.containsMouse ? "#ffffff" : "#d7dbe3"
    scale: ma.pressed ? 0.88 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    Rectangle { anchors.centerIn: parent; width: 10; height: 2.4; radius: 1.2; color: "#15171c" }
    MouseArea { id: ma; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; onClicked: parent.clicked() }
}
