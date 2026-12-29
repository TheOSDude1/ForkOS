// Contenuto della modalità modifica: sfondo scurito e sfocato, poi i widget
// (ModificaWidget.qml) oppure barra e dock (ModificaBarra.qml).
import QtQuick
import QtQuick.Effects

Item {
    id: ed
    signal closed()
    readonly property var st: JSON.parse(backend.state())
    // colori, usati da tutti i pezzi
    readonly property bool dark: st.dark
    readonly property color accent: st.accent
    readonly property color ink: dark ? "#eceef3" : "#15171c"
    readonly property color ink2: dark ? "#a3a9b6" : "#5d6472"
    readonly property color line: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0.06, 0.08, 0.12, 0.12)
    readonly property color chip: dark ? "#343945" : "#e3e7ee"
    readonly property color glass: dark ? Qt.rgba(30/255, 33/255, 42/255, 0.94) : Qt.rgba(250/255, 251/255, 253/255, 0.95)
    readonly property color card: dark ? Qt.rgba(32/255, 35/255, 43/255, 0.80) : Qt.rgba(252/255, 252/255, 254/255, 0.84)
    property bool saving: false
    property string message: ""

    opacity: 0
    Component.onCompleted: { opacity = 1; forceActiveFocus(); }
    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    focus: true
    Keys.onEscapePressed: if (!saving) close()
    Keys.onReturnPressed: done()

    function close() { opacity = 0; quitTimer.start(); }
    Timer { id: quitTimer; interval: 240; onTriggered: ed.closed() }
    function done() {
        if (saving) return;
        var c = part.item ? part.item.result() : null;
        if (!c) { close(); return; }
        saving = true;
        backend.apply(c[0], c[1]);
        giveUp.start();
    }
    Timer { id: giveUp; interval: 15000; onTriggered: ed.close() }
    Connections {
        target: backend
        function onApplied(ok) {
            giveUp.stop();
            if (ok) { settle.start(); return; }
            ed.saving = false;
            ed.message = "Non sono riuscito ad applicare le modifiche. Riprova, o premi Annulla per uscire.";
        }
    }
    // Plasma finisce di disegnare sotto lo strato, poi lo strato si dissolve
    Timer { id: settle; interval: 700; onTriggered: ed.close() }

    Rectangle { anchors.fill: parent; color: "#101a33" }
    Image {
        id: wall
        anchors.fill: parent
        source: ed.st.wallFile ? "file://" + encodeURI(ed.st.wallFile) : ""
        sourceSize.width: 960                 // tanto è sfocato
        fillMode: Image.PreserveAspectCrop
        visible: false
    }
    MultiEffect { anchors.fill: parent; source: wall; visible: wall.status === Image.Ready; blurEnabled: true; blur: 0.7; blurMax: 32; autoPaddingEnabled: false }
    Rectangle { anchors.fill: parent; color: "black"; opacity: 0.42 }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }      // niente passa al desktop

    Loader {
        id: part
        anchors.fill: parent
        enabled: !ed.saving
        Component.onCompleted: setSource(ed.st.what === "widget" ? "ModificaWidget.qml" : "ModificaBarra.qml", { ed: ed })
    }

    Rectangle {     // avvisi e attesa
        visible: ed.saving || ed.message !== ""
        anchors.horizontalCenter: parent.horizontalCenter; y: 64; z: 100
        width: msg.implicitWidth + 40; height: 42; radius: 21
        color: ed.glass; border.width: 1; border.color: ed.line
        Text { id: msg; anchors.centerIn: parent; text: ed.saving ? "Applico le modifiche…" : ed.message; color: ed.ink; font.pixelSize: 14 }
    }
}
