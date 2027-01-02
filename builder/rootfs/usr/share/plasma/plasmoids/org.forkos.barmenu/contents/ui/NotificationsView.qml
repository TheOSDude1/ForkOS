// Elenco delle notifiche a schede, Non disturbare, Cancella tutto.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: v
    property var th
    property var ctl
    readonly property var model: ctl ? ctl.notifModel : null
    spacing: 8
    Connections {
        ignoreUnknownSignals: true
        target: v.ctl
        function onPanelOpenChanged() { if (v.ctl.panelOpen && v.ctl.notifItem) v.ctl.notifItem.markRead(); }
    }

    RowLayout {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 2; Layout.bottomMargin: 4
        Text { text: "Notifiche"; font.pixelSize: 15; font.weight: Font.DemiBold; color: th.ink; Layout.fillWidth: true }
        Text { text: "Non disturbare"; font.pixelSize: 12; color: th.ink2 }
        Toggle { th: v.th; on: v.ctl ? v.ctl.dndOn : false; onToggled: (value) => v.ctl.setDnd(value) }
    }
    Text {
        visible: !v.model || list.count === 0
        Layout.leftMargin: 4
        text: v.model ? "Nessuna notifica." : "Le notifiche non sono disponibili."
        font.pixelSize: 12; color: th.ink2
    }
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 380)
        visible: count > 0
        clip: true
        spacing: 8
        model: v.model
        boundsBehavior: Flickable.StopAtBounds
        QQC2.ScrollBar.vertical: QQC2.ScrollBar { id: sb; policy: list.contentHeight > list.height ? QQC2.ScrollBar.AsNeeded : QQC2.ScrollBar.AlwaysOff }
        delegate: Rectangle {
            id: card
            width: list.width - (sb.visible ? sb.width + 4 : 0)
            implicitHeight: col.implicitHeight + 22
            radius: 20
            color: cardArea.containsMouse ? Qt.darker(th.chip, th.dark ? 0.85 : 1.04) : th.chip
            MouseArea {
                id: cardArea; anchors.fill: parent; hoverEnabled: true
                cursorShape: model.hasDefaultAction ? Qt.ArrowCursor : Qt.ArrowCursor
                onClicked: if (model.hasDefaultAction) { v.ctl.notifItem.activate(index); v.ctl.closePanel(); }
            }
            ColumnLayout {
                id: col
                x: 12; y: 11
                width: card.width - 24
                spacing: 3
                RowLayout {
                    spacing: 8
                    Layout.fillWidth: true
                    Rectangle {
                        Layout.preferredWidth: 22; Layout.preferredHeight: 22; radius: 11
                        color: th.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.75)
                        Kirigami.Icon { anchors.centerIn: parent; width: 14; height: 14; source: model.applicationIconName || "preferences-desktop-notification-symbolic" }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: (model.applicationName || "Sistema") + " · " + v.ago(model.created)
                        font.pixelSize: 11; color: th.ink2; elide: Text.ElideRight
                    }
                    Text {
                        text: "×"; font.pixelSize: 16; color: th.ink2
                        opacity: cardArea.containsMouse || closeArea.containsMouse ? 1 : 0
                        MouseArea { id: closeArea; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.ArrowCursor; onClicked: v.ctl.notifItem.closeAt(index) }
                    }
                }
                Text { Layout.fillWidth: true; text: model.summary || ""; font.pixelSize: 13; font.weight: Font.DemiBold; color: th.ink; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText }
                Text { Layout.fillWidth: true; visible: text !== ""; text: model.body || ""; font.pixelSize: 12; color: th.ink2; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; textFormat: Text.StyledText }
            }
        }
    }
    function ago(d) {
        if (!d) return "";
        var s = Math.max(0, (ctl ? ctl.now : new Date()) - d) / 1000;
        if (s < 60) return "adesso";
        if (s < 3600) return Math.floor(s / 60) + " min fa";
        if (s < 86400) return Math.floor(s / 3600) + " h fa";
        return d.toLocaleDateString(Qt.locale("it_IT"), "d MMM");
    }
    Foot {
        th: v.th
        leftText: list.count > 0 ? "Cancella tutto" : ""
        rightText: "Impostazioni notifiche ›"
        onLeftClicked: if (v.ctl.notifItem) v.ctl.notifItem.clearAll()
        onRightClicked: v.ctl.openApp("systemsettings kcm_notifications")
    }
}
