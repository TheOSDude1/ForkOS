// Wi-Fi (interruttore ed elenco reti, password nel pannello), Ethernet, modalità aereo.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: v
    property var th
    property var ctl
    readonly property var net: ctl ? ctl.net : ({})
    spacing: 8

    RowLayout {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 2; Layout.bottomMargin: 4
        Text { text: "Wi‑Fi"; font.pixelSize: 15; font.weight: Font.DemiBold; color: th.ink; Layout.fillWidth: true }
        Toggle { th: v.th; visible: !!v.net.wifiDevice; on: !!v.net.wifiOn; onToggled: (value) => v.ctl.setWifi(value) }
    }
    Text {
        visible: v.net.wifiDevice === false || (!!v.net.wifiDevice && !v.net.wifiOn) || (!!v.net.wifiOn && (v.net.networks || []).length === 0)
        Layout.leftMargin: 4
        text: v.net.wifiDevice === false ? "Nessuna scheda Wi‑Fi in questo computer."
            : !v.net.wifiOn ? (v.net.airplane ? "Modalità aereo attiva." : "Il Wi‑Fi è disattivato.")
            : "Ricerca delle reti…"
        font.pixelSize: 12; color: th.ink2
    }
    Repeater {
        model: v.net.wifiOn ? (v.net.networks || []) : []
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Pill {
                th: v.th
                icon: modelData.signal > 75 ? "network-wireless-signal-excellent-symbolic" : modelData.signal > 50 ? "network-wireless-signal-good-symbolic"
                    : modelData.signal > 25 ? "network-wireless-signal-ok-symbolic" : "network-wireless-signal-weak-symbolic"
                title: modelData.ssid
                subtitle: modelData.active ? "Connessa" + (modelData.secure ? " · protetta" : "")
                        : v.ctl.busy === modelData.ssid ? "Connessione…"
                        : (modelData.known ? "Salvata · " : "") + (modelData.secure ? "Protetta" : "Aperta")
                on: modelData.active
                busy: v.ctl.busy === modelData.ssid
                mark: modelData.active ? "checkmark-symbolic" : (modelData.secure ? "object-locked-symbolic" : "")
                action: modelData.active ? "Disconnetti" : ""
                onClicked: v.ctl.connectTo(modelData)
                onActionClicked: v.ctl.connectTo(modelData)
            }
            RowLayout {
                visible: v.ctl.askFor === modelData.ssid
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 38; radius: 14; color: th.field
                    border.width: pw.activeFocus ? 2 : 0; border.color: th.accent
                    TextInput {
                        id: pw
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        font.pixelSize: 13; color: th.ink; clip: true
                        onVisibleChanged: if (visible) { text = ""; forceActiveFocus(); }
                        onAccepted: v.ctl.connectTo(modelData, text)
                        Text { anchors.verticalCenter: parent.verticalCenter; visible: !pw.text; text: "Password per “" + modelData.ssid + "”"; font.pixelSize: 13; color: th.ink2 }
                    }
                }
                Rectangle {
                    implicitWidth: cTxt.implicitWidth + 28; implicitHeight: 38; radius: 14; color: th.accent
                    Text { id: cTxt; anchors.centerIn: parent; text: "Connetti"; color: "white"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: v.ctl.connectTo(modelData, pw.text) }
                }
            }
        }
    }
    Text {
        visible: v.ctl && v.ctl.netMessage !== ""
        Layout.leftMargin: 4
        text: v.ctl ? v.ctl.netMessage : ""
        font.pixelSize: 12; color: Kirigami.Theme.negativeTextColor
    }
    Pill {
        th: v.th
        visible: !!v.net.ethernet
        icon: "network-wired-symbolic"
        title: "Ethernet"
        subtitle: !v.net.ethernet ? "" : v.net.ethernet.connected ? "Collegata" + (v.net.ethernet.name ? " · " + v.net.ethernet.name : "") : "Non collegata"
        on: !!(v.net.ethernet && v.net.ethernet.connected)
        onClicked: v.ctl.openApp("systemsettings kcm_networkmanagement")
    }
    Foot {
        th: v.th
        leftText: "Modalità aereo: " + (v.net.airplane ? "sì" : "no")
        rightText: "Impostazioni di rete ›"
        onLeftClicked: v.ctl.setAirplane(!v.net.airplane)
        onRightClicked: v.ctl.openApp("systemsettings kcm_networkmanagement")
    }
}
