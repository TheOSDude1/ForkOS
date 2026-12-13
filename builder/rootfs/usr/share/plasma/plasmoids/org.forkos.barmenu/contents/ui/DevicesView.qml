// Chiavette, dischi esterni e dischi ottici: apri ed espelli.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: v
    property var th
    property var ctl
    readonly property var devs: ctl ? ctl.devs : []
    spacing: 8

    Text { text: "Dischi e dispositivi"; font.pixelSize: 15; font.weight: Font.DemiBold; color: th.ink; Layout.leftMargin: 4; Layout.bottomMargin: 4 }
    Text { visible: v.devs.length === 0; text: "Nessun dispositivo collegato."; font.pixelSize: 12; color: th.ink2; Layout.leftMargin: 4 }
    Repeater {
        model: v.devs
        Pill {
            th: v.th
            icon: modelData.optical ? "media-optical-symbolic" : "drive-removable-media-symbolic"
            title: modelData.name || "Dispositivo"
            subtitle: modelData.mounted && modelData.free !== "" && !modelData.optical
                      ? modelData.free + " liberi su " + modelData.size
                      : (modelData.optical ? "Disco ottico" : modelData.size)
            level: modelData.mounted && !modelData.optical ? modelData.used : -1
            busy: v.ctl.busy === modelData.path || v.ctl.busy === modelData.disk
            action: "⏏ Espelli"
            onClicked: v.ctl.openDev(modelData)
            onActionClicked: v.ctl.ejectDev(modelData)
        }
    }
    Text {
        visible: v.ctl && v.ctl.devMessage !== ""
        Layout.leftMargin: 4; Layout.fillWidth: true; wrapMode: Text.Wrap
        text: v.ctl ? v.ctl.devMessage : ""
        font.pixelSize: 12; color: th.ink2
    }
    Foot {
        th: v.th
        leftText: v.devs.length === 1 ? "1 dispositivo" : v.devs.length + " dispositivi"
        rightText: "Apri nel file manager ›"
        onRightClicked: v.ctl.openApp("dolphin")
    }
}
