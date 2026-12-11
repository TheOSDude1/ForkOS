// Sorgente musica (MPRIS). È in un file a parte e caricata con un Loader:
// se il modulo di Plasma cambiasse, si perde solo la musica, non tutta l'isola.
import QtQuick
import org.kde.plasma.private.mpris as Mpris

Item {
    id: src
    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property string track: player ? (player.track || "") : ""
    readonly property string artist: player ? (player.artist || "") : ""
    readonly property string playerName: player ? (player.identity || "") : ""
    readonly property string artUrl: player ? (player.artUrl || "") : ""
    readonly property bool playing: player ? player.playbackStatus === Mpris.PlaybackStatus.Playing : false
    readonly property real lengthUs: player ? (player.length || 0) : 0
    readonly property real positionUs: player ? (player.position || 0) : 0
    function previous() { if (player) player.Previous(); }
    function next() { if (player) player.Next(); }
    function toggle() { if (player) player.PlayPause(); }
    function stop() { if (player) player.Stop(); }
    function refresh() { if (player && player.updatePosition) player.updatePosition(); }
}
