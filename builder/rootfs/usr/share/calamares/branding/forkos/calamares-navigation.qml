/* ForkOS: pulsanti in basso dell'installer (GPL-3.0-or-later): pillole,
 * "Avanti"/"Installa" in blu, "Annulla" a sinistra. */
import io.calamares.ui 1.0
import io.calamares.core 1.0

import QtQuick 2.15
import QtQuick.Layouts 1.3

Rectangle {
    id: navigationBar
    color: "#fcfcfe"
    height: 62

    Rectangle { width: parent.width; height: 1; color: "#e6e9ef" }

    component Pill: Rectangle {
        id: pill
        property string label
        property bool primary: false
        signal clicked()
        implicitWidth: Math.max(96, t.implicitWidth + 36)
        implicitHeight: 34
        radius: 17
        opacity: enabled ? 1 : 0.4
        color: primary ? (ma.containsMouse ? "#1d4ed8" : "#2563EB") : (ma.containsMouse ? "#d5dae3" : "#e8ebf1")
        Behavior on color { ColorAnimation { duration: 120 } }
        scale: ma.pressed ? 0.96 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        Text {
            id: t
            anchors.centerIn: parent
            text: String(pill.label).replace("&", "")
            color: pill.primary ? "white" : "#15171c"
            font.pixelSize: 14; font.weight: Font.DemiBold
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 22
        anchors.rightMargin: 22
        spacing: 10

        Pill {
            label: ViewManager.quitLabel
            enabled: ViewManager.quitEnabled
            visible: ViewManager.quitVisible
            onClicked: ViewManager.quit()
        }
        Item { Layout.fillWidth: true }
        Pill {
            label: ViewManager.backLabel
            enabled: ViewManager.backEnabled
            visible: ViewManager.backAndNextVisible
            onClicked: ViewManager.back()
        }
        Pill {
            label: ViewManager.nextLabel
            primary: true
            enabled: ViewManager.nextEnabled
            visible: ViewManager.backAndNextVisible
            onClicked: ViewManager.next()
        }
    }
}
