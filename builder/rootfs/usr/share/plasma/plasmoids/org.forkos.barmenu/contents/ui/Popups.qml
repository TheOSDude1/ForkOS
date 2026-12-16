// Notifiche a comparsa ForkOS: card arrotondate in alto a destra, al posto di
// quelle dell'area di notifica di KDE (che non c'è più nella barra).
// Caricato solo dalla campanella. Logica di scadenza/azioni come in Plasma
// (plasma-workspace, applets/notifications, GPL-2.0-or-later).
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.plasma5support as P5Support

Item {
    id: pops
    property var containment               // Plasmoid.containment della campanella
    readonly property int popupWidth: 340
    readonly property int edgeGap: 10
    readonly property int spacing: 8

    NotificationManager.Settings { id: settings }

    // Con la Fork Island accesa le notifiche compaiono nell'isola (IslandNotifs.qml
    // di org.forkos.island): qui niente riquadri, per non vederle due volte.
    // Isola spenta o "Notifiche" tolta in Impostazioni → Fork Island: riquadri come prima.
    property bool islandHandles: true
    P5Support.DataSource {
        id: islandPrefs
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            var t = data["stdout"] || "";
            pops.islandHandles = !/^\s*Enabled\s*=\s*false/m.test(t) && !/^\s*Notifications\s*=\s*false/m.test(t);
        }
    }
    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: islandPrefs.connectSource("sed -n '/^\\[Island\\]/,/^\\[/p' \"$HOME/.config/forkosrc\" 2>/dev/null; echo")
    }
    property bool inhibited: false
    function checkInhibition() {
        var until = settings.notificationsInhibitedUntil;
        var on = (!!until && !isNaN(until) && until > new Date()) || settings.notificationsInhibitedByApplication;
        inhibited = !!on;
        NotificationManager.Server.inhibited = inhibited;
    }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: pops.checkInhibition() }

    NotificationManager.Notifications {
        id: popModel
        limit: 6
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
            if (!pops.inhibited) {
                u |= NotificationManager.Notifications.NormalUrgency;
                if (settings.lowPriorityPopups) u |= NotificationManager.Notifications.LowUrgency;
            }
            return u;
        }
    }

    // area utile dello schermo (sotto la barra in alto)
    readonly property rect screenRect: {
        var c = containment;
        if (!c) return Qt.rect(0, 0, -1, -1);
        return Qt.rect(c.screenGeometry.x + c.availableScreenRect.x, c.screenGeometry.y + c.availableScreenRect.y,
                       c.availableScreenRect.width, c.availableScreenRect.height);
    }

    function place() {
        var r = screenRect;
        if (r.width <= 0) return;
        var y = r.y + edgeGap;
        for (var i = 0; i < inst.count; i++) {
            var p = inst.objectAt(i);
            if (!p) continue;
            p.x = r.x + r.width - edgeGap - p.width;
            p.y = y;
            y += p.height + spacing;
            p.visible = y < r.y + r.height * 0.8 || i === 0;
        }
    }
    onScreenRectChanged: place()

    Instantiator {
        id: inst
        model: pops.islandHandles ? null : popModel
        onObjectAdded: (i, o) => { pops.place(); }
        onObjectRemoved: (i, o) => { pops.place(); }

        delegate: PlasmaCore.Dialog {
            id: win
            type: urgency === NotificationManager.Notifications.CriticalUrgency
                  ? PlasmaCore.Dialog.CriticalNotification : PlasmaCore.Dialog.Notification
            backgroundHints: PlasmaCore.Dialog.NoBackground
            flags: Qt.WindowDoesNotAcceptFocus
            location: PlasmaCore.Types.Floating
            visible: false
            onHeightChanged: pops.place()

            readonly property bool hasSomeActions: hasDefaultAction || (actionLabels || []).length > 0
            readonly property int effectiveTimeout: timeout === -1 ? settings.popupTimeout : timeout
            function closeIt() { popModel.close(popModel.index(index, 0)); }
            function expireIt() {
                // con azioni o "residente": sparisce solo la card, resta nella campanella
                if (resident || hasSomeActions) model.expired = true;
                else popModel.expire(popModel.index(index, 0));
            }

            mainItem: Card {
                id: card
                width: pops.popupWidth
                th: pal
                appName: applicationName || ""
                appIcon: applicationIconName || ""
                icon: iconName || ""
                title: summary || ""
                text: body || ""
                when: isNaN(updated) ? created : updated
                actions: actionLabels || []
                running: win.visible && !hovered && win.effectiveTimeout > 0
                interval: win.effectiveTimeout
                onTimedOut: win.expireIt()
                onCloseClicked: win.closeIt()
                onClicked: {
                    if (hasDefaultAction) {
                        popModel.invokeDefaultAction(popModel.index(index, 0),
                                                  resident ? NotificationManager.Notifications.None : NotificationManager.Notifications.Close);
                    } else {
                        win.closeIt();
                    }
                }
                onActionClicked: (i) => {
                    popModel.invokeAction(popModel.index(index, 0), actionNames[i],
                                       resident ? NotificationManager.Notifications.None : NotificationManager.Notifications.Close);
                }
                onHoveredChanged: if (hovered) model.read = true
            }
        }
    }

    // colori come il Centro di controllo
    QtObject {
        id: pal
        readonly property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
        readonly property color accent: Kirigami.Theme.highlightColor
        readonly property color ink: dark ? "#eceef3" : "#15171c"
        readonly property color ink2: dark ? "#99a0ad" : "#5d6472"
        readonly property color chip: dark ? "#2a2e37" : "#e8ebf1"
        readonly property color panel: dark ? "#20232b" : "#fcfcfe"
    }

    component Card: Rectangle {
        id: c
        property var th
        property string appName
        property string appIcon
        property string icon
        property string title
        property string text
        property date when
        property var actions: []
        property bool running: false
        property int interval: 5000
        readonly property bool hovered: hov.hovered
        signal timedOut()
        signal closeClicked()
        signal clicked()
        signal actionClicked(int i)

        implicitHeight: col.implicitHeight + 26
        height: implicitHeight
        radius: 22
        color: Qt.rgba(th.panel.r, th.panel.g, th.panel.b, 0.97)
        border.width: 1
        border.color: th.dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0.06, 0.08, 0.12, 0.10)

        // entrata: scivola da destra con una molla
        transform: Translate { id: slide; x: 60 }
        opacity: 0
        Component.onCompleted: enter.start()
        ParallelAnimation {
            id: enter
            NumberAnimation { target: c; property: "opacity"; to: 1; duration: 180 }
            SpringAnimation { target: slide; property: "x"; to: 0; spring: 3.5; damping: 0.3; epsilon: 0.2 }
        }

        Timer { interval: c.interval; running: c.running; onTriggered: c.timedOut() }
        HoverHandler { id: hov }
        TapHandler { onTapped: c.clicked() }

        ColumnLayout {
            id: col
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 14
            spacing: 4
            RowLayout {
                spacing: 8
                Layout.fillWidth: true
                Rectangle {
                    Layout.preferredWidth: 20; Layout.preferredHeight: 20; radius: 6
                    color: th.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.lighter(th.accent, 1.85)
                    Kirigami.Icon { anchors.centerIn: parent; width: 14; height: 14; source: c.appIcon || "preferences-desktop-notification" }
                }
                Text {
                    Layout.fillWidth: true
                    text: (c.appName || "Notifica") + " · " + (Date.now() - c.when.getTime() < 60000 ? "adesso" : Qt.formatTime(c.when, "HH:mm"))
                    font.pixelSize: 11; color: th.ink2; elide: Text.ElideRight
                }
                Rectangle {
                    Layout.preferredWidth: 22; Layout.preferredHeight: 22; radius: 11
                    color: closeArea.containsMouse ? th.chip : "transparent"
                    opacity: c.hovered ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                    Text { anchors.centerIn: parent; text: "×"; font.pixelSize: 15; color: th.ink2 }
                    MouseArea { id: closeArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor; onClicked: c.closeClicked() }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: c.title; visible: text !== ""
                        font.pixelSize: 13; font.weight: Font.DemiBold; color: th.ink
                        wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: c.text; visible: text !== ""
                        textFormat: Text.StyledText
                        font.pixelSize: 12; color: th.ink2
                        wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight
                        onLinkActivated: (l) => Qt.openUrlExternally(l)
                    }
                }
                Kirigami.Icon {
                    visible: c.icon !== "" && c.icon !== c.appIcon
                    source: c.icon
                    Layout.preferredWidth: 40; Layout.preferredHeight: 40
                    Layout.alignment: Qt.AlignTop
                }
            }
            RowLayout {
                visible: c.actions.length > 0
                Layout.fillWidth: true; Layout.topMargin: 6
                spacing: 6
                Repeater {
                    model: c.actions
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        radius: 12
                        color: actArea.containsMouse ? Qt.darker(th.chip, th.dark ? 0.85 : 1.05) : th.chip
                        scale: actArea.pressed ? 0.95 : 1
                        Behavior on scale { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.004 } }
                        Text { anchors.centerIn: parent; text: modelData; font.pixelSize: 12; color: th.ink; elide: Text.ElideRight; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter }
                        MouseArea { id: actArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor; onClicked: c.actionClicked(index) }
                    }
                }
            }
        }
    }
}
