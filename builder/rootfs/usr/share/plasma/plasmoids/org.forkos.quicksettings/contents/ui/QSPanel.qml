// Contenuto del pannello rapido: tessere, cursori e piede, come nel mockup.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    id: qs
    property var ctl                     // PlasmoidItem (stato e comandi)
    property bool framed: true           // disegna la card (finestra propria)
    readonly property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property color ink: dark ? "#eceef3" : "#15171c"
    readonly property color ink2: dark ? "#99a0ad" : "#5d6472"
    readonly property color chip: dark ? "#2a2e37" : "#e8ebf1"
    readonly property color panel: dark ? "#20232b" : "#fcfcfe"
    readonly property color field: dark ? "#16181e" : "#ffffff"
    readonly property var st: ctl ? ctl.st : ({})
    readonly property bool wifiPage: !!(ctl && ctl.page === "wifi")

    implicitWidth: 360
    implicitHeight: (wifiPage ? wifiCol.implicitHeight : col.implicitHeight) + 32
    width: implicitWidth
    height: implicitHeight
    radius: framed ? 28 : 0
    color: framed ? Qt.rgba(panel.r, panel.g, panel.b, 0.97) : "transparent"
    border.width: framed ? 1 : 0
    border.color: dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0.06, 0.08, 0.12, 0.10)

    // pagina delle reti (tenendo premuto il Wi-Fi)
    ColumnLayout {
        id: wifiCol
        visible: qs.wifiPage
        x: 16; y: 16; width: qs.width - 32
        spacing: 6
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Text {
            text: "‹ Centro di controllo"
            font.pixelSize: 12; color: backArea.containsMouse ? qs.accent : qs.ink2
            Layout.leftMargin: 4
            MouseArea { id: backArea; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ctl.page = "main" }
        }
        NetworkView { th: qs; ctl: qs.ctl; Layout.fillWidth: true }
    }

    ColumnLayout {
        id: col
        visible: !qs.wifiPage
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10

        GridLayout {
            columns: 2; columnSpacing: 10; rowSpacing: 10
            Layout.fillWidth: true
            Tile {
                th: qs
                icon: st.wifi && st.wifi.on ? "network-wireless-symbolic" : "network-wireless-disconnected-symbolic"
                title: "Wi‑Fi"
                on: !!(st.wifi && st.wifi.on)
                subtitle: !st.wifi ? "" : (st.wifi.name !== "" ? st.wifi.name : (!st.wifi.device ? "Nessuna scheda" : (st.wifi.on ? "Non connesso" : "Disattivo")))
                more: true
                onClicked: ctl.toggle("wifi", !on)
                onHeld: ctl.openWifiPage()
            }
            Tile {
                th: qs
                icon: "network-bluetooth-symbolic"
                title: "Bluetooth"
                on: !!(st.bt && st.bt.on)
                enabledTile: !!(st.bt && st.bt.available)
                subtitle: !(st.bt && st.bt.available) ? "Non disponibile" : (on ? "Attivo" : "Disattivo")
                onClicked: ctl.toggle("bt", !on)
            }
            Tile {
                th: qs
                visible: ctl && ctl.dndReady
                icon: "notifications-disabled-symbolic"
                title: "Non disturbare"
                on: ctl ? ctl.dndOn : false
                subtitle: on ? "Attivo" : "Disattivo"
                onClicked: ctl.setDnd(!on)
            }
            Tile {
                th: qs
                icon: "weather-clear-night-symbolic"
                title: "Tema scuro"
                on: !!st.dark
                subtitle: on ? "Attivo" : "Disattivo"
                onClicked: ctl.toggle("dark", !on)
            }
            Tile {
                th: qs
                icon: st.mode === "windows" ? "view-list-details-symbolic" : "view-app-grid-symbolic"
                title: "Stile desktop"
                on: false
                subtitle: st.mode === "windows" ? "Windows (taskbar)" : "macOS (dock)"
                onClicked: ctl.setStyle(st.mode === "windows" ? "mac" : "windows")
            }
            Tile {
                th: qs
                visible: !!(st.saver && st.saver.available)
                icon: "battery-profile-powersave-symbolic"
                title: "Risparmio"
                on: !!(st.saver && st.saver.on)
                subtitle: on ? "Attivo" : "Disattivo"
                onClicked: ctl.toggle("saver", !on)
            }
        }
        PillSlider {
            th: qs
            Layout.topMargin: 4
            visible: !!(st.brightness && st.brightness.available)
            label: "Luminosità"
            value: st.brightness ? st.brightness.value : 0
            onMoved: (v) => ctl.setLevel("brightness", v)
        }
        PillSlider {
            th: qs
            label: st.volume && st.volume.muted ? "Volume (muto)" : "Volume"
            value: st.volume ? st.volume.value : 0
            onMoved: (v) => ctl.setLevel("volume", v)
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 2
            Text {
                Layout.fillWidth: true
                text: st.battery && st.battery.available ? "Batteria " + st.battery.value + "%" + (st.battery.charging ? " · in carica" : "") : ""
                color: qs.ink2; font.pixelSize: 13
            }
            Text {
                text: "Impostazioni ›"
                color: linkArea.containsMouse ? qs.accent : qs.ink2
                font.pixelSize: 13
                MouseArea { id: linkArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ctl.openSettings() }
            }
        }
    }
}
