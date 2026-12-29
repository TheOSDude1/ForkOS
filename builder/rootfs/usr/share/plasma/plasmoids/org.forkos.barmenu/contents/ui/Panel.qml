// Card del menu: colori del Centro di controllo e contenuto scelto in base al tipo.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    id: pnl
    property var ctl
    property bool framed: true
    readonly property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property color ink: dark ? "#eceef3" : "#15171c"
    readonly property color ink2: dark ? "#99a0ad" : "#5d6472"
    readonly property color chip: dark ? "#2a2e37" : "#e8ebf1"
    readonly property color panel: dark ? "#20232b" : "#fcfcfe"
    readonly property color field: dark ? "#16181e" : "#ffffff"

    implicitWidth: ctl && ctl.kind === "calendar" ? 340 : 360
    implicitHeight: (view.item ? view.item.implicitHeight : 60) + 32
    width: implicitWidth
    height: implicitHeight
    radius: framed ? 28 : 0
    color: framed ? Qt.rgba(panel.r, panel.g, panel.b, 0.97) : "transparent"
    border.width: framed ? 1 : 0
    border.color: dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0.06, 0.08, 0.12, 0.10)

    Loader {
        id: view
        x: 16; y: 16
        width: pnl.width - 32
        height: item ? item.implicitHeight : 60
        source: !pnl.ctl ? "" : pnl.ctl.kind === "network" ? "NetworkView.qml"
              : pnl.ctl.kind === "devices" ? "DevicesView.qml"
              : pnl.ctl.kind === "notifications" ? "NotificationsView.qml"
              : pnl.ctl.kind === "stato" ? "StatoView.qml"
              : pnl.ctl.kind === "battery" ? "BatteryView.qml"
              : pnl.ctl.kind === "weather" ? "WeatherView.qml" : "CalendarView.qml"
        onLoaded: { item.th = pnl; item.ctl = Qt.binding(() => pnl.ctl); }
        onStatusChanged: if (status === Loader.Error) console.warn("forkos-barmenu: vista non caricata", source)
    }
}
