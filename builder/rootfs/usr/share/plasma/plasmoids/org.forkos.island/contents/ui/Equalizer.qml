// Tre barre che si muovono mentre la musica suona.
import QtQuick

Item {
    id: eq
    property bool active: false
    property color barColor: "#2563EB"
    property real barMax: 12
    implicitWidth: 13
    implicitHeight: barMax
    Row {
        anchors.bottom: parent.bottom
        spacing: 2
        Repeater {
            model: 3
            Item {
                width: 3
                height: eq.barMax
                Rectangle {
                    id: bar
                    anchors.bottom: parent.bottom
                    width: 3
                    radius: 1.5
                    color: eq.barColor
                    height: 4
                    SequentialAnimation on height {
                        running: eq.active
                        loops: Animation.Infinite
                        PauseAnimation { duration: index * 230 }
                        NumberAnimation { to: eq.barMax; duration: 500; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 4; duration: 500; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
    }
}
