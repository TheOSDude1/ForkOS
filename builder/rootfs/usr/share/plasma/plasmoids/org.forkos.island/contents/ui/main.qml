/*
 * Fork Island — l'isola di ForkOS (GPL-3.0-or-later).
 *
 * Nella barra è una pillola nera che cambia forma con la stessa curva "a molla"
 * del design system:
 *   - a riposo: un puntino con l'anello del colore d'accento
 *   - musica:   copertina, titolo, artista e barre animate
 *   - timer:    icona, "Timer" e conto alla rovescia arancione
 * Cliccando si apre l'isola grande, sotto la barra (o sopra la taskbar):
 *   - Sistema (temperature, CPU, RAM) + avvio rapido del timer
 *   - Musica (comandi e barra di avanzamento ondulata)
 *   - Timer (anello, pausa, +1 min, annulla)
 * La musica arriva da qualsiasi lettore compatibile MPRIS (Firefox, VLC, Spotify…).
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: "Fork Island"
    toolTipSubText: root.timerActive ? "Timer: " + root.fmt(root.timerLeft)
                  : root.hasMusic ? root.track + " · " + root.artist
                  : "Clic per stato del sistema e timer"

    // ------------------------------------------------------------------ colori
    readonly property color islandColor: "#0a0b0e"
    readonly property color textColor: "#f3f4f7"
    readonly property color subColor: "#a3a9b6"
    readonly property color timerColor: "#FB923C"
    readonly property color accent: Kirigami.Theme.highlightColor

    // ------------------------------------------------------------------ musica
    Loader { id: musicSrc; source: "MusicSource.qml" }
    readonly property var music: musicSrc.item
    readonly property string track: music ? music.track : ""
    readonly property string artist: music ? music.artist : ""
    readonly property string playerName: music ? music.playerName : ""
    readonly property string artUrl: music ? music.artUrl : ""
    readonly property bool hasMusic: track !== ""
    readonly property bool playing: hasMusic && music.playing
    readonly property real lengthUs: music ? music.lengthUs : 0
    readonly property real positionUs: music ? music.positionUs : 0

    function musicPrevious() { if (music) music.previous(); }
    function musicNext() { if (music) music.next(); }
    function musicToggle() { if (music) music.toggle(); }
    function musicStop() { if (music) music.stop(); }

    Timer {
        // aggiorna la posizione del brano mentre l'isola grande è aperta
        interval: 500; repeat: true
        running: root.islandOpen && root.hasMusic
        onTriggered: if (root.music) root.music.refresh()
    }

    // ------------------------------------------------------------------ timer
    property int timerTotal: 0          // secondi
    property int timerLeft: 0
    property bool timerRunning: false
    readonly property bool timerActive: timerTotal > 0

    Timer {
        interval: 1000; repeat: true
        running: root.timerRunning
        onTriggered: {
            if (root.timerLeft > 0) root.timerLeft -= 1;
            if (root.timerLeft <= 0) root.timerFinished();
        }
    }
    function startTimer(minutes) {
        timerTotal = minutes * 60; timerLeft = timerTotal; timerRunning = true;
        islandOpen = true;
    }
    function addMinute() { timerTotal += 60; timerLeft += 60; }
    function toggleTimer() { timerRunning = !timerRunning; }
    function cancelTimer() { timerRunning = false; timerTotal = 0; timerLeft = 0; }
    function timerFinished() {
        timerRunning = false; timerTotal = 0; timerLeft = 0;
        if (alarm.item) alarm.item.ring();
    }
    function fmt(sec) {
        sec = Math.max(0, Math.round(sec));
        var h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60), s = sec % 60;
        var mm = (h > 0 && m < 10 ? "0" : "") + m, ss = (s < 10 ? "0" : "") + s;
        return (h > 0 ? h + ":" : "") + mm + ":" + ss;
    }

    Loader { id: alarm; source: "Alarm.qml" }
    function runCommand(cmd) { if (alarm.item) alarm.item.run(cmd); }

    // ------------------------------------------------------------------ stato
    // "rest" | "music" | "timer": il timer ha la precedenza sulla musica
    readonly property string mode: timerActive ? "timer" : (hasMusic ? "music" : "rest")
    property bool islandOpen: false

    // ------------------------------------------------------------------ pillola nella barra
    compactRepresentation: Item {
        id: compact
        readonly property real pillH: Math.max(14, Math.min(height - 4, 26))
        readonly property real pillW: root.mode === "rest" ? 12
                                    : root.mode === "timer" ? 150 : 232
        Layout.minimumWidth: pillW + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth

        Rectangle {
            id: pill
            anchors.centerIn: parent
            width: compact.pillW
            height: root.mode === "rest" ? 12 : compact.pillH
            radius: height / 2
            color: root.islandColor
            border.width: root.mode === "rest" ? 2 : 0
            border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.7)
            clip: true
            Behavior on width { SpringAnimation { spring: 3.2; damping: 0.28; epsilon: 0.25 } }
            Behavior on height { SpringAnimation { spring: 3.2; damping: 0.28; epsilon: 0.25 } }

            // musica compatta
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 4; anchors.rightMargin: 10
                spacing: 8
                visible: opacity > 0
                opacity: root.mode === "music" && pill.width > 200 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Cover { Layout.preferredWidth: pill.height - 6; Layout.preferredHeight: pill.height - 6; url: root.artUrl; radius: 6 }
                Text { text: root.track; color: root.textColor; font.weight: Font.DemiBold; font.pixelSize: 12; elide: Text.ElideRight; Layout.maximumWidth: 95 }
                Text { text: root.artist; color: root.subColor; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
                Equalizer { active: root.playing; barColor: root.accent; Layout.preferredHeight: 12; Layout.preferredWidth: 13 }
            }
            // timer compatto
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 7; anchors.rightMargin: 10
                spacing: 6
                visible: opacity > 0
                opacity: root.mode === "timer" && pill.width > 120 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Kirigami.Icon { source: "chronometer"; isMask: true; color: root.timerColor; Layout.preferredWidth: 16; Layout.preferredHeight: 16 }
                Text { text: "Timer"; color: root.subColor; font.pixelSize: 12 }
                Item { Layout.fillWidth: true }
                Text { text: root.fmt(root.timerLeft); color: root.timerColor; font.pixelSize: 12; font.weight: Font.DemiBold }
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.islandOpen = !root.islandOpen
        }
    }

    // ------------------------------------------------------------------ isola grande
    PlasmaCore.Dialog {
        id: island
        visible: root.islandOpen
        visualParent: root.compactRepresentationItem
        location: Plasmoid.location
        type: PlasmaCore.Dialog.PopupMenu
        hideOnWindowDeactivate: true
        flags: Qt.WindowStaysOnTopHint
        onVisibleChanged: if (!visible) root.islandOpen = false
        // Senza cornice di Plasma (l'isola ha il suo sfondo nero). Impostato da
        // JavaScript: se la proprietà non esistesse, l'isola resta comunque usabile.
        Component.onCompleted: {
            try { island.backgroundHints = 0; } catch (e) { console.warn("Fork Island: backgroundHints non disponibile"); }
        }

        mainItem: Rectangle {
            id: big
            readonly property string view: root.mode === "timer" ? "timer" : (root.mode === "music" ? "music" : "info")
            width: view === "music" ? 390 : view === "timer" ? 340 : 360
            height: view === "music" ? 190 : view === "timer" ? 160 : 280
            radius: 30
            color: root.islandColor
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.06)
            scale: root.islandOpen ? 1 : 0.85
            opacity: root.islandOpen ? 1 : 0
            Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            Behavior on opacity { NumberAnimation { duration: 160 } }

            // Ogni vista è caricata a parte: se una non si carica, le altre funzionano
            // e al suo posto compare il motivo (utile per segnalare l'errore).
            Loader {
                id: viewLoader
                anchors.fill: parent; anchors.margins: 18
                source: big.view === "music" ? "MusicView.qml" : big.view === "timer" ? "TimerView.qml" : "InfoView.qml"
                onLoaded: item.island = root
            }
            Text {
                anchors.fill: parent; anchors.margins: 18
                visible: viewLoader.status === Loader.Error
                text: "Questa vista di Fork Island non si è caricata.\nApri Konsole e scrivi: forkos-diagnostica"
                color: root.subColor; wrapMode: Text.Wrap; font.pixelSize: 12
            }
        }
    }
}
