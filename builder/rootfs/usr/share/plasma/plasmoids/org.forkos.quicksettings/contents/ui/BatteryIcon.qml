// Icona della batteria di ForkOS (anteprima: docs/mockups/forkos-fase2-ritocchi.html).
// Usata nella barra e nelle Impostazioni (Stile icona batteria).
import QtQuick

Row {
    id: bat
    property int level: 100
    property bool charging: false
    property string percent: "in"       // no | in | out
    property color ink: "white"
    property real size: 16              // altezza del disegno
    readonly property bool inside: percent === "in"
    readonly property bool inkLight: (ink.r + ink.g + ink.b) / 3 > 0.5
    readonly property color fill: charging ? "#34C759" : level <= 10 ? "#FF453A" : level <= 20 ? "#FDBC2F" : ink
    readonly property real k: size / 16
    spacing: 5 * k

    // fulmine: piccolo disegno, uguale ovunque
    component Bolt: Canvas {
        property color tone: "white"
        property color edge: "transparent"
        onToneChanged: requestPaint()
        onEdgeChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset();
            c.scale(width / 7.5, height / 11); c.translate(-9, -2.5);
            c.beginPath(); c.moveTo(13.6, 3.2); c.lineTo(9.8, 8.6); c.lineTo(12.5, 8.6); c.lineTo(11.5, 12.8);
            c.lineTo(15.4, 7.3); c.lineTo(12.7, 7.3); c.closePath();
            c.lineJoin = "round"; c.lineWidth = 1.4; c.strokeStyle = edge; c.stroke();
            c.fillStyle = tone; c.fill();
        }
    }

    Text {
        visible: bat.percent === "out"
        anchors.verticalCenter: parent.verticalCenter
        text: bat.level + "%"; color: bat.ink; font.pixelSize: Math.round(12 * bat.k)
    }
    Item {
        width: 28.5 * bat.k; height: bat.size
        anchors.verticalCenter: parent.verticalCenter
        Rectangle {
            id: body
            x: 0; y: 1.2 * bat.k; width: 25.6 * bat.k; height: 13.6 * bat.k; radius: 4.6 * bat.k
            color: "transparent"
            border.width: Math.max(1, 1.3 * bat.k); border.color: Qt.rgba(bat.ink.r, bat.ink.g, bat.ink.b, 0.55)
        }
        Rectangle {     // polo
            x: 26.7 * bat.k; y: 6 * bat.k; width: 1.7 * bat.k; height: 4 * bat.k; radius: width / 2
            color: Qt.rgba(bat.ink.r, bat.ink.g, bat.ink.b, 0.6)
        }
        Rectangle {     // carica
            readonly property real full: body.width - 5 * bat.k
            x: 2.5 * bat.k; y: body.y + 2.5 * bat.k
            width: Math.max(2 * bat.k, full * Math.max(0, Math.min(100, bat.level)) / 100); height: body.height - 5 * bat.k
            radius: Math.min(2.4 * bat.k, width / 2)
            color: bat.fill
            opacity: bat.inside && !bat.charging && bat.level > 20 ? 0.42 : 1
        }
        Text {
            visible: bat.inside
            anchors.centerIn: body
            text: bat.level; color: bat.ink
            font.pixelSize: Math.round(9.5 * bat.k); font.weight: Font.Bold
            style: Text.Outline; styleColor: bat.inkLight ? "#7010131b" : "#90ffffff"
        }
        Bolt {
            visible: !bat.inside && bat.charging
            anchors.centerIn: body; width: 7.5 * bat.k; height: 11 * bat.k
            tone: "white"; edge: "#10131b"
        }
    }
    Bolt {
        visible: bat.inside && bat.charging
        anchors.verticalCenter: parent.verticalCenter; width: 7 * bat.k; height: 10.3 * bat.k
        tone: "#34C759"
    }
}
