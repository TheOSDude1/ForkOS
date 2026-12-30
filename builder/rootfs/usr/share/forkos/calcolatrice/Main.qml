/*
 * Calcolatrice ForkOS (GPL-3.0-or-later).
 * Anteprima approvata: docs/mockups/forkos-calcolatrice.html
 */
import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import "calc.js" as Calc

Window {
    id: win
    title: "Calcolatrice"
    visible: true
    width: 340
    height: scientific ? 700 : 560
    minimumWidth: 280
    minimumHeight: scientific ? 600 : 470

    // ---------- colori (seguono tema chiaro/scuro e colore d'accento) ----------
    SystemPalette { id: pal; colorGroup: SystemPalette.Active }
    readonly property bool dark: pal.window.hslLightness < 0.5
    readonly property color accent: pal.highlight
    readonly property color bg: dark ? "#16181e" : "#fcfcfe"
    readonly property color ink: dark ? "#eceef3" : "#15171c"
    readonly property color ink2: dark ? "#8a909c" : "#8a909c"
    readonly property color keyBg: dark ? "#2a2e37" : "#dde1e9"
    readonly property color fnBg: dark ? "#3a3f4a" : "#c9cfda"
    readonly property color opBg: dark ? Qt.darker(accent, 2.2) : Qt.lighter(accent, 1.85)
    readonly property color opInk: dark ? Qt.lighter(accent, 1.7) : accent
    // finestra trasparente con lo sfondo sfocato (vedi python/forkos_vetro.py)
    readonly property real glassK: typeof glass !== "undefined" ? glass : 1
    color: Qt.rgba(bg.r, bg.g, bg.b, glassK)

    // ---------- stato ----------
    property bool scientific: false
    property string expr: ""
    property string lastExpr: ""          // calcolo precedente (riga piccola in alto)
    property bool justEvaluated: false
    property string error: ""
    property bool showHistory: false
    ListModel { id: history }

    function press(key) {
        error = "";
        if (key === "C") { expr = ""; lastExpr = ""; justEvaluated = false; return; }
        if (key === "⌫") { expr = Calc.backspace(expr); justEvaluated = false; return; }
        if (key === "±") { expr = Calc.negate(expr); justEvaluated = false; return; }
        if (key === "=") { equals(); return; }
        // dopo "=": una cifra comincia un calcolo nuovo, un'operazione continua dal risultato
        if (justEvaluated && (/[0-9.(π]/.test(key) || "sctr".indexOf(key) >= 0)) expr = "";
        justEvaluated = false;
        expr = Calc.input(expr, key);
    }
    function equals() {
        if (expr === "") return;
        try {
            var v = Calc.evaluate(expr);
            var shown = Calc.display(expr);
            var res = Calc.formatNumber(v);
            lastExpr = shown + " =";
            history.insert(0, { q: shown, a: res });
            if (history.count > 50) history.remove(50);
            expr = Calc.toExpr(v);
            justEvaluated = true;
            popAnim.restart(); slideUp.restart(); fadeIn.restart();
        } catch (e) {
            error = e.message === "divisione per zero" ? "Impossibile dividere per zero"
                  : e.message === "sintassi" ? "Calcolo non completo" : "Errore: " + e.message;
            shakeAnim.restart();
        }
    }
    readonly property string bigText: error !== "" ? error
                                     : justEvaluated ? Calc.formatNumber(parseFloat(expr))
                                     : Calc.display(expr)

    // ---------- tastiera ----------
    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: (event) => {
            var t = event.text;
            var k = event.key;
            if (k === Qt.Key_Return || k === Qt.Key_Enter || t === "=") win.press("=");
            else if (k === Qt.Key_Backspace) win.press("⌫");
            else if (k === Qt.Key_Escape || k === Qt.Key_Delete) { if (win.showHistory) win.showHistory = false; else win.press("C"); }
            else if (t >= "0" && t <= "9") win.press(t);
            else if (t === "," || t === ".") win.press(".");
            else if (t === "+" || t === "-" || t === "(" || t === ")" || t === "%" || t === "^") win.press(t);
            else if (t === "*" || t === "x" || t === "X") win.press("*");
            else if (t === "/" || t === ":") win.press("/");
            else if (t === "p") win.press("π");
            else return;
            event.accepted = true;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 8
        spacing: 0

        // Base / Scientifica: la pillola chiara scorre sotto la scheda scelta
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: tabRow.implicitWidth
            implicitHeight: 26
            Rectangle {
                id: tabPill
                readonly property Item target: tabRow.children[win.scientific ? 1 : 0]
                x: target ? target.x : 0
                width: target ? target.width : 0
                height: 26; radius: 13
                color: win.keyBg
                Behavior on x { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
                Behavior on width { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.3 } }
            }
            Row {
                id: tabRow
                spacing: 6
                Repeater {
                    model: ["Base", "Scientifica"]
                    Item {
                        readonly property bool on: (index === 1) === win.scientific
                        width: tabText.implicitWidth + 24; height: 26
                        Text {
                            id: tabText; anchors.centerIn: parent; text: modelData
                            font.pixelSize: 12; font.weight: Font.Medium
                            color: parent.on ? win.ink : win.ink2
                            Behavior on color { ColorAnimation { duration: 180 } }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; onClicked: win.scientific = index === 1 }
                    }
                }
            }
        }

        // display
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 24; Layout.rightMargin: 24; Layout.topMargin: 6; Layout.bottomMargin: 12
            spacing: 2
            Item { Layout.fillHeight: true }
            Text {
                id: small
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                transform: Translate { id: smallT }
                NumberAnimation { id: slideUp; target: smallT; property: "y"; from: 26; to: 0; duration: 320; easing.type: Easing.OutCubic }
                NumberAnimation { id: fadeIn; target: small; property: "opacity"; from: 0; to: 1; duration: 320 }
                text: win.lastExpr !== "" ? win.lastExpr : (history.count ? "Cronologia" : " ")
                font.pixelSize: 15; color: histArea.containsMouse ? win.accent : win.ink2
                elide: Text.ElideLeft
                MouseArea { id: histArea; anchors.fill: parent; hoverEnabled: true; enabled: history.count > 0; cursorShape: Qt.ArrowCursor; onClicked: win.showHistory = true }
            }
            Text {
                id: big
                transformOrigin: Item.Right
                SequentialAnimation {
                    id: popAnim
                    NumberAnimation { target: big; property: "scale"; from: 0.82; to: 1.06; duration: 170; easing.type: Easing.OutCubic }
                    NumberAnimation { target: big; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2 }
                }
                SequentialAnimation {
                    id: shakeAnim
                    loops: 1
                    NumberAnimation { target: shakeT; property: "x"; to: -10; duration: 50 }
                    NumberAnimation { target: shakeT; property: "x"; to: 9; duration: 70 }
                    NumberAnimation { target: shakeT; property: "x"; to: -6; duration: 60 }
                    NumberAnimation { target: shakeT; property: "x"; to: 3; duration: 50 }
                    NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 50 }
                }
                transform: Translate { id: shakeT }
                Layout.fillWidth: true
                Layout.preferredHeight: 70
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignBottom
                text: win.bigText
                color: win.error !== "" ? "#ef4444" : win.ink
                font.family: "Inter"
                font.weight: Font.Light
                font.pixelSize: win.error !== "" ? 24 : 56
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 20
                elide: Text.ElideLeft
            }
        }

        // tasti
        GridLayout {
            id: keys
            Layout.fillWidth: true
            Layout.leftMargin: 18; Layout.rightMargin: 18; Layout.bottomMargin: 20
            columns: 4
            rowSpacing: 10; columnSpacing: 10
            readonly property var sci: [
                ["sin", "s", "f"], ["cos", "c", "f"], ["tan", "t", "f"], ["π", "π", "f"],
                ["√", "r", "f"], ["x²", "²", "f"], ["(", "(", "f"], [")", ")", "f"],
                ["C", "C", "f"], ["⌫", "⌫", "f"], ["%", "%", "f"], ["÷", "/", "op"]
            ]
            readonly property var basic: [
                ["C", "C", "f"], ["±", "±", "f"], ["%", "%", "f"], ["÷", "/", "op"]
            ]
            readonly property var digits: [
                ["7", "7", "n"], ["8", "8", "n"], ["9", "9", "n"], ["×", "*", "op"],
                ["4", "4", "n"], ["5", "5", "n"], ["6", "6", "n"], ["−", "-", "op"],
                ["1", "1", "n"], ["2", "2", "n"], ["3", "3", "n"], ["+", "+", "op"],
                ["0", "0", "z"], [",", ".", "n"], ["=", "=", "eq"]
            ]
            Repeater {
                model: (win.scientific ? keys.sci : keys.basic).concat(keys.digits)
                Rectangle {
                    id: key
                    readonly property string kind: modelData[2]
                    Layout.fillWidth: true
                    Layout.columnSpan: kind === "z" ? 2 : 1
                    Layout.preferredWidth: kind === "z" ? 2 : 1     // colonne uguali
                    Layout.preferredHeight: win.scientific ? 54 : 64
                    radius: 22
                    color: kind === "eq" ? win.accent : kind === "op" ? win.opBg : kind === "f" ? win.fnBg : win.keyBg
                    scale: keyArea.pressed ? 0.93 : (keyArea.containsMouse ? 1.02 : 1)
                    Behavior on scale { SpringAnimation { spring: 5; damping: 0.32; epsilon: 0.004 } }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: key.kind === "z" ? undefined : parent.horizontalCenter
                        x: 26
                        text: modelData[0]
                        font.family: "Inter"
                        font.pixelSize: key.kind === "f" ? 19 : (key.kind === "op" ? 24 : 22)
                        color: key.kind === "eq" ? "white" : key.kind === "op" ? win.opInk : win.ink
                    }
                    // comparsa a cascata (cambio Base/Scientifica)
                    opacity: 0
                    transform: Translate { id: keyT; y: 14 }
                    Component.onCompleted: appear.start()
                    ParallelAnimation {
                        id: appear
                        SequentialAnimation {
                            PauseAnimation { duration: index * 14 }
                            ParallelAnimation {
                                NumberAnimation { target: key; property: "opacity"; to: 1; duration: 220 }
                                NumberAnimation { target: keyT; property: "y"; to: 0; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                            }
                        }
                    }
                    // onda che parte dal punto premuto
                    Item {
                        anchors.fill: parent
                        clip: true
                        Rectangle {
                            id: ripple
                            width: 0; height: width; radius: width / 2
                            color: key.kind === "eq" ? "white" : win.accent
                            opacity: 0
                            ParallelAnimation {
                                id: rippleAnim
                                NumberAnimation { target: ripple; property: "width"; from: 10; to: key.width * 2.4; duration: 420; easing.type: Easing.OutCubic }
                                NumberAnimation { target: ripple; property: "opacity"; from: 0.28; to: 0; duration: 480; easing.type: Easing.OutQuad }
                            }
                            x: rippleX - width / 2
                            y: rippleY - width / 2
                            property real rippleX: 0
                            property real rippleY: 0
                        }
                    }
                    MouseArea {
                        id: keyArea; anchors.fill: parent; hoverEnabled: true
                        onPressed: (m) => { ripple.rippleX = m.x; ripple.rippleY = m.y; rippleAnim.restart(); }
                        onClicked: win.press(modelData[1])
                    }
                }
            }
        }
    }

    // ---------- cronologia ----------
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, win.showHistory ? 0.25 : 0)
        visible: opacity > 0 || win.showHistory
        Behavior on color { ColorAnimation { duration: 150 } }
        MouseArea { anchors.fill: parent; enabled: win.showHistory; onClicked: win.showHistory = false }
    }
    Rectangle {
        id: sheet
        width: parent.width - 24
        x: 12
        height: Math.min(parent.height * 0.7, histList.contentHeight + 70)
        y: win.showHistory ? 12 : -height - 20
        Behavior on y { SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.5 } }
        radius: 22
        color: win.dark ? "#20232b" : "#ffffff"
        border.width: 1
        border.color: win.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0.06, 0.08, 0.12, 0.08)
        RowLayout {
            id: sheetHead
            x: 18; y: 14; width: parent.width - 36
            Text { text: "Cronologia"; font.pixelSize: 15; font.weight: Font.DemiBold; color: win.ink; Layout.fillWidth: true }
            Text {
                text: "Cancella"; font.pixelSize: 12; color: win.ink2
                MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor; onClicked: { history.clear(); win.lastExpr = ""; win.showHistory = false; } }
            }
        }
        ListView {
            id: histList
            anchors.top: sheetHead.bottom; anchors.topMargin: 10
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.leftMargin: 18; anchors.rightMargin: 18; anchors.bottomMargin: 12
            clip: true
            model: history
            delegate: Item {
                width: histList.width; height: 38
                Text { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.6; text: q; elide: Text.ElideRight; font.pixelSize: 13; color: win.ink2 }
                Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: a; font.pixelSize: 15; font.weight: Font.DemiBold; color: win.ink }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: win.dark ? Qt.rgba(1, 1, 1, 0.06) : "#eef0f4" }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.ArrowCursor
                    // riusa il risultato
                    onClicked: { win.expr = Calc.toExpr(parseFloat(a.replace(/\./g, "").replace(",", ".").replace(" × 10^", "e"))); win.justEvaluated = true; win.showHistory = false; }
                }
            }
        }
    }
}
