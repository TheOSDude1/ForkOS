// Il tremolio degli elementi modificabili, come su macOS.
import QtQuick

SequentialAnimation {
    id: j
    required property Item item
    property int phase: 0
    property real angle: 1.1
    loops: Animation.Infinite
    NumberAnimation { target: j.item; property: "rotation"; to: j.phase % 2 ? j.angle : -j.angle; duration: 130 + (j.phase % 3) * 14; easing.type: Easing.InOutSine }
    NumberAnimation { target: j.item; property: "rotation"; to: j.phase % 2 ? -j.angle : j.angle; duration: 130 + (j.phase % 3) * 14; easing.type: Easing.InOutSine }
}
