// L'isola grande: la pillola stessa si allarga e si allunga fino a diventare
// l'isola, con una molla; in chiusura torna esattamente sulla pillola
// (approvato: docs/mockups/forkos-island-morph.html). La finestra che la
// contiene (IslandWindow.qml) sta sopra la pillola; "pillRect" è la posizione
// della pillola nelle coordinate di questa scheda.
import QtQuick
import QtQuick.Layouts

Item {
    id: card
    property var island
    property bool fromBottom: false        // isola nella taskbar in basso
    property bool fromRight: false         // l'isola cresce dal bordo destro della pillola
    property rect pillRect: Qt.rect(width / 2 - 20, pad, 40, 24)
    readonly property int pad: 16          // margine per il rimbalzo
    readonly property string shown: !island ? "rest" : (island.openView !== "" ? island.openView : island.mode)
    readonly property string view: shown === "timer" ? "timer" : shown === "claude" ? "claude" : "home"
    readonly property real fullW: view === "home" ? 390 : 340
    // i riquadri di HomeView hanno altezze diverse: decide lei
    property real homeH: 200
    readonly property real fullH: view === "timer" ? 176 : view === "claude" ? 150 : homeH + 36
    // misura mostrata: passa con una molla da una vista all'altra (es. quando parte il timer)
    property real curW: fullW
    property real curH: fullH
    Behavior on curW { enabled: shape.t > 0.9; SpringAnimation { spring: 3.2; damping: 0.3; epsilon: 0.3 } }
    Behavior on curH { enabled: shape.t > 0.9; SpringAnimation { spring: 3.2; damping: 0.3; epsilon: 0.3 } }
    readonly property real fullX: fromRight
        // bordo destro e bordo alto coincidono con quelli della pillola, anche
        // vicino al bordo dello schermo: la pillola resta coperta tutta
        ? Math.max(2, Math.min(width - 2 - curW, pillRect.x + pillRect.width - curW))
        : Math.max(pad, Math.min(width - pad - curW, pillRect.x + pillRect.width / 2 - curW / 2))
    readonly property real fullY: fromBottom ? pillRect.y + pillRect.height - curH : pillRect.y
    // la vista caricata cambia a metà della dissolvenza, non di colpo
    property string loadedView: view
    onViewChanged: {
        if (shape.t < 0.5) { loadedView = view; return; }
        swapAnim.restart();
    }
    SequentialAnimation {
        id: swapAnim
        NumberAnimation { target: content; property: "swapOpacity"; to: 0; duration: 110; easing.type: Easing.InQuad }
        ScriptAction { script: card.loadedView = card.view }
        NumberAnimation { target: content; property: "swapOpacity"; to: 1; duration: 200; easing.type: Easing.OutQuad }
    }
    // la forma copre ormai la pillola: main.qml la nasconde finché l'isola è aperta
    readonly property bool covering: shape.t > 0.15
    readonly property bool animating: openSpring.running || openPlain.running || closeAnim.running
    width: 390 + pad * 2
    height: fullH + pad * 2
    implicitWidth: width
    implicitHeight: height

    signal closed()
    signal outsideClicked(real x, real y)

    function openUp() { closeAnim.stop(); if (card.island && !card.island.bounce) openPlain.restart(); else openSpring.restart(); }
    function closeDown() { openSpring.stop(); openPlain.stop(); closeAnim.restart(); }
    function reset() { openSpring.stop(); openPlain.stop(); closeAnim.stop(); shape.t = 0; }

    // clic nel margine trasparente attorno all'isola: come un clic sul desktop
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: (mouse) => card.outsideClicked(mouse.x, mouse.y)
    }

    MorphShape {
        id: shape
        from: card.pillRect
        to: Qt.rect(card.fullX, card.fullY, card.curW, card.curH)
        fullRadius: 28
        color: card.island ? card.island.islandColor : "#0a0b0e"
        border.width: card.island && card.island.borderStyle !== "none" ? 1.5 : 0
        border.color: card.island ? Qt.rgba(card.island.borderColor.r, card.island.borderColor.g, card.island.borderColor.b, 0.55) : "transparent"

        // i clic sull'isola non arrivano al margine qui sotto
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Item {
            id: content
            x: shape.contentX
            y: shape.contentY
            width: card.curW; height: card.curH
            property real swapOpacity: 1
            opacity: shape.contentOpacity * swapOpacity
            visible: opacity > 0
            // Ogni vista è caricata a parte: se una non si carica, le altre funzionano
            // e al suo posto compare il motivo (utile per segnalare l'errore).
            Loader {
                id: viewLoader
                anchors.fill: parent; anchors.margins: 18
                active: !!card.island
                source: card.loadedView === "timer" ? "TimerView.qml" : card.loadedView === "claude" ? "ClaudeView.qml" : "HomeView.qml"
                onLoaded: item.island = card.island
                readonly property real homeWant: item && card.loadedView === "home" ? item.implicitHeight : 0
                onHomeWantChanged: if (homeWant > 40) card.homeH = Math.min(620, homeWant)
            }
            Text {
                anchors.fill: parent; anchors.margins: 18
                visible: viewLoader.status === Loader.Error
                text: "Questa vista di Fork Island non si è caricata.\nApri il menu Applicazioni → Diagnostica ForkOS"
                color: "#a3a9b6"; wrapMode: Text.Wrap; font.pixelSize: 12
            }
        }
    }

    // apertura: molla morbida con un piccolo rimbalzo (o senza, da Impostazioni)
    SpringAnimation { id: openSpring; target: shape; property: "t"; to: 1; spring: 3.0; damping: 0.27; mass: 1.0; epsilon: 0.002 }
    NumberAnimation { id: openPlain; target: shape; property: "t"; to: 1; duration: 320; easing.type: Easing.OutCubic }
    // chiusura: più decisa, senza rimbalzo, e atterra sulla pillola
    NumberAnimation {
        id: closeAnim
        target: shape; property: "t"; to: 0
        duration: 360; easing.type: Easing.OutCubic
        onFinished: card.closed()
    }
}
