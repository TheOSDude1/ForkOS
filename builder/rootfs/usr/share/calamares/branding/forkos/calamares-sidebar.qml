/* ForkOS: barra dei passaggi dell'installer (GPL-3.0-or-later).
 * Anteprima approvata: docs/mockups/forkos-impostazioni-2.html (3 · Installer).
 * Numeri nei cerchi, spunta per i passaggi fatti, il passaggio attuale evidenziato. */
import io.calamares.ui 1.0
import io.calamares.core 1.0

import QtQuick 2.15
import QtQuick.Layouts 1.3

Rectangle {
    id: sideBar
    color: "#f1f3f7"
    anchors.fill: parent

    readonly property color accent: "#2563EB"
    readonly property color ink: "#15171c"
    readonly property color ink2: "#6b7280"
    // nomi ForkOS dei passaggi (welcome, locale, keyboard, partition, users,
    // summary, installazione, finished); se la sequenza cambia restano quelli di Calamares
    readonly property var names: ["Benvenuto", "Lingua e zona", "Tastiera", "Disco", "Utente", "Riepilogo", "Installazione", "Fine"]

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        anchors.topMargin: 22
        spacing: 2

        Row {
            Layout.leftMargin: 8
            Layout.bottomMargin: 20
            spacing: 10
            // logo ForkOS
            Canvas {
                width: 34; height: 21
                anchors.verticalCenter: parent.verticalCenter
                onPaint: {
                    var c = getContext("2d"); c.reset();
                    var k = Math.min(width / 375, height / 230); c.scale(k, k); c.translate(-30, -40);
                    c.lineCap = "round"; c.lineJoin = "round"; c.lineWidth = 34;
                    c.strokeStyle = sideBar.ink; c.beginPath(); c.moveTo(48, 58); c.lineTo(148, 150); c.lineTo(48, 242); c.stroke();
                    c.strokeStyle = "#22D3EE"; c.beginPath(); c.moveTo(186, 242); c.lineTo(356, 242); c.stroke();
                    c.beginPath(); c.moveTo(246, 242); c.bezierCurveTo(306, 242, 296, 110, 356, 110); c.stroke();
                    c.fillStyle = "#22D3EE"; c.beginPath(); c.arc(372, 242, 30, 0, 2 * Math.PI); c.fill();
                    c.strokeStyle = sideBar.ink; c.lineWidth = 16; c.beginPath(); c.arc(372, 110, 24, 0, 2 * Math.PI); c.stroke();
                }
            }
            Text { text: "ForkOS"; color: sideBar.ink; font.pixelSize: 17; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
        }

        Repeater {
            id: steps
            model: ViewManager
            Rectangle {
                readonly property bool current: index === ViewManager.currentStepIndex
                readonly property bool done: index < ViewManager.currentStepIndex
                Layout.fillWidth: true
                height: 38
                radius: 10
                color: current ? Qt.rgba(sideBar.accent.r, sideBar.accent.g, sideBar.accent.b, 0.14) : "transparent"
                Behavior on color { ColorAnimation { duration: 180 } }

                Rectangle {
                    id: dot
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22; height: 22; radius: 11
                    color: done ? sideBar.accent : "transparent"
                    border.width: 2
                    border.color: done || current ? sideBar.accent : sideBar.ink2
                    Text {
                        anchors.centerIn: parent
                        visible: !done
                        text: index + 1
                        color: current ? sideBar.accent : sideBar.ink2
                        font.pixelSize: 11; font.weight: Font.Bold
                    }
                    Canvas {   // spunta
                        anchors.fill: parent
                        visible: done
                        onPaint: {
                            var c = getContext("2d"); c.reset();
                            c.strokeStyle = "white"; c.lineWidth = 2; c.lineCap = "round"; c.lineJoin = "round";
                            c.beginPath(); c.moveTo(6.5, 11.5); c.lineTo(9.5, 14.5); c.lineTo(15.5, 8); c.stroke();
                        }
                    }
                }
                Text {
                    anchors.left: dot.right; anchors.leftMargin: 10
                    anchors.right: parent.right; anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: steps.count === sideBar.names.length ? sideBar.names[index] : display
                    elide: Text.ElideRight
                    color: current || done ? sideBar.ink : sideBar.ink2
                    font.pixelSize: 14
                    font.weight: current ? Font.DemiBold : Font.Normal
                }
            }
        }

        Item { Layout.fillHeight: true }

        Text {
            Layout.leftMargin: 10
            visible: debug.enabled
            text: "Debug"
            color: sideBar.ink2
            font.pixelSize: 12
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: debug.toggle() }
        }
    }
}
