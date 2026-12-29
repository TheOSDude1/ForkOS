// Meteo nella barra (Open-Meteo). La città si cambia in Impostazioni → Widget.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: v
    property var th
    property var ctl
    readonly property var wx: ctl ? ctl.wx : ({})
    spacing: 10
    RowLayout {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
        spacing: 14
        Kirigami.Icon { Layout.preferredWidth: 48; Layout.preferredHeight: 48; source: v.wx.icon || "weather-none-available" }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text { text: v.wx.temp !== undefined ? v.wx.temp + "° · " + v.wx.text : (v.wx.error || "Carico il meteo…"); color: v.th ? v.th.ink : "white"; font.pixelSize: 18; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
            Text { text: (v.wx.city || "") + (v.wx.max !== undefined ? " · Max " + v.wx.max + "° · Min " + v.wx.min + "°" : ""); color: v.th ? v.th.ink2 : "gray"; font.pixelSize: 12 }
        }
    }
    Foot {
        th: v.th
        leftText: "Dati: Open-Meteo"
        rightText: "Cambia città ›"
        onRightClicked: v.ctl.openApp("forkos-impostazioni widget")
    }
}
