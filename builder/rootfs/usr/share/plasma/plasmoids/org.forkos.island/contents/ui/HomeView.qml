// Isola aperta: i riquadri Musica, Sistema e quello libero, nell'ordine scelto in
// Impostazioni → Fork Island (anteprima: docs/mockups/forkos-fase3-4.html).
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: home
    property var island
    spacing: 12

    Repeater {
        model: home.island ? home.island.boxOrder : []
        Loader {
            id: box
            required property string modelData
            readonly property bool wanted: modelData === "music" ? home.island.hasMusic
                                         : modelData === "system" ? home.island.showSystem
                                         : home.island.extraBox !== "none" && !(home.island.extraBox === "timer" && !home.island.showTimer)
            Layout.fillWidth: true
            Layout.preferredHeight: item ? item.implicitHeight : 0
            active: wanted
            visible: wanted
            source: modelData === "music" ? "MusicView.qml" : modelData === "system" ? "SystemBox.qml" : "ExtraBox.qml"
            onLoaded: item.island = Qt.binding(() => home.island)
        }
    }
    Text {
        visible: !!home.island && !home.island.hasMusic && !home.island.showSystem && home.island.extraBox === "none"
        text: "Scegli cosa mostrare qui in Impostazioni → Fork Island"
        color: home.island ? home.island.subColor : "gray"; font.pixelSize: 12
        wrapMode: Text.Wrap; Layout.fillWidth: true
    }
}
