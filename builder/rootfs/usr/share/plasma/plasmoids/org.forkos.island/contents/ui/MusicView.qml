// Riquadro della musica nell'isola aperta: copertina, titolo, onda di avanzamento e comandi.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: music
    property var island
    readonly property bool has: !!island && island.hasMusic
    visible: has
    spacing: 8

    function t(us) {
        return music.island.fmt(us / 1000000);
    }

    RowLayout {
        spacing: 14
        Layout.fillWidth: true
        Cover { Layout.preferredWidth: 64; Layout.preferredHeight: 64; radius: 14; url: music.island.artUrl }
        ColumnLayout {
            spacing: 2
            Layout.fillWidth: true
            Text { text: music.island.track; color: music.island.textColor; font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
            Text {
                text: music.island.artist + (music.island.playerName !== "" ? " · " + music.island.playerName : "")
                color: music.island.subColor; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true
            }
        }
        Equalizer { active: music.island.playing; barColor: music.island.barColor; barMax: 18 }
    }

    Wave {
        Layout.fillWidth: true
        progress: music.island.lengthUs > 0 ? music.island.positionUs / music.island.lengthUs : 0
        playing: music.island.playing
        color: music.island.barColor
    }
    RowLayout {
        Layout.fillWidth: true
        Text { text: music.t(music.island.positionUs); color: music.island.subColor; font.pixelSize: 11 }
        Item { Layout.fillWidth: true }
        Text {
            text: music.island.lengthUs > 0 ? "-" + music.t(music.island.lengthUs - music.island.positionUs) : ""
            color: music.island.subColor; font.pixelSize: 11
        }
    }
    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 10
        CircleButton { island: music.island; icon: "media-skip-backward"; onClicked: music.island.musicPrevious() }
        CircleButton {
            island: music.island
            primary: true
            icon: music.island.playing ? "media-playback-pause" : "media-playback-start"
            onClicked: music.island.musicToggle()
        }
        CircleButton { island: music.island; icon: "media-skip-forward"; onClicked: music.island.musicNext() }
        CircleButton { island: music.island; icon: "media-playback-stop"; onClicked: music.island.musicStop() }
    }
}
