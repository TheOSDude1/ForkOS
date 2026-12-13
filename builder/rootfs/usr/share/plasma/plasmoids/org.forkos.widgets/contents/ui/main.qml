/*
 * Widget ForkOS (GPL-3.0-or-later): la colonna a sinistra del desktop del
 * design system. Ogni card è caricata a parte: se una non funziona, le altre
 * restano visibili.
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property color ink: dark ? "#eceef3" : "#15171c"
    readonly property color ink2: dark ? "#99a0ad" : "#5d6472"
    readonly property color glass: dark ? Qt.rgba(32/255, 35/255, 43/255, 0.72) : Qt.rgba(252/255, 252/255, 254/255, 0.76)
    readonly property color line: dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0.06, 0.08, 0.12, 0.10)

    Loader { id: runner; source: "Runner.qml" }
    function run(cmd) { if (runner.item) runner.item.run(cmd); }

    fullRepresentation: Item {
        Layout.preferredWidth: 300
        Layout.preferredHeight: 620
        ColumnLayout {
            width: 300
            spacing: 12
            Loader { Layout.fillWidth: true; source: "ClockCard.qml"; onLoaded: item.w = root }
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Loader { Layout.fillWidth: true; Layout.preferredWidth: 144; Layout.fillHeight: true; source: "WeatherCard.qml"; onLoaded: item.w = root }
                Loader { Layout.fillWidth: true; Layout.preferredWidth: 144; source: "CalendarCard.qml"; onLoaded: item.w = root }
            }
            Loader { Layout.fillWidth: true; source: "SystemCard.qml"; onLoaded: item.w = root }
            Loader { Layout.fillWidth: true; source: "RemindersCard.qml"; onLoaded: item.w = root }
        }
    }
}
