// Batteria nella barra: percentuale, stato e collegamento alle impostazioni.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: v
    property var th
    property var ctl
    readonly property var b: ctl ? ctl.batt : ({ available: false, value: 0, charging: false })
    spacing: 10
    RowLayout {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
        spacing: 14
        BatteryIcon { level: v.b.value; charging: v.b.charging; percent: "no"; ink: v.th ? v.th.ink : "white"; size: 26 }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text { text: v.b.available ? v.b.value + "%" : "Nessuna batteria"; color: v.th ? v.th.ink : "white"; font.pixelSize: 20; font.weight: Font.DemiBold }
            Text { visible: v.b.available; text: v.b.charging ? "In carica" : v.b.value <= 20 ? "Collega il caricatore" : "A batteria"; color: v.th ? v.th.ink2 : "gray"; font.pixelSize: 12 }
        }
    }
    Foot {
        th: v.th
        leftText: "Stile dell'icona"
        rightText: "Energia e batteria ›"
        onLeftClicked: v.ctl.openApp("forkos-impostazioni sfondo")
        onRightClicked: v.ctl.openApp("kcmshell6 kcm_powerdevilprofilesconfig")
    }
}
