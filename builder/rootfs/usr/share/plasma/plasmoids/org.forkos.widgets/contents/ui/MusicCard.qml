// Musica in riproduzione (qualsiasi lettore MPRIS), come nella Fork Island.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Card {
    id: card
    Loader { id: src; source: "MusicSource.qml" }
    readonly property var m: src.item
    readonly property bool has: !!m && m.track !== ""
    readonly property color ink: w ? w.ink : "black"
    Timer { interval: 1000; repeat: true; running: card.has && card.m.playing; onTriggered: card.m.refresh() }

    RowLayout {
        anchors.fill: parent; anchors.margins: 16
        spacing: 14
        Rectangle {
            Layout.preferredWidth: 76; Layout.preferredHeight: 76; radius: 14
            color: card.w ? card.w.line : "gray"
            Kirigami.Icon { anchors.centerIn: parent; width: 28; height: 28; source: "folder-music-symbolic"; isMask: true; color: card.w ? card.w.ink2 : "gray" }
            Cover { anchors.fill: parent; radius: 14; url: card.has ? card.m.artUrl : ""; visible: card.has }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text { Layout.fillWidth: true; text: card.has ? card.m.track : "Nessuna musica"; elide: Text.ElideRight; color: card.ink; font.pixelSize: 14; font.weight: Font.DemiBold }
            Text { Layout.fillWidth: true; text: card.has ? card.m.artist : "Avvia un brano per vederlo qui"; elide: Text.ElideRight; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 12 }
            RowLayout {
                visible: card.has
                Layout.topMargin: 4
                spacing: 18
                Repeater {
                    model: [["media-skip-backward-symbolic", "previous"], ["", "toggle"], ["media-skip-forward-symbolic", "next"]]
                    Kirigami.Icon {
                        Layout.preferredWidth: 20; Layout.preferredHeight: 20
                        source: modelData[0] || (card.has && card.m.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic")
                        isMask: true; color: card.ink
                        opacity: ma.pressed ? 0.5 : 1
                        MouseArea { id: ma; anchors.fill: parent; anchors.margins: -6; onClicked: card.m[modelData[1]]() }
                    }
                }
            }
            Rectangle {
                visible: card.has && card.m.lengthUs > 0
                Layout.fillWidth: true; Layout.topMargin: 4; Layout.preferredHeight: 4; radius: 2
                color: card.w ? card.w.line : "gray"
                Rectangle { height: 4; radius: 2; color: card.w ? card.w.accent : "#2563EB"; width: card.has && card.m.lengthUs > 0 ? parent.width * Math.min(1, card.m.positionUs / card.m.lengthUs) : 0 }
            }
        }
    }
}
