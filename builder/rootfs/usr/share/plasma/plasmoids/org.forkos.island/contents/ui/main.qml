/*
 * Fork Island — l'isola di ForkOS (GPL-3.0-or-later).
 *
 * Nella barra è una pillola nera che cambia forma con la stessa curva "a molla"
 * del design system:
 *   - a riposo: un puntino con l'anello del colore d'accento
 *   - musica:   copertina, titolo, artista e barre animate
 *   - timer:    icona, "Timer" e conto alla rovescia arancione
 *   - Claude:   cronometro mentre Claude Code risponde (hook in ~/.claude/settings.json)
 * Cliccando si apre l'isola grande, sotto la barra (o sopra la taskbar):
 *   - riquadri Musica, Sistema (tre misure a scelta) e uno libero (timer rapido,
 *     promemoria, meteo…), nell'ordine scelto nelle Impostazioni (HomeView.qml)
 *   - Timer (anello, pausa, +1 min, annulla)
 * La musica arriva da qualsiasi lettore compatibile MPRIS (Firefox, VLC, Spotify…).
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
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
                  : root.hasClaude ? "Claude Code: " + root.fmt(root.claudeSecs)
                  : root.hasMusic ? root.track + " · " + root.artist
                  : "Clic per stato del sistema e timer"

    // ------------------------------------------------------------------ colori
    function hex(v, d) { return /^#[0-9a-fA-F]{6}$/.test(v || "") ? v : d; }
    // sfondo scelto in Impostazioni; con uno sfondo chiaro i testi diventano scuri
    readonly property color islandColor: hex(prefs.Background, "#0a0b0e")
    readonly property bool lightIsland: islandColor.r * 0.299 + islandColor.g * 0.587 + islandColor.b * 0.114 > 0.6
    readonly property color textColor: lightIsland ? "#15171c" : "#f3f4f7"
    readonly property color subColor: lightIsland ? "#4b5160" : "#a3a9b6"
    readonly property color softColor: lightIsland ? Qt.rgba(0, 0, 0, 0.10) : Qt.rgba(1, 1, 1, 0.10)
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
    readonly property bool showClaude: prefs.Claude !== "false"
    readonly property bool showNotifs: prefs.Notifications !== "false"
    // barre di CPU, RAM ecc.: colore di sistema o personalizzato
    readonly property color barColor: prefs.Bar === "custom" ? hex(prefs.BarColor, "#22D3EE") : accent
    // tre misure nel riquadro "Sistema" e ordine dei riquadri
    readonly property var metrics: {
        var ok = ["cpu", "gpu", "ram", "temp", "fan", "disk", "net", "batt"], l = (prefs.Metrics || "").split(",").filter(x => ok.indexOf(x) >= 0);
        return l.length === 3 ? l : ["cpu", "ram", "temp"];
    }
    readonly property var boxOrder: {
        var all = ["music", "system", "extra"], l = (prefs.Order || "").split(",").filter((x, i, a) => all.indexOf(x) >= 0 && a.indexOf(x) === i);
        return l.concat(all.filter(x => l.indexOf(x) < 0));
    }
    // riquadro libero: timer | reminder | event | weather | none
    readonly property string extraBox: prefs.Extra || (prefs.QuickTimer === "false" ? "none" : "timer")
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

    // ------------------------------------------------------------------ Claude Code
    // Mentre Claude risponde: stellina che gira e cronometro; a risposta finita,
    // "pronta" con il tempo totale per 6 secondi.
    readonly property color claudeColor: "#e9a07a"
    Loader { id: claudeSrc; source: "ClaudeSource.qml" }
    readonly property var claude: claudeSrc.item
    property double nowMs: Date.now()
    Timer {
        interval: 500; repeat: true
        running: !!root.claude && root.claude.state !== "idle"
        triggeredOnStart: true
        onTriggered: root.nowMs = Date.now()
    }
    readonly property string claudeState: {
        if (!claude || !showClaude) return "idle";
        var st = claude.state;
        if (st === "done" && nowMs - claude.end > 6000) return "idle";
        return st;
    }
    readonly property bool hasClaude: claudeState !== "idle"
    readonly property real claudeSecs: !claude ? 0
        : Math.max(0, ((claudeState === "done" ? claude.end : nowMs) - claude.start) / 1000)
    readonly property string claudeCwd: claude ? claude.cwd : ""
    readonly property int claudeRunning: claude ? claude.running : 0
    function shellQuote(t) { return "'" + String(t).replace(/'/g, "'\\''") + "'"; }
    function runCommand(cmd) { if (alarm.item) alarm.item.run(cmd); }

    // ------------------------------------------------------------------ stato
    // "rest" | "music" | "timer" | "claude": timer, poi Claude, poi musica
    readonly property string mode: timerActive && showTimer ? "timer" : hasClaude ? "claude" : (hasMusic ? "music" : "rest")
    // Più attività insieme (come la Dynamic Island): la prima nella pillola,
    // le altre come palline accanto (al massimo 3 in tutto).
    readonly property var activities: {
        var a = [];
        if (timerActive && showTimer) a.push("timer");
        if (hasClaude) a.push("claude");
        if (hasMusic) a.push("music");
        return a;
    }
    readonly property var extras: activities.slice(1, 3)
    // vista dell'isola aperta: "" = quella della pillola; o una pallina cliccata
    property string openView: ""
    onActivitiesChanged: if (openView !== "" && activities.indexOf(openView) < 0) openView = ""
    property bool islandOpen: false
    // l'isola aperta copre la pillola (IslandOverlay.qml): la pillola si nasconde
    property bool pillCovered: false

    // ------------------------------------------------------------------ pillola nella barra
    compactRepresentation: Item {
        id: compact
        // per la finestra dell'isola, che si mette sopra la pillola
        readonly property Item pillItem: pill
        // cosa c'è in un punto dello schermo: "pill", la vista di una pallina, o ""
        function viewAt(gx, gy) {
            var p = pill.mapFromGlobal(gx, gy);
            if (p.x >= 0 && p.y >= -4 && p.x <= pill.width && p.y <= pill.height + 4) return "pill";
            for (var i = 0; i < bubbles.children.length; i++) {
                var b = bubbles.children[i];
                if (b.bubbleView === undefined) continue;
                var q = b.mapFromGlobal(gx, gy);
                if (q.x >= -3 && q.y >= -4 && q.x <= b.width + 3 && q.y <= b.height + 4) return b.bubbleView;
            }
            return "";
        }
        readonly property real scrX: Screen.virtualX
        readonly property real scrW: Screen.width
        readonly property real pillH: Math.max(14, Math.min(height - 4, 26))
        readonly property real baseW: root.mode === "rest" ? 12
                                    : root.mode === "timer" ? 150 : root.mode === "claude" ? 172 : 232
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
        readonly property real bubbleW: root.extras.length * 30
        property real animB: bubbleW
        Behavior on animB { SpringAnimation { spring: 3.4; damping: 0.3; epsilon: 0.2 } }
        Layout.minimumWidth: Math.ceil((animW + animB + Kirigami.Units.smallSpacing * 2) * onW)
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth

        Rectangle {
            id: pill
            anchors.right: parent.right
            anchors.rightMargin: Kirigami.Units.smallSpacing
            anchors.verticalCenter: parent.verticalCenter
            width: compact.animW
            height: (root.mode === "rest" ? 12 : compact.pillH) + (compact.hot ? (root.mode === "rest" ? 6 : 2) : 0)
            radius: height / 2
            color: root.islandColor
            visible: compact.onW > 0
            opacity: compact.onW * (root.pillCovered ? 0 : 1)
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
        // Claude Code compatto
        RowLayout {
            parent: pill
            anchors.fill: parent
            anchors.leftMargin: 7; anchors.rightMargin: 10
            spacing: 6
            visible: opacity > 0
            opacity: root.mode === "claude" && pill.width > 140 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Item {
                Layout.preferredWidth: 16; Layout.preferredHeight: 16
                Sparkle { anchors.fill: parent; visible: root.claudeState !== "done"; color: root.claudeColor; spinning: root.claudeState === "run" }
                Rectangle {
                    anchors.fill: parent; radius: 8; color: "#22c55e"; visible: root.claudeState === "done"
                    Text { anchors.centerIn: parent; text: "✓"; color: "white"; font.pixelSize: 10; font.weight: Font.Bold }
                }
            }
            Text {
                text: root.claudeState === "done" ? "Claude · pronta" : root.claudeState === "wait" ? "Claude · tocca a te" : "Claude"
                color: root.claudeState === "run" ? root.textColor : root.subColor
                font.pixelSize: 12
            }
            Item { Layout.fillWidth: true }
            Text { text: root.fmt(root.claudeSecs); color: root.claudeColor; font.pixelSize: 12; font.weight: Font.DemiBold }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            enabled: root.showIsland
            hoverEnabled: true
            cursorShape: Qt.ArrowCursor
            onClicked: root.toggleIsland("")
        }
        // palline delle altre attività, a sinistra della pillola
        Row {
            id: bubbles
            anchors.right: pill.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            layoutDirection: Qt.RightToLeft
            visible: compact.onW > 0
            opacity: compact.onW
            Repeater {
                model: root.extras
                Rectangle {
                    id: bub
                    readonly property string bubbleView: modelData
                    width: 24; height: 24; radius: 12
                    color: root.islandColor
                    border.width: root.borderStyle === "none" ? 0 : 1.5
                    border.color: Qt.rgba(root.borderColor.r, root.borderColor.g, root.borderColor.b, 0.55)
                    scale: 0.2
                    Component.onCompleted: grow.start()
                    SpringAnimation { id: grow; target: bub; property: "scale"; to: 1; spring: 3.4; damping: 0.3; epsilon: 0.005 }
                    Kirigami.Icon {
                        anchors.centerIn: parent; width: 13; height: 13
                        visible: modelData === "timer"
                        source: "chronometer"; isMask: true; color: root.timerColor
                    }
                    Sparkle {
                        anchors.centerIn: parent; width: 13; height: 13
                        visible: modelData === "claude"
                        color: root.claudeColor; spinning: root.claudeState === "run"
                    }
                    Equalizer {
                        anchors.centerIn: parent; width: 11; height: 11
                        visible: modelData === "music"
                        active: root.playing; barColor: root.accent; barMax: 10
                    }
                    MouseArea {
                        id: bubArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.ArrowCursor
                        onClicked: root.toggleIsland(modelData)
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------------ isola grande
    // Di norma una finestra senza cornice (IslandWindow.qml). Se non si carica,
    // si usa il popup standard di Plasma (fullRepresentation qui sotto).
    Loader {
        id: islandWindow
        source: "IslandOverlay.qml"
        onStatusChanged: {
            // senza layer-shell: finestra di Plasma (si apre sotto la barra)
            if (status === Loader.Error && source.toString().indexOf("IslandOverlay") >= 0) {
                console.warn("forkos-island: IslandOverlay non caricata (manca qml6-module-org-kde-layershell?), uso IslandWindow");
                source = "IslandWindow.qml";
                return;
            }
            if (status === Loader.Error && source.toString().indexOf("IslandWindow") >= 0) {
                console.warn("forkos-island: IslandWindow non caricata, uso IslandPopup");
                source = "IslandPopup.qml";
            }
            if (status === Loader.Ready) console.log("forkos-island: finestra pronta:", source);
        }
        onLoaded: {
            item.island = root;
            item.edge = Qt.binding(() => Plasmoid.location);
            if (item.anchorItem !== undefined) item.anchorItem = Qt.binding(() => root.compactRepresentationItem);
            else item.visualParent = Qt.binding(() => root.compactRepresentationItem);
        }
    }
    readonly property bool useWindow: islandWindow.status === Loader.Ready

    // notifiche dentro l'isola (IslandNotifs.qml); spente → riquadri della campanella
    Loader {
        id: notifs
        active: root.showIsland && root.showNotifs
        source: "IslandNotifs.qml"
        onStatusChanged: if (status === Loader.Error) console.warn("forkos-island: notifiche nell'isola non disponibili")
        onLoaded: {
            item.island = root;
            item.edge = Qt.binding(() => Plasmoid.location);
            item.anchorItem = Qt.binding(() => root.compactRepresentationItem);
        }
    }
    // se Plasma prova ad aprire il suo popup (con la cornice), si apre la nostra finestra
    onExpandedChanged: if (expanded) { expanded = false; if (useWindow) islandOpen = true; }
    property double lastClosed: 0
    onIslandOpenChanged: if (!islandOpen) lastClosed = Date.now()
    function toggleIsland(view) {
        view = view || "";
        // isola aperta su un'altra attività: passa a quella senza chiudere
        if (useWindow && islandOpen && view !== openView) { openView = view; return; }
        // il clic sulla pillola chiude l'isola già aperta: non riaprirla subito
        if (useWindow && !islandOpen && Date.now() - lastClosed < 300) return;
        if (!showIsland) return;
        if (!islandOpen) openView = view;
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
