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
        if (cur && nt.dlg.visible) { card.leave(); swap.restart(); }   // prima esce quella vecchia
        else show();
    }
    Timer { id: swap; interval: 380; onTriggered: nt.show() }
    function show() {
        cur = next;
        if (cur) {
            if (island) island.islandOpen = false;
            card.enter();
            nt.dlg.place();
            nt.dlg.visible = true;
        } else {
            nt.dlg.visible = false;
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

    // contenitore della notifica: superficie sopra la barra (NotifLayer.qml, layer-shell)
    // o, se il modulo manca, una finestra di Plasma (NotifDialog.qml)
    readonly property Item pill: anchorItem ? (anchorItem.pillItem || anchorItem) : null
    Loader {
        id: hostLoader
        source: "NotifLayer.qml"
        onStatusChanged: {
            if (status === Loader.Error && source.toString().indexOf("NotifLayer") >= 0) {
                console.warn("forkos-island: notifiche nella finestra di Plasma (manca qml6-module-org-kde-layershell?)");
                source = "NotifDialog.qml";
            }
        }
        onLoaded: {
            item.nt = nt;
            if (item.mainItem !== undefined) item.mainItem = card;
            else card.parent = item.contentItem;
        }
    }
    QtObject { id: noHost; property bool visible: false; function place() {} function follow() {} }
    readonly property var dlg: hostLoader.item ? hostLoader.item : noHost
    readonly property Item cardItem: card
    Timer { interval: 16; repeat: true; running: nt.dlg.visible && card.animating; onTriggered: nt.dlg.follow() }

    Item {
            id: card
            readonly property int pad: 16
            readonly property real fullW: 380
            readonly property real fullH: col.implicitHeight + 36
            readonly property bool fromBottom: nt.edge === 4
            property rect pillRect: Qt.rect(width / 2 - 20, pad, 40, 24)
            // allineata a destra della pillola, come l'isola
            readonly property real fullX: Math.max(2, Math.min(width - 2 - fullW, pillRect.x + pillRect.width - fullW))
            readonly property real fullY: fromBottom ? pillRect.y + pillRect.height - fullH : pillRect.y
            readonly property bool animating: enterSpring.running || enterPlain.running || leaveAnim.running
            width: fullW + pad * 2
            height: fullH + pad * 2
            onHeightChanged: if (nt.dlg.visible) nt.dlg.place()
            function enter() {
                leaveAnim.stop(); shape.t = 0;
                if (nt.island && !nt.island.bounce) enterPlain.restart(); else enterSpring.restart();
                bar.restart(); bar.spent = false;
            }
            function leave() { enterSpring.stop(); enterPlain.stop(); leaveAnim.restart(); }

            SpringAnimation { id: enterSpring; target: shape; property: "t"; to: 1; spring: 3.0; damping: 0.27; epsilon: 0.002 }
            NumberAnimation { id: enterPlain; target: shape; property: "t"; to: 1; duration: 320; easing.type: Easing.OutCubic }
            NumberAnimation {
                id: leaveAnim
                target: shape; property: "t"; to: 0; duration: 360; easing.type: Easing.OutCubic
                onFinished: if (!nt.next) nt.dlg.visible = false
            }

            MorphShape {
                id: shape
                from: card.pillRect
                to: Qt.rect(card.fullX, card.fullY, card.fullW, card.fullH)
                fullRadius: 30
                color: nt.island ? nt.island.islandColor : "#0a0b0e"
                border.width: nt.island && nt.island.borderStyle !== "none" ? 1.5 : 0
                border.color: nt.island ? Qt.rgba(nt.island.borderColor.r, nt.island.borderColor.g, nt.island.borderColor.b, 0.55) : "transparent"

                HoverHandler { id: hov; onHoveredChanged: if (hovered && nt.cur) nt.cur.setRead() }
                TapHandler { onTapped: nt.clickCur() }

                Item {
                    x: shape.contentX; y: shape.contentY
                    width: card.fullW; height: card.fullH
                    opacity: shape.contentOpacity
                    visible: opacity > 0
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
                            radius: 12; color: (nt.island ? nt.island.softColor : Qt.rgba(1, 1, 1, 0.10))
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
                                    color: nt.island ? nt.island.textColor : "#f3f4f7"; font.pixelSize: 14; font.weight: Font.DemiBold
                                }
                                Text {
                                    text: nt.cur && nt.cur.appName !== "" && nt.cur.title !== "" ? nt.cur.appName : "ora"
                                    color: nt.island ? nt.island.subColor : "#a3a9b6"; font.pixelSize: 11
                                }
                                Rectangle {
                                    width: 22; height: 22; radius: 11
                                    color: xArea.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
                                    opacity: hov.hovered ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: 120 } }
                                    Text { anchors.centerIn: parent; text: "×"; font.pixelSize: 15; color: nt.island ? nt.island.subColor : "#a3a9b6" }
                                    MouseArea { id: xArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor; onClicked: nt.closeCur() }
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: nt.cur ? nt.cur.text : ""
                                textFormat: Text.StyledText
                                color: nt.island ? nt.island.subColor : "#a3a9b6"; font.pixelSize: 12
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
                                color: aArea.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : (nt.island ? nt.island.softColor : Qt.rgba(1, 1, 1, 0.10))
                                Text { id: aText; anchors.centerIn: parent; text: modelData; color: nt.island ? nt.island.textColor : "#ffffff"; font.pixelSize: 12 }
                                MouseArea { id: aArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor; onClicked: nt.actionCur(index) }
                            }
                        }
                    }
                    // tempo che resta prima che rientri nella pillola
                    Rectangle {
                        Layout.fillWidth: true; Layout.topMargin: 6
                        Layout.preferredHeight: 3; radius: 2
                        color: nt.island ? nt.island.softColor : Qt.rgba(1, 1, 1, 0.12)
                        Rectangle {
                            id: barFill
                            height: parent.height; radius: 2
                            color: nt.island ? nt.island.accent : "#3b82f6"
                            width: parent.width * bar.left
                        }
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
                running: nt.dlg.visible && !!nt.cur && !bar.spent && !hov.hovered && !leaveAnim.running
                onTriggered: {
                    bar.left = Math.max(0, bar.left - interval / nt.showMs);
                    if (bar.left <= 0) { bar.spent = true; nt.expireCur(); }
                }
            }
    }
}
