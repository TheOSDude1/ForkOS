// Voci del menu ForkOS (come nel design system).
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    property var menuRoot
        id: menu
        spacing: 0
        Layout.preferredWidth: 240
        Layout.minimumWidth: 240
        Layout.maximumWidth: 240
        Layout.preferredHeight: implicitHeight
        Layout.minimumHeight: implicitHeight

        component Entry: Rectangle {
            id: entry
            property string label
            property string cmd
            Layout.fillWidth: true
            implicitHeight: 30
            radius: 8
            color: area.containsMouse ? Kirigami.Theme.highlightColor : "transparent"
            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left; anchors.leftMargin: 10
                text: entry.label
                font.pixelSize: 13
                color: area.containsMouse ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: menuRoot.run(entry.cmd) }
        }
        component Sep: Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 8; Layout.rightMargin: 8
            Layout.topMargin: 5; Layout.bottomMargin: 5
            implicitHeight: 1
            color: Kirigami.Theme.textColor
            opacity: 0.12
        }

        Item { implicitHeight: 4 }
        Entry { label: "Informazioni su ForkOS"; cmd: "forkos-informazioni" }
        Sep {}
        Entry { label: "Impostazioni…"; cmd: "forkos-impostazioni" }
        Entry { label: "Centro software…"; cmd: "plasma-discover" }
        Sep {}
        Entry { label: "Sospendi"; cmd: "systemctl suspend" }
        Entry { label: "Riavvia"; cmd: menuRoot.shutdown + "logoutAndReboot || systemctl reboot" }
        Entry { label: "Spegni"; cmd: menuRoot.shutdown + "logoutAndShutdown || systemctl poweroff" }
        Sep {}
        Entry { label: "Termina sessione"; cmd: menuRoot.shutdown + "logout" }
        Item { implicitHeight: 4 }
    }
