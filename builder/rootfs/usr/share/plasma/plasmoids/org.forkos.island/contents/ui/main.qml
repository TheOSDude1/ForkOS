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
    // niente popup di Plasma (con la cornice): l'isola ha sempre la sua finestra
    activationTogglesExpanded: false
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

    // ------------------------------------------------------------------ opzioni
    // Impostazioni ForkOS → Fork Island (vedi IslandPrefs.qml)
    Loader { id: prefsSrc; source: "IslandPrefs.qml" }
    readonly property var prefs: prefsSrc.item ? prefsSrc.item.values : ({})
    readonly property bool showIsland: prefs.Enabled !== "false"
    readonly property bool showMusic: prefs.Music !== "false"
    readonly property bool showTimer: prefs.Timer !== "false"
    readonly property bool showSystem: prefs.System !== "false"
    readonly property bool showQuick: prefs.QuickTimer !== "false"
    readonly property bool bounce: prefs.Bounce !== "false"
    readonly property string borderStyle: prefs.Border || "accent"      // accent | custom | none
    readonly property color borderColor: borderStyle === "none" ? "transparent"
                                       : borderStyle === "custom" && /^#[0-9a-fA-F]{6}$/.test(prefs.BorderColor || "") ? prefs.BorderColor
                                       : accent
    onShowIslandChanged: if (!showIsland) islandOpen = false

    // ------------------------------------------------------------------ musica
    Loader { id: musicSrc; source: "MusicSource.qml" }
    readonly property var music: musicSrc.item
    readonly property string track: music ? music.track : ""
    readonly property string artist: music ? music.artist : ""
    readonly property string playerName: music ? music.playerName : ""
    readonly property string artUrl: music ? music.artUrl : ""
    readonly property bool hasMusic: track !== "" && showMusic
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
        running: (root.islandOpen || root.expanded) && root.hasMusic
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
        root.openIsland();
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
    readonly property string mode: timerActive && showTimer ? "timer" : (hasMusic ? "music" : "rest")
    property bool islandOpen: false

    // ------------------------------------------------------------------ pillola nella barra
    compactRepresentation: Item {
        id: compact
        readonly property real pillH: Math.max(14, Math.min(height - 4, 26))
        readonly property real baseW: root.mode === "rest" ? 12
                                    : root.mode === "timer" ? 150 : 232
        // al passaggio del mouse l'isola si gonfia un po', come la Dynamic Island
        readonly property bool hot: area.containsMouse || root.islandOpen || root.expanded
        readonly property real targetW: baseW + (hot ? (root.mode === "rest" ? 6 : 12) : 0)
        // larghezza animata a molla: anche gli altri elementi della barra
        // scorrono insieme all'isola invece di scattare
        property real animW: targetW
        Behavior on animW { SpringAnimation { spring: 3.4; damping: 0.3; epsilon: 0.2 } }
        // spenta da Impostazioni → Fork Island: larghezza 0 e pillola invisibile
        // (Plasma ignora "visible: false" sulla rappresentazione compatta e la
        // pillola restava disegnata fuori posto); riaccesa torna com'era
        property real onW: root.showIsland ? 1 : 0
        Behavior on onW { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Layout.minimumWidth: Math.ceil((animW + Kirigami.Units.smallSpacing * 2) * onW)
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth

        Rectangle {
            id: pill
            anchors.centerIn: parent
            width: compact.animW
            height: (root.mode === "rest" ? 12 : compact.pillH) + (compact.hot ? (root.mode === "rest" ? 6 : 2) : 0)
            radius: height / 2
            color: root.islandColor
            visible: compact.onW > 0
            opacity: compact.onW
            scale: (area.pressed ? 0.94 : 1) * (0.6 + 0.4 * compact.onW)
            Behavior on scale { SpringAnimation { spring: 4; damping: 0.35; epsilon: 0.005 } }
            Behavior on height { SpringAnimation { spring: 3.4; damping: 0.3; epsilon: 0.2 } }
            border.width: root.borderStyle === "none" ? 0 : (root.mode === "rest" ? 2 : 1.5)
            border.color: Qt.rgba(root.borderColor.r, root.borderColor.g, root.borderColor.b, root.mode === "rest" ? 0.7 : 0.55)
            clip: true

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
            id: area
            anchors.fill: parent
            enabled: root.showIsland
            hoverEnabled: true
            cursorShape: Qt.ArrowCursor
            onClicked: root.toggleIsland()
        }
    }

    // ------------------------------------------------------------------ isola grande
    // Di norma una finestra senza cornice (IslandWindow.qml). Se non si carica,
    // si usa il popup standard di Plasma (fullRepresentation qui sotto).
    Loader {
        id: islandWindow
        source: "IslandWindow.qml"
        onStatusChanged: {
            if (status === Loader.Error && source.toString().indexOf("IslandWindow") >= 0) {
                console.warn("forkos-island: IslandWindow non caricata, uso IslandPopup");
                source = "IslandPopup.qml";
            }
            if (status === Loader.Ready) console.log("forkos-island: finestra pronta:", source);
        }
        onLoaded: {
            item.island = root;
            item.edge = Qt.binding(() => Plasmoid.location);
            item.visualParent = Qt.binding(() => root.compactRepresentationItem);
        }
    }
    readonly property bool useWindow: islandWindow.status === Loader.Ready
    // se Plasma prova ad aprire il suo popup (con la cornice), si apre la nostra finestra
    onExpandedChanged: if (expanded) { expanded = false; if (useWindow) islandOpen = true; }
    property double lastClosed: 0
    onIslandOpenChanged: if (!islandOpen) lastClosed = Date.now()
    function toggleIsland() {
        // il clic sulla pillola chiude l'isola già aperta: non riaprirla subito
        if (useWindow && !islandOpen && Date.now() - lastClosed < 300) return;
        if (!showIsland) return;
        if (useWindow) islandOpen = !islandOpen;
        else console.warn("forkos-island: nessuna finestra disponibile");
    }
    function openIsland() {
        if (useWindow) islandOpen = true;
    }

    // Plasma vuole comunque una rappresentazione "piena": senza, mostra l'elemento
    // principale (vuoto) al posto della pillola. Questa non si apre mai: vedi onExpandedChanged.
    fullRepresentation: Item {
        Layout.preferredWidth: 1
        Layout.preferredHeight: 1
    }
}
