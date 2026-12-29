// Promemoria: gli stessi dell'app Promemoria (~/.local/share/forkos/promemoria.json).
// Si aggiungono qui, si spuntano con un clic, si tolgono con la ×; un clic sul
// titolo apre l'app.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

Card {
    id: card
    implicitHeight: col.implicitHeight + 24
    readonly property string helper: "/usr/bin/forkos-promemoria"
    property var all: []
    // da fare prima (per data), quanti ce ne stanno; quelli spuntati restano un attimo
    readonly property var items: {
        var l = all.filter(it => !it.done || it.id === justDone);
        l.sort((a, b) => ((a.due || "9") + (a.time || "99")).localeCompare((b.due || "9") + (b.time || "99")));
        return l.slice(0, Math.max(1, Math.floor((height - 86) / 29)));
    }
    property string justDone: ""
    Loader { id: runner; source: "Runner.qml" }
    Connections {
        target: runner.item
        ignoreUnknownSignals: true
        function onOutput(cmd, out) {
            if (cmd === card.helper + " json") {
                try { card.all = JSON.parse(out).items || []; } catch (e) {}
            } else if (cmd.indexOf(card.helper) === 0) {
                card.refresh();
            }
        }
    }
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function run(args) { if (runner.item) runner.item.run(helper + " " + args); }
    function refresh() { run("json"); }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: card.refresh() }
    Timer { id: clearDone; interval: 900; onTriggered: card.justDone = "" }
    function toggle(i) { var it = items[i]; if (!it.done) { justDone = it.id; clearDone.restart(); } it.done = !it.done; all = all.slice(); run("toggle " + q(it.id)); }
    function remove(i) { var id = items[i].id; all = all.filter(x => x.id !== id); run("remove " + q(id)); }
    function add(t) { t = t.trim(); if (t === "") return; all = all.concat([{ id: "nuovo", text: t, done: false, due: "", time: "" }]); run("add " + q(t)); }

    ColumnLayout {
        id: col
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: 14
        spacing: 2
        Text {
            text: "Promemoria"; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 11; font.weight: Font.Medium; Layout.bottomMargin: 4
            MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.ArrowCursor; onClicked: runner.item && runner.item.run("forkos-promemoria") }
        }
        Repeater {
            model: card.items
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Rectangle {
                    width: 18; height: 18; radius: 6
                    color: modelData.done ? (card.w ? card.w.accent : "blue") : "transparent"
                    border.width: 2
                    border.color: modelData.done ? (card.w ? card.w.accent : "blue") : (card.w ? card.w.ink2 : "gray")
                    Text { anchors.centerIn: parent; visible: modelData.done; text: "✓"; color: "white"; font.pixelSize: 12; font.weight: Font.Bold }
                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.ArrowCursor; onClicked: card.toggle(index) }
                }
                Text {
                    Layout.fillWidth: true
                    text: modelData.text
                    font.pixelSize: 13; font.strikeout: modelData.done
                    color: modelData.done ? (card.w ? card.w.ink2 : "gray") : (card.w ? card.w.ink : "black")
                    elide: Text.ElideRight
                    Layout.topMargin: 4; Layout.bottomMargin: 4
                }
                Text {
                    text: "×"; font.pixelSize: 16
                    color: card.w ? card.w.ink2 : "gray"
                    opacity: rowHover.containsMouse ? 1 : 0.35
                    MouseArea { id: rowHover; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.ArrowCursor; onClicked: card.remove(index) }
                }
            }
        }
        Text { visible: card.items.length === 0; text: "Nessun promemoria"; color: card.w ? card.w.ink2 : "gray"; font.pixelSize: 13; Layout.bottomMargin: 4 }
        QQC2.TextField {
            Layout.fillWidth: true
            Layout.topMargin: 4
            placeholderText: "Nuovo promemoria…"
            onAccepted: { card.add(text); text = ""; }
        }
    }
}
