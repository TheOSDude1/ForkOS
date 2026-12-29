/*
 * Schermata di accesso ForkOS (tema SDDM, GPL-3.0-or-later).
 * Stessa schermata del blocco (share/forkos/lockscreen/LockScreen.qml): prima
 * sfondo nitido e orologio grande, poi al primo tasto o clic sfocatura e password.
 * Se si cambia una delle due, cambiare anche l'altra.
 * Sfondo, orologio e layout arrivano da theme.conf.user, scritto da
 * /usr/libexec/forkos/forkos-accesso con le scelte dell'ultimo utente che le ha
 * cambiate. In più: scelta dell'utente, sessione, sospendi, riavvia, spegni.
 * Anteprima approvata: docs/mockups/forkos-fase3-4.html
 * Usa solo QtQuick (e QtQuick.Effects per la sfocatura, se c'è la grafica
 * accelerata): niente moduli di Plasma, così funziona anche prima dell'accesso.
 */
import QtQuick
import QtQuick.Window

Rectangle {
    id: root
    width: 1280; height: 800
    color: config.color || "#1d3c8f"

    // ---------- scelte fatte in Impostazioni → Sfondo e stili → Lock screen ----------
    function opt(k, d) { var v = config[k]; return v === undefined || v === null || String(v) === "" ? d : String(v); }
    readonly property string layoutId: { var l = opt("forkosLayout", "center"); return l === "left" || l === "bottom" ? l : "center"; }
    readonly property bool centered: layoutId === "center"

    // ---------- stato ----------
    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string message: ""
    property bool busy: false
    property bool uiVisible: false         // come nel blocco: la password compare al primo tasto o clic
    function showUi() { uiVisible = true; hideTimer.restart(); password.forceActiveFocus(); }
    Timer {
        id: hideTimer; interval: 15000
        onTriggered: {
            if (password.text === "" && manualUser.text === "" && !root.busy && !root.done && !sessionMenu.open) root.uiVisible = false;
            else restart();
        }
    }
    property bool done: false              // accesso riuscito: animazione d'uscita
    readonly property int userCount: users.count
    readonly property real s: Math.max(0.75, Math.min(1.4, height / 900))   // scala per schermi piccoli o grandi
    readonly property color accent: "#2563EB"
    property alias passwordText: password.text           // (per le prove)
    property alias sessionMenuOpen: sessionMenu.open

    function currentUserName() {
        if (userCount === 0) return manualUser.text;
        var it = users.itemAt(userIndex);
        return it ? it.userName : "";
    }
    function login() {
        if (busy || done) return;
        var u = currentUserName();
        if (u === "") { manualUser.forceActiveFocus(); return; }
        busy = true;
        message = "";
        sddm.login(u, password.text, sessionIndex);
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false;
            root.message = "Password errata, riprova";
            password.text = "";
            password.forceActiveFocus();
            shake.restart();
            msgTimer.restart();
        }
        function onLoginSucceeded() { root.done = true; }
    }
    Timer { id: msgTimer; interval: 4000; onTriggered: root.message = "" }

    // ---------- sfondo (quello del desktop, sfocato) ----------
    Item {
        id: bg
        anchors.fill: parent
        scale: 1.08
        Image {
            id: wall
            anchors.fill: parent
            source: config.type === "image" ? (config.background || "") : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            sourceSize.width: Math.min(3840, root.width * 1.2)
            sourceSize.height: Math.min(2160, root.height * 1.2)
            // immagine sparita o rovinata: si torna allo sfondo di ForkOS
            onStatusChanged: if (status === Image.Error && config.defaultBackground && String(source).indexOf(config.defaultBackground) < 0) source = config.defaultBackground
            visible: !blurLoader.active || blurLoader.status !== Loader.Ready
        }
        Loader {
            id: blurLoader
            anchors.fill: parent
            active: !root.softwareRendering && wall.status === Image.Ready
            source: "Blur.qml"
            layer.enabled: true          // sfocatura calcolata una volta sola, non a ogni fotogramma
            onLoaded: { item.source = wall; item.amount = Qt.binding(() => root.uiVisible ? 1 : 0); }
        }
        Rectangle { anchors.fill: parent; color: Qt.rgba(0.04, 0.06, 0.1, root.uiVisible ? 0.22 : 0.08); Behavior on color { ColorAnimation { duration: 400 } } }
    }
    // velo nero che si apre all'avvio
    Rectangle { id: curtain; anchors.fill: parent; color: "black"; opacity: 1 }

    // ---------- orologio (come nella schermata di blocco) ----------
    Column {
        id: clock
        spacing: 6
        x: root.centered ? (root.width - width) / 2 : root.width * 0.07
        y: root.layoutId === "bottom" ? root.height * 0.91 - height
           : root.height * (root.centered ? (root.uiVisible ? 0.1 : 0.14) : 0.09)
        Behavior on y { SpringAnimation { spring: 2.6; damping: 0.32; epsilon: 0.3 } }
        scale: root.centered && root.uiVisible ? 0.82 : 1
        Behavior on scale { SpringAnimation { spring: 2.6; damping: 0.32; epsilon: 0.002 } }
        transformOrigin: root.centered ? Item.Top : Item.TopLeft
        opacity: 0
        transform: Translate { id: clockT; y: -30 }
        property date now: new Date()
        readonly property bool h24: root.opt("forkosH24", "true") !== "false"
        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
        Text {
            x: root.centered ? (parent.width - width) / 2 : 0
            text: Qt.formatTime(clock.now, clock.h24 ? "HH:mm" : "h:mm")
                  + (root.opt("forkosSeconds", "false") === "true" ? Qt.formatTime(clock.now, ":ss") : "")
                  + (clock.h24 ? "" : Qt.formatTime(clock.now, " AP"))
            color: root.opt("forkosColor", "white") === "accent" ? Qt.lighter(root.accent, 1.6) : "white"
            font.family: "Inter"
            font.pixelSize: Math.round(root.height * (root.opt("forkosSize", "big") === "small" ? 0.1 : 0.15))
            font.weight: { var w = root.opt("forkosWeight", "light"); return w === "bold" ? Font.Bold : w === "normal" ? Font.Normal : Font.ExtraLight; }
            style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.12)
        }
        Text {
            x: root.centered ? (parent.width - width) / 2 : 0
            visible: root.opt("forkosDate", "true") !== "false"
            text: Qt.locale().toString(clock.now, "dddd d MMMM")
            color: "white"; opacity: 0.88
            font.family: "Inter"; font.pixelSize: Math.round(root.height * 0.024)
        }
    }

    // ---------- in alto a destra: tastiera ----------
    Row {
        anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 22
        spacing: 10
        opacity: clock.opacity
        Rectangle {
            visible: keyboard && keyboard.layouts && keyboard.layouts.length > 1
            width: kbText.implicitWidth + 18; height: 24; radius: 9
            color: Qt.rgba(1, 1, 1, kbArea.containsMouse ? 0.28 : 0.16)
            Text {
                id: kbText; anchors.centerIn: parent
                text: keyboard && keyboard.layouts && keyboard.layouts.length ? String(keyboard.layouts[keyboard.currentLayout].shortName).toUpperCase() : ""
                color: "white"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold
            }
            MouseArea { id: kbArea; anchors.fill: parent; hoverEnabled: true; onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length }
        }
    }

    // ---------- centro: utente e password ----------
    Item {
        id: center
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        height: col.height
        y: root.height * (root.done ? 0.326 : root.layoutId === "bottom" ? 0.32 : root.uiVisible ? 0.5 : 0.58)
        Behavior on y { SpringAnimation { spring: 2.6; damping: 0.32; epsilon: 0.3 } }
        opacity: 0
        transform: [Translate { id: centerT; y: 40 }, Scale { id: centerS; origin.x: center.width / 2; origin.y: center.height / 2 }]

        Column {
            id: col
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.round(14 * root.s)

            // utenti: quello scelto al centro e più grande; gli altri accanto
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.width
                height: Math.round(130 * root.s)
                visible: root.userCount > 0
                Row {
                    id: userRow
                    readonly property real step: Math.round(110 * root.s)
                    x: root.width / 2 - root.userIndex * step - step / 2
                    Behavior on x { SpringAnimation { spring: 3; damping: 0.3; epsilon: 0.3 } }
                    height: parent.height
                    Repeater {
                        id: users
                        model: userModel
                        delegate: Item {
                            id: ud
                            readonly property string userName: model.name
                            readonly property bool on: index === root.userIndex
                            width: userRow.step; height: userRow.height
                            opacity: on ? 1 : (Math.abs(index - root.userIndex) === 1 ? 0.7 : 0)
                            Behavior on opacity { NumberAnimation { duration: 250 } }
                            Avatar {
                                id: av
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: nameText.top; anchors.bottomMargin: Math.round(10 * root.s)
                                size: Math.round((ud.on ? 96 : 60) * root.s)
                                scale: root.uiVisible ? 1 : 0.9
                                Behavior on scale { SpringAnimation { spring: 3; damping: 0.3; epsilon: 0.002 } }
                                Behavior on size { SpringAnimation { spring: 3.5; damping: 0.3; epsilon: 0.3 } }
                                imagePath: model.icon || ""
                                letter: (model.realName || model.name || "?").charAt(0).toUpperCase()
                                glow: ud.on
                            }
                            Text {
                                id: nameText
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                width: parent.width + 40; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                text: model.realName || model.name
                                color: "white"; font.family: "Inter"; font.pixelSize: Math.round((ud.on ? 19 : 14) * root.s); font.weight: Font.DemiBold
                                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.15)
                            }
                            MouseArea { anchors.fill: parent; onClicked: { root.userIndex = index; root.showUi(); } }
                        }
                    }
                }
            }

            // nessun elenco di utenti: si scrive il nome
            Pill {
                visible: root.userCount === 0
                opacity: root.uiVisible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 250 } }
                anchors.horizontalCenter: parent.horizontalCenter
                TextInput {
                    id: manualUser
                    anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
                    verticalAlignment: TextInput.AlignVCenter
                    color: "white"; font.family: "Inter"; font.pixelSize: 14
                    KeyNavigation.tab: password
                    onAccepted: password.forceActiveFocus()
                    Text { visible: !parent.text; anchors.verticalCenter: parent.verticalCenter; text: "Nome utente"; color: Qt.rgba(1, 1, 1, 0.75); font: parent.font }
                }
            }

            // password a pillola
            Pill {
                id: pwPill
                anchors.horizontalCenter: parent.horizontalCenter
                transform: Translate { id: shakeT }
                opacity: root.uiVisible && !root.done ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 250 } }
                border.color: root.message !== "" ? Qt.rgba(1, 0.55, 0.55, 0.9) : Qt.rgba(1, 1, 1, password.activeFocus ? 0.5 : 0.28)
                Behavior on border.color { ColorAnimation { duration: 200 } }
                TextInput {
                    id: password
                    anchors.left: parent.left; anchors.right: go.left; anchors.leftMargin: 16; anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    color: "white"; font.family: "Inter"; font.pixelSize: 15
                    focus: true
                    enabled: !root.busy && !root.done
                    clip: true
                    onAccepted: root.login()
                    // primo tasto: compare la password (una lettera vale già come primo carattere)
                    Keys.onPressed: (e) => {
                        if (e.key === Qt.Key_Escape) { text = ""; sessionMenu.open = false; root.uiVisible = false; e.accepted = true; return; }
                        var hidden = !root.uiVisible;
                        root.showUi();
                        e.accepted = hidden && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space);
                    }
                    Keys.onLeftPressed: (e) => { if (text === "" && root.userCount > 1) { root.userIndex = Math.max(0, root.userIndex - 1); } else e.accepted = false; }
                    Keys.onRightPressed: (e) => { if (text === "" && root.userCount > 1) { root.userIndex = Math.min(root.userCount - 1, root.userIndex + 1); } else e.accepted = false; }
                    // ogni carattere fa "respirare" un attimo il campo
                    onTextChanged: if (text.length) typePulse.restart()
                    Text {
                        visible: !parent.text
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Password"; color: Qt.rgba(1, 1, 1, 0.75); font.family: "Inter"; font.pixelSize: 14
                    }
                }
                SequentialAnimation {
                    id: typePulse
                    NumberAnimation { target: pwPill; property: "scale"; to: 1.025; duration: 70; easing.type: Easing.OutQuad }
                    NumberAnimation { target: pwPill; property: "scale"; to: 1; duration: 220; easing.type: Easing.OutBack; easing.overshoot: 3 }
                }
                // freccia (o rotellina mentre si accede)
                Rectangle {
                    id: go
                    anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter
                    width: 28; height: 28; radius: 14
                    color: Qt.rgba(1, 1, 1, goArea.containsMouse ? 1 : 0.9)
                    scale: goArea.pressed ? 0.88 : (password.text.length ? 1 : 0.85)
                    opacity: password.text.length || root.busy ? 1 : 0.6
                    Behavior on scale { SpringAnimation { spring: 4; damping: 0.3; epsilon: 0.004 } }
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    Text { visible: !root.busy; anchors.centerIn: parent; text: "→"; color: "#1f2a44"; font.pixelSize: 15; font.weight: Font.Bold }
                    Item {
                        visible: root.busy
                        anchors.centerIn: parent; width: 16; height: 16
                        Repeater {
                            model: 8
                            Rectangle {
                                x: 7 + 6 * Math.cos(index * Math.PI / 4) - 1.5; y: 7 + 6 * Math.sin(index * Math.PI / 4) - 1.5
                                width: 3; height: 3; radius: 1.5; color: "#1f2a44"
                                opacity: ((spinner.step - index + 8) % 8) / 8
                            }
                        }
                        Timer { id: spinner; property int step: 0; interval: 90; running: root.busy; repeat: true; onTriggered: step = (step + 1) % 8 }
                    }
                    MouseArea { id: goArea; anchors.fill: parent; hoverEnabled: true; onClicked: root.login() }
                }
                SequentialAnimation {
                    id: shake
                    NumberAnimation { target: shakeT; property: "x"; to: -12; duration: 50 }
                    NumberAnimation { target: shakeT; property: "x"; to: 11; duration: 70 }
                    NumberAnimation { target: shakeT; property: "x"; to: -8; duration: 60 }
                    NumberAnimation { target: shakeT; property: "x"; to: 5; duration: 55 }
                    NumberAnimation { target: shakeT; property: "x"; to: -2; duration: 45 }
                    NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 40 }
                }
            }

            // messaggio sotto il campo
            Text {
                id: hint
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.message !== "" ? root.message
                    : (keyboard && keyboard.capsLock ? "Bloc Maiusc attivo" : (root.uiVisible ? "" : "Premi un tasto o clicca per accedere"))
                opacity: root.done ? 0 : root.message !== "" ? 1 : 0.7
                Behavior on opacity { NumberAnimation { duration: 220 } }
                color: root.message !== "" ? "#ffd7d7" : "white"
                font.family: "Inter"; font.pixelSize: 13
                Behavior on color { ColorAnimation { duration: 200 } }
            }
        }
    }

    // ---------- in basso: sessione, sospendi, riavvia, spegni ----------
    Row {
        id: bottom
        // con l'orologio in basso a sinistra i pulsanti vanno a destra
        x: root.layoutId === "bottom" ? root.width * 0.93 - width : (root.width - width) / 2
        anchors.bottom: parent.bottom; anchors.bottomMargin: parent.height * 0.045
        spacing: Math.round(26 * root.s)
        Repeater {
            model: [
                { id: "session", label: "Sessione", show: sessions.count > 1 },
                { id: "suspend", label: "Sospendi", show: sddm.canSuspend },
                { id: "reboot", label: "Riavvia", show: sddm.canReboot },
                { id: "off", label: "Spegni", show: sddm.canPowerOff }
            ]
            delegate: Column {
                id: pb
                visible: modelData.show
                spacing: 6
                opacity: 0
                transform: Translate { id: pbT; y: 20 }
                Component.onCompleted: pbIn.start()
                SequentialAnimation {
                    id: pbIn
                    PauseAnimation { duration: 700 + index * 80 }
                    ParallelAnimation {
                        NumberAnimation { target: pb; property: "opacity"; to: 0.92; duration: 300 }
                        NumberAnimation { target: pbT; property: "y"; to: 0; duration: 450; easing.type: Easing.OutBack; easing.overshoot: 2 }
                    }
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.round(46 * root.s); height: width; radius: width / 2
                    color: Qt.rgba(1, 1, 1, pbArea.containsMouse ? 0.32 : 0.2)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22)
                    scale: pbArea.pressed ? 0.88 : (pbArea.containsMouse ? 1.08 : 1)
                    Behavior on scale { SpringAnimation { spring: 4; damping: 0.28; epsilon: 0.004 } }
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Canvas {
                        anchors.centerIn: parent; width: 20; height: 20; scale: root.s
                        onPaint: {
                            var c = getContext("2d"); c.reset();
                            c.strokeStyle = "white"; c.lineWidth = 1.7; c.lineCap = "round"; c.lineJoin = "round";
                            c.beginPath();
                            if (modelData.id === "session") { c.rect(2.5, 4, 15, 10); c.moveTo(7, 17.5); c.lineTo(13, 17.5); }
                            else if (modelData.id === "suspend") { c.arc(10, 10, 7.2, 0.25, Math.PI * 1.42, false); c.bezierCurveTo(6.5, 8, 10.5, 13.5, 17, 11.8); }
                            else if (modelData.id === "reboot") { c.arc(10, 10, 6.8, -0.5, Math.PI * 1.6, false); c.moveTo(16.4, 3); c.lineTo(16.2, 7); c.lineTo(12.3, 6.6); }
                            else { c.arc(10, 10.6, 6.8, -Math.PI / 2 + 0.65, Math.PI * 1.5 - 0.65, false); c.moveTo(10, 2.4); c.lineTo(10, 9.4); }
                            c.stroke();
                        }
                    }
                    MouseArea {
                        id: pbArea; anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            if (modelData.id === "session") sessionMenu.open = !sessionMenu.open;
                            else if (modelData.id === "suspend") sddm.suspend();
                            else if (modelData.id === "reboot") sddm.reboot();
                            else sddm.powerOff();
                        }
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.label; color: "white"; font.family: "Inter"; font.pixelSize: Math.round(11 * root.s)
                }
            }
        }
    }

    // ---------- menu delle sessioni ----------
    Repeater { id: sessions; model: sessionModel; delegate: Item { readonly property string sname: model.name } }
    Rectangle {
        id: sessionMenu
        property bool open: false
        width: 240; height: smCol.height + 12
        radius: 16
        color: Qt.rgba(0.12, 0.13, 0.18, 0.82)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.14)
        anchors.horizontalCenter: bottom.horizontalCenter
        anchors.bottom: bottom.top; anchors.bottomMargin: 12
        visible: opacity > 0
        opacity: open ? 1 : 0
        scale: open ? 1 : 0.9
        transformOrigin: Item.Bottom
        Behavior on opacity { NumberAnimation { duration: 150 } }
        Behavior on scale { SpringAnimation { spring: 4; damping: 0.3; epsilon: 0.004 } }
        Column {
            id: smCol
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: sessions.count
                Rectangle {
                    width: smCol.width; height: 34; radius: 10
                    color: index === root.sessionIndex ? Qt.rgba(1, 1, 1, 0.14) : (smArea.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent")
                    Text {
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        text: (index === root.sessionIndex ? "✓  " : "    ") + (sessions.itemAt(index) ? sessions.itemAt(index).sname : "")
                        color: "white"; font.family: "Inter"; font.pixelSize: 13
                    }
                    MouseArea { id: smArea; anchors.fill: parent; hoverEnabled: true; onClicked: { root.sessionIndex = index; sessionMenu.open = false; password.forceActiveFocus(); } }
                }
            }
        }
    }

    // ---------- animazioni di entrata e di uscita ----------
    ParallelAnimation {
        id: intro
        running: true
        NumberAnimation { target: curtain; property: "opacity"; to: 0; duration: 700; easing.type: Easing.OutCubic }
        NumberAnimation { target: bg; property: "scale"; to: 1; duration: 1600; easing.type: Easing.OutCubic }
        SequentialAnimation {
            PauseAnimation { duration: 200 }
            ParallelAnimation {
                NumberAnimation { target: clock; property: "opacity"; to: 1; duration: 500 }
                NumberAnimation { target: clockT; property: "y"; to: 0; duration: 700; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
            }
        }
        SequentialAnimation {
            PauseAnimation { duration: 380 }
            ParallelAnimation {
                NumberAnimation { target: center; property: "opacity"; to: 1; duration: 500 }
                NumberAnimation { target: centerT; property: "y"; to: 0; duration: 750; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
            }
        }
    }
    // accesso riuscito: restano lo sfondo sfocato e l'utente, e compare la barra;
    // la schermata di caricamento (Splash.qml) continua da qui
    ParallelAnimation {
        running: root.done
        NumberAnimation { target: clock; property: "opacity"; to: 0; duration: 300 }
        NumberAnimation { target: bottom; property: "opacity"; to: 0; duration: 300 }
        NumberAnimation { target: track; property: "opacity"; to: 1; duration: 350 }
    }
    Rectangle {
        id: track
        opacity: 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.611
        width: 220; height: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.22)
    }

    MouseArea {                       // clic o movimento: compare la password; fuori dal menu: si chiude
        anchors.fill: parent; z: -1
        hoverEnabled: true
        property point last: Qt.point(-1, -1)
        onClicked: { sessionMenu.open = false; root.showUi(); }
        onPositionChanged: (m) => {
            // un piccolo movimento non basta (il mouse può spostarsi da solo)
            if (last.x >= 0 && Math.abs(m.x - last.x) + Math.abs(m.y - last.y) > 6) root.showUi();
            last = Qt.point(m.x, m.y);
        }
    }
    Component.onCompleted: {
        password.forceActiveFocus();
        // nel registro di sistema (e nel controllo della build): cosa sta mostrando
        console.log("forkos-login: layout=" + layoutId + " sfondo=" + config.background);
    }

    // ---------- componenti ----------
    component Pill: Rectangle {
        width: 260; height: 40
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.22)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.28)
    }
}
