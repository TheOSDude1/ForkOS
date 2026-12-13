// Card vetro del mockup (raggio 20, bordo sottile).
import QtQuick

Rectangle {
    property var w
    radius: 20
    color: w ? w.glass : "transparent"
    border.width: 1
    border.color: w ? w.line : "transparent"
}
