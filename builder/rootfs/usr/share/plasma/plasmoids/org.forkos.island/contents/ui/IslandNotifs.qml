// Notifiche nella Fork Island (approvato: docs/mockups/forkos-island-2.html).
// Invece dei riquadri separati, sotto la pillola compare l'isola allargata con
// icona, titolo, testo e pulsanti; dopo 7 secondi rientra (il mouse sopra la
// tiene aperta). Una alla volta, in coda. Restano tutte nella campanella.
// Logica di scadenza/azioni come in Plasma (plasma-workspace, applets/notifications,
// GPL-2.0-or-later). Caricato con un Loader: se il modulo manca, le notifiche
// restano quelle della campanella (Popups.qml di org.forkos.barmenu).
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager

Item {
    id: nt
    property var island
    property Item anchorItem                 // la pillola nella barra
    property int edge: 3
    readonly property int showMs: 7000

    NotificationManager.Settings { id: settings }
    property bool inhibited: false
    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            var until = settings.notificationsInhibitedUntil;
            nt.inhibited = !!((!!until && !isNaN(until) && until > new Date()) || settings.notificationsInhibitedByApplication);
        }
    }

    NotificationManager.Notifications {
        id: popModel
        limit: 20
        showExpired: false
        showDismissed: false
        showAddedDuringInhibition: false
        showJobs: false
        blacklistedDesktopEntries: settings.popupBlacklistedApplications
        blacklistedNotifyRcNames: settings.popupBlacklistedServices
        sortMode: NotificationManager.Notifications.SortByTypeAndUrgency
        sortOrder: Qt.AscendingOrder
        groupMode: NotificationManager.Notifications.GroupDisabled
        urgencies: {
            var u = NotificationManager.Notifications.CriticalUrgency;
            if (!nt.inhibited) {
                u |= NotificationManager.Notifications.NormalUrgency;
                if (settings.lowPriorityPopups) u |= NotificationManager.Notifications.LowUrgency;
            }
            return u;
        }
    }

    // una copia dei dati di ogni notifica, per leggere la prima della coda
    Instantiator {
        id: inst
        model: popModel
        onObjectAdded: nt.pick()
        onObjectRemoved: nt.pick()
        delegate: QtObject {
            readonly property int row: index
            readonly property string appName: model.applicationName || ""
            readonly property string appIcon: model.applicationIconName || ""
            readonly property string icon: model.iconName || ""
            readonly property string title: model.summary || ""
            readonly property string text: model.body || ""
            readonly property var actions: model.actionLabels || []
            readonly property var actionNames: model.actionNames || []
            readonly property bool hasDefault: !!model.hasDefaultAction
            readonly property bool resident: !!model.resident
            readonly property bool critical: model.urgency === NotificationManager.Notifications.CriticalUrgency
            function setExpired() { model.expired = true; }
            function setRead() { model.read = true; }
        }
    }

    property var cur: null            // notifica in vista
    property var next: null
    function pick() {
        next = inst.count > 0 ? inst.objectAt(0) : null;
        if (next === cur) return;
        if (cur && dlg.visible) { card.leave(); swap.restart(); }   // prima esce quella vecchia
        else show();
    }
    Timer { id: swap; interval: 380; onTriggered: nt.show() }
    function show() {
        cur = next;
        if (cur) {
            if (island) island.islandOpen = false;
            dlg.visible = true;
            card.enter();
        } else {
            dlg.visible = false;
        }
    }
    function idx() { return cur ? popModel.index(cur.row, 0) : popModel.index(-1, 0); }
    function expireCur() {
        if (!cur) return;
        // con azioni o "residente": sparisce solo dall'isola, resta nella campanella
        if (cur.resident || cur.actions.length > 0 || cur.hasDefault) cur.setExpired();
        else popModel.expire(idx());
    }
    function closeCur() { if (cur) popModel.close(idx()); }
    function clickCur() {
        if (!cur) return;
        if (cur.hasDefault)
            popModel.invokeDefaultAction(idx(), cur.resident ? NotificationManager.Notifications.None : NotificationManager.Notifications.Close);
        else closeCur();
    }
    function actionCur(i) {
        if (!cur) return;
        popModel.invokeAction(idx(), cur.actionNames[i], cur.resident ? NotificationManager.Notifications.None : NotificationManager.Notifications.Close);
    }

    PlasmaCore.Dialog {
        id: dlg
        type: nt.cur && nt.cur.critical ? PlasmaCore.Dialog.CriticalNotification : PlasmaCore.Dialog.Notification
        backgroundHints: PlasmaCore.Dialog.NoBackground
        flags: Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
        location: nt.edge
        visualParent: nt.anchorItem
        visible: false

        mainItem: Item {
            id: card
            width: 380
            height: shape.height
            function enter() { leaveAnim.stop(); shape.opacity = 0; shape.scale = 0.3; enterAnim.restart(); bar.restart(); bar.spent = false; }
            function leave() { enterAnim.stop(); leaveAnim.restart(); }

            Rectangle {
                id: shape
                width: parent.width
                height: col.implicitHeight + 34
                y: nt.edge === 4 ? card.height - height : 0
                radius: 30
                color: nt.island ? nt.island.islandColor : "#0a0b0e"
                border.width: nt.island && nt.island.borderStyle !== "none" ? 1.5 : 0
                border.color: nt.island ? Qt.rgba(nt.island.borderColor.r, nt.island.borderColor.g, nt.island.borderColor.b, 0.55) : "transparent"
                transformOrigin: nt.edge === 4 ? Item.Bottom : Item.Top
                opacity: 0
                scale: 0.3
                ParallelAnimation {
                    id: enterAnim
                    NumberAnimation { target: shape; property: "opacity"; to: 1; duration: 160; easing.type: Easing.OutCubic }
                    NumberAnimation { target: shape; property: "scale"; to: 1; duration: 460; easing.type: Easing.OutBack; easing.overshoot: nt.island && !nt.island.bounce ? 0 : 1.6 }
                }
                ParallelAnimation {
                    id: leaveAnim
                    NumberAnimation { target: shape; property: "scale"; to: 0.3; duration: 220; easing.type: Easing.InCubic }
                    NumberAnimation { target: shape; property: "opacity"; to: 0; duration: 220; easing.type: Easing.InQuart }
                    onFinished: if (!nt.next) dlg.visible = false
                }

                HoverHandler { id: hov; onHoveredChanged: if (hovered && nt.cur) nt.cur.setRead() }
                TapHandler { onTapped: nt.clickCur() }

                ColumnLayout {
                    id: col
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 18
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12
                        Rectangle {
                            Layout.preferredWidth: 40; Layout.preferredHeight: 40; Layout.alignment: Qt.AlignTop
                            radius: 12; color: Qt.rgba(1, 1, 1, 0.10)
                            Kirigami.Icon {
                                anchors.centerIn: parent; width: 26; height: 26
                                source: nt.cur ? (nt.cur.icon || nt.cur.appIcon || "preferences-desktop-notification") : ""
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    Layout.fillWidth: true; elide: Text.ElideRight
                                    text: nt.cur ? (nt.cur.title || nt.cur.appName) : ""
                                    color: "#f3f4f7"; font.pixelSize: 14; font.weight: Font.DemiBold
                                }
                                Text {
                                    text: nt.cur && nt.cur.appName !== "" && nt.cur.title !== "" ? nt.cur.appName : "ora"
                                    color: "#a3a9b6"; font.pixelSize: 11
                                }
                                Rectangle {
                                    width: 22; height: 22; radius: 11
                                    color: xArea.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
                                    opacity: hov.hovered ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: 120 } }
                                    Text { anchors.centerIn: parent; text: "×"; font.pixelSize: 15; color: "#a3a9b6" }
                                    MouseArea { id: xArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor; onClicked: nt.closeCur() }
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: nt.cur ? nt.cur.text : ""
                                textFormat: Text.StyledText
                                color: "#a3a9b6"; font.pixelSize: 12
                                wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
                                onLinkActivated: (l) => Qt.openUrlExternally(l)
                            }
                        }
                    }
                    RowLayout {
                        visible: nt.cur && nt.cur.actions.length > 0
                        Layout.fillWidth: true; Layout.topMargin: 4
                        spacing: 8
                        Repeater {
                            model: nt.cur ? nt.cur.actions : []
                            Rectangle {
                                Layout.preferredHeight: 30
                                Layout.preferredWidth: aText.implicitWidth + 26
                                radius: 15
                                color: aArea.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.10)
                                Text { id: aText; anchors.centerIn: parent; text: modelData; color: "#ffffff"; font.pixelSize: 12 }
                                MouseArea { id: aArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor; onClicked: nt.actionCur(index) }
                            }
                        }
                    }
                    // tempo che resta prima che rientri nella pillola
                    Rectangle {
                        Layout.fillWidth: true; Layout.topMargin: 6
                        Layout.preferredHeight: 3; radius: 2
                        color: Qt.rgba(1, 1, 1, 0.12)
                        Rectangle {
                            id: barFill
                            height: parent.height; radius: 2
                            color: nt.island ? nt.island.accent : "#3b82f6"
                            width: parent.width * bar.left
                        }
                    }
                }
            }
            // conto alla rovescia che si ferma con il mouse sopra
            QtObject {
                id: bar
                property real left: 1
                property bool spent: false
                function restart() { left = 1; }
            }
            Timer {
                interval: 50; repeat: true
                running: dlg.visible && !!nt.cur && !bar.spent && !hov.hovered && !leaveAnim.running
                onTriggered: {
                    bar.left = Math.max(0, bar.left - interval / nt.showMs);
                    if (bar.left <= 0) { bar.spent = true; nt.expireCur(); }
                }
            }
        }
    }
}
