/*
 * Menu ForkOS (GPL-3.0-or-later): il logo nella barra in alto apre un piccolo
 * menu come nel design system (Informazioni, Impostazioni, Centro software,
 * Sospendi, Riavvia, Spegni, Termina sessione).
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    toolTipMainText: "ForkOS"
    toolTipSubText: "Informazioni, impostazioni e spegnimento"

    Loader { id: runner; source: "Runner.qml" }
    function run(cmd) {
        root.expanded = false;
        if (runner.item) runner.item.run(cmd);
    }
    readonly property string prompt: "dbus-send --session --type=method_call --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt."

    compactRepresentation: MouseArea {
        Layout.minimumWidth: height * 1.3
        Layout.preferredWidth: Layout.minimumWidth
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: 6
            color: Kirigami.Theme.textColor
            opacity: root.expanded ? 0.14 : (parent.containsMouse ? 0.08 : 0)
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(parent.height * 0.62); height: width
            source: "forkos-symbolic"
        }
    }

    fullRepresentation: ColumnLayout {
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
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.run(entry.cmd) }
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
        Entry { label: "Informazioni su ForkOS"; cmd: "kinfocenter" }
        Sep {}
        Entry { label: "Impostazioni di sistema…"; cmd: "systemsettings" }
        Entry { label: "Centro software…"; cmd: "plasma-discover" }
        Sep {}
        Entry { label: "Sospendi"; cmd: "systemctl suspend" }
        Entry { label: "Riavvia…"; cmd: root.prompt + "promptReboot" }
        Entry { label: "Spegni…"; cmd: root.prompt + "promptShutDown" }
        Sep {}
        Entry { label: "Termina sessione"; cmd: root.prompt + "promptLogout" }
        Item { implicitHeight: 4 }
    }
}
