/*
 * ForkOS: schermata Spegni / Riavvia / Esci (GPL-3.0-or-later).
 * Anteprima approvata: docs/mockups/forkos-menu-barra-b.html.
 * Usa le stesse proprietà e gli stessi segnali della schermata di KDE
 * (sdtype, maysd, spdMethods, ...), così funziona con il greeter di Plasma.
 * Tipi (KWorkSpace::ShutdownType): -1 predefinito, 0 nessuno, 1 riavvio, 2 spegnimento, 3 uscita.
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import "timer.js" as AutoTriggerTimer

Item {
    id: root
    height: screenGeometry.height
    width: screenGeometry.width

    signal logoutRequested()
    signal haltRequested()
    signal haltUpdateRequested()
    signal suspendRequested(int spdMethod)
    signal rebootRequested()
    signal rebootRequested2(int opt)
    signal rebootUpdateRequested()
    signal cancelRequested()
    signal lockScreenRequested()
    signal cancelSoftwareUpdateRequested()

    readonly property int type: typeof sdtype === "number" ? sdtype : -1
    readonly property bool updates: typeof softwareUpdatePending !== "undefined" && softwareUpdatePending
    readonly property bool canShutdown: typeof maysd === "undefined" || maysd
    readonly property bool canSuspend: typeof spdMethods !== "undefined" && spdMethods && spdMethods.SuspendState

    property int remainingTime: 30
    readonly property bool counting: root.type !== -1

    function doReboot() { root.updates ? root.rebootUpdateRequested() : root.rebootRequested(); }
    function doHalt() { root.updates ? root.haltUpdateRequested() : root.haltRequested(); }
    function doDefault() {
        if (root.type === 1) doReboot();
        else if (root.type === 0 || root.type === 3) root.logoutRequested();
        else doHalt();
    }

    onRemainingTimeChanged: if (remainingTime <= 0) doDefault()
    Timer {
        id: countDown
        running: root.counting
        repeat: true; interval: 1000
        onTriggered: root.remainingTime--
        Component.onCompleted: AutoTriggerTimer.addCancelAutoTriggerCallback(function () { countDown.running = false; })
    }

    KCoreAddons.KUser { id: kuser }

    // velo scuro sul desktop, con dissolvenza
    Rectangle {
        anchors.fill: parent
        color: "#080a10"
        opacity: shown ? 0.72 : 0
        property bool shown: false
        Component.onCompleted: shown = true
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    }
    MouseArea { anchors.fill: parent; onClicked: root.cancelRequested() }

    // pulsanti visibili, in ordine
    readonly property var actions: {
        var a = [];
        if (canSuspend) a.push({ key: "suspend", label: "Sospendi", icon: "system-suspend-symbolic" });
        if (canShutdown) a.push({ key: "reboot", label: "Riavvia", icon: "system-reboot-symbolic" });
        if (canShutdown) a.push({ key: "halt", label: "Spegni", icon: "system-shutdown-symbolic" });
        a.push({ key: "logout", label: "Esci", icon: "system-log-out-symbolic" });
        return a;
    }
    readonly property string preferred: type === 1 ? "reboot" : (type === 0 || type === 3) ? "logout" : (canShutdown ? "halt" : "logout")
    property int current: Math.max(0, actions.findIndex(x => x.key === preferred))

    function trigger(key) {
        AutoTriggerTimer.cancelAutoTrigger();
        if (key === "suspend") root.suspendRequested(2);
        else if (key === "reboot") doReboot();
        else if (key === "halt") doHalt();
        else root.logoutRequested();
    }

    focus: true
    Keys.onPressed: (event) => {
        AutoTriggerTimer.cancelAutoTrigger();
        if (event.key === Qt.Key_Escape) { root.cancelRequested(); event.accepted = true; }
        else if (event.key === Qt.Key_Left) { current = Math.max(0, current - 1); event.accepted = true; }
        else if (event.key === Qt.Key_Right) { current = Math.min(actions.length - 1, current + 1); event.accepted = true; }
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            trigger(actions[current].key); event.accepted = true;
        }
    }

    ColumnLayout {
        id: content
        anchors.centerIn: parent
        spacing: 0
        opacity: 0
        scale: 0.96
        Component.onCompleted: { opacity = 1; scale = 1; }
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

        // avatar
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: 76; height: 76; radius: 38
            gradient: Gradient {
                GradientStop { position: 0; color: "#60a5fa" }
                GradientStop { position: 1; color: "#2563EB" }
            }
            Text {
                anchors.centerIn: parent
                visible: face.status !== Image.Ready
                text: (kuser.fullName || kuser.loginName || "?").charAt(0).toUpperCase()
                color: "white"; font.family: "Inter"; font.pixelSize: 30; font.weight: Font.DemiBold
            }
            // foto profilo (se c'è), ritagliata a cerchio
            Image {
                id: face
                anchors.fill: parent
                source: kuser.faceIconUrl || ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(152, 152)
                visible: false
            }
            Rectangle { id: faceMask; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
            MultiEffect {
                anchors.fill: parent
                visible: face.status === Image.Ready
                source: face
                maskEnabled: true
                maskSource: faceMask
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 14; Layout.bottomMargin: 34
            text: kuser.fullName || kuser.loginName
            color: "white"; font.family: "Inter"; font.pixelSize: 18; font.weight: Font.Medium
        }

        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 26
            Repeater {
                model: root.actions
                Item {
                    id: btn
                    width: 84; height: 104
                    readonly property bool selected: index === root.current
                    Rectangle {
                        id: circle
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 70; height: 70; radius: 35
                        color: btn.selected ? "white" : (area.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(1, 1, 1, 0.12))
                        border.width: btn.selected ? 0 : 1
                        border.color: Qt.rgba(1, 1, 1, 0.08)
                        scale: area.pressed ? 0.92 : (area.containsMouse ? 1.05 : 1)
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on scale { SpringAnimation { spring: 4; damping: 0.35; epsilon: 0.005 } }
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 26; height: 26
                            source: modelData.icon
                            isMask: true
                            color: btn.selected ? "#0a0b0e" : "white"
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: circle.bottom; anchors.topMargin: 10
                        text: modelData.label
                        color: Qt.rgba(1, 1, 1, btn.selected ? 1 : 0.85)
                        font.family: "Inter"; font.pixelSize: 13
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.current = index
                        onClicked: root.trigger(modelData.key)
                    }
                }
            }
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 30
            width: cancelText.implicitWidth + 44; height: 36; radius: 18
            color: cancelArea.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.1)
            Text { id: cancelText; anchors.centerIn: parent; text: "Annulla"; color: Qt.rgba(1, 1, 1, 0.9); font.family: "Inter"; font.pixelSize: 13 }
            MouseArea { id: cancelArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.cancelRequested() }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 14
            opacity: countDown.running ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
            text: {
                var t = root.remainingTime + (root.remainingTime === 1 ? " secondo" : " secondi");
                if (root.type === 1) return "Riavvio automatico tra " + t;
                if (root.type === 0 || root.type === 3) return "Uscita automatica tra " + t;
                return "Spegnimento automatico tra " + t;
            }
            color: Qt.rgba(1, 1, 1, 0.5); font.family: "Inter"; font.pixelSize: 12
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            visible: root.updates
            text: "Gli aggiornamenti verranno installati prima di riavviare o spegnere."
            color: Qt.rgba(1, 1, 1, 0.6); font.family: "Inter"; font.pixelSize: 12
        }
    }
}
