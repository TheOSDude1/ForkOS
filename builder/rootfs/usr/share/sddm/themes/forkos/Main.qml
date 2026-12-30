/*
 * Schermata di accesso ForkOS (tema SDDM, GPL-3.0-or-later).
 * Stessa schermata del blocco (share/forkos/lockscreen/LockScreen.qml): prima
 * sfondo nitido e orologio grande, poi al primo tasto o clic sfocatura e password.
 * Orologio, utente, casella della password e pulsanti hanno le stesse misure:
 * se si cambia una delle due, cambiare anche l'altra.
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

    property int usersReady: 0
    readonly property var user: usersReady > userIndex ? users.itemAt(userIndex) : null
    readonly property string displayName: user ? user.shown : ""
    Repeater {
        id: users
        model: userModel
        onItemAdded: root.usersReady = count
        delegate: Item {
            readonly property string userName: model.name
            readonly property string shown: model.realName || model.name
            readonly property string icon: model.icon || ""
        }
    }

    function currentUserName() {
        if (userCount === 0) return manualUser.text;
        return user ? user.userName : "";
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

    // ---------- utente e password (uguali alla schermata di blocco) ----------
    Column {
        id: who
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.done ? root.height * 0.5
           : root.layoutId === "bottom" ? root.height * 0.32 : root.height * (root.uiVisible ? 0.5 : 0.58)
        Behavior on y { SpringAnimation { spring: 2.6; damping: 0.32; epsilon: 0.3 } }
        spacing: 12
        transform: Translate { id: shakeT }

        Avatar {
            anchors.horizontalCenter: parent.horizontalCenter
            scale: root.uiVisible ? 1 : 0.9
            Behavior on scale { SpringAnimation { spring: 3; damping: 0.3; epsilon: 0.002 } }
            imagePath: root.user ? root.user.icon : ""
            letter: root.displayName.charAt(0).toUpperCase() || "?"
        }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.displayName; color: "white"; font.pixelSize: 18; font.weight: Font.DemiBold; font.family: "Inter" }

        // nessun elenco di utenti: si scrive il nome
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.userCount === 0
            width: 260; height: 40; radius: 20
            color: Qt.rgba(1, 1, 1, manualUser.activeFocus ? 0.28 : 0.2)
            border.width: manualUser.activeFocus ? 1 : 0; border.color: Qt.rgba(1, 1, 1, 0.45)
            opacity: root.uiVisible && !root.done ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 250 } }
            TextInput {
                id: manualUser
                anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
                verticalAlignment: TextInput.AlignVCenter
                color: "white"; font.family: "Inter"; font.pixelSize: 15
                KeyNavigation.tab: password
                onAccepted: password.forceActiveFocus()
                Text { visible: !parent.text; anchors.verticalCenter: parent.verticalCenter; text: "Nome utente"; color: Qt.rgba(1, 1, 1, 0.7); font: parent.font }
            }
        }

        // casella della password; ad accesso riuscito al suo posto c'è la barra
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 260; height: 40
            Rectangle {
                anchors.fill: parent; radius: 20
                color: Qt.rgba(1, 1, 1, password.activeFocus ? 0.28 : 0.2)
                border.width: password.activeFocus ? 1 : 0; border.color: Qt.rgba(1, 1, 1, 0.45)
                opacity: root.uiVisible && !root.done ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 250 } }
                TextInput {
                    id: password
                    anchors.left: parent.left; anchors.right: go.left; anchors.leftMargin: 16; anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    color: "white"; font.pixelSize: 15; font.family: "Inter"
                    echoMode: TextInput.Password; passwordCharacter: "●"
                    selectionColor: Qt.rgba(1, 1, 1, 0.3)
                    enabled: !root.busy && !root.done
                    clip: true; focus: true
                    onAccepted: root.login()
                    // primo tasto: compare la password (una lettera vale già come primo carattere)
                    Keys.onPressed: (e) => {
                        if (e.key === Qt.Key_Escape) { text = ""; sessionMenu.open = false; root.uiVisible = false; e.accepted = true; return; }
                        var hidden = !root.uiVisible;
                        root.showUi();
                        e.accepted = hidden && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space);
                    }
                    Text { visible: !password.text; anchors.verticalCenter: parent.verticalCenter; text: "Password"; color: Qt.rgba(1, 1, 1, 0.7); font: password.font }
                }
                Rectangle {
                    id: go
                    anchors.right: parent.right; anchors.rightMargin: 5; anchors.verticalCenter: parent.verticalCenter
                    width: 30; height: 30; radius: 15
                    color: Qt.rgba(1, 1, 1, password.text ? 0.9 : 0.25)
                    Behavior on color { ColorAnimation { duration: 150 } }
                    // freccia o rotellina
                    Canvas {
                        anchors.fill: parent
                        visible: !root.busy
                        onPaint: { var c = getContext("2d"); c.reset(); c.strokeStyle = "#1d2027"; c.lineWidth = 2.2; c.lineCap = "round"; c.lineJoin = "round";
                            c.beginPath(); c.moveTo(9, 15); c.lineTo(21, 15); c.moveTo(16, 10); c.lineTo(21, 15); c.lineTo(16, 20); c.stroke(); }
                    }
                    Rectangle {
                        anchors.centerIn: parent; width: 16; height: 16; radius: 8; visible: root.busy
                        color: "transparent"; border.width: 2; border.color: "#1d2027"
                        Rectangle { width: 6; height: 6; radius: 3; color: "#1d2027"; x: 5; y: -2 }
                        RotationAnimation on rotation { running: root.busy; from: 0; to: 360; duration: 800; loops: Animation.Infinite }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.login() }
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 220; height: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.22)
                opacity: root.done ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 350 } }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.done ? "" : root.message !== "" ? root.message
                : root.uiVisible ? (keyboard && keyboard.capsLock ? "Bloc Maiusc attivo" : "") : "Premi un tasto o clicca per accedere"
            color: "white"; opacity: root.message ? 1 : 0.7
            font.pixelSize: 13; font.family: "Inter"
        }
    }
    SequentialAnimation {
        id: shake
        NumberAnimation { target: shakeT; property: "x"; to: -12; duration: 50 }
        NumberAnimation { target: shakeT; property: "x"; to: 11; duration: 70 }
        NumberAnimation { target: shakeT; property: "x"; to: -8; duration: 60 }
        NumberAnimation { target: shakeT; property: "x"; to: 5; duration: 55 }
        NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 45 }
    }

    // ---------- in basso, solo insieme alla password: come "Sospendi" nel blocco ----------
    Row {
        id: bottom
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 28
        spacing: 10
        opacity: root.uiVisible && !root.done ? 1 : 0
        enabled: opacity > 0.5
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Pill { text: "Sospendi"; visible: sddm.canSuspend; onClicked: sddm.suspend() }
        Pill { text: "Riavvia"; visible: sddm.canReboot; onClicked: sddm.reboot() }
        Pill { text: "Spegni"; visible: sddm.canPowerOff; onClicked: sddm.powerOff() }
    }
    Row {
        id: left
        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 28
        spacing: 10
        opacity: bottom.opacity
        enabled: bottom.enabled
        // gli altri utenti del computer e la sessione, solo se ce n'è più di uno
        Repeater {
            model: root.userCount > 1 ? root.userCount : 0
            Pill {
                readonly property var other: root.usersReady > index ? users.itemAt(index) : null
                text: other ? other.shown : ""
                visible: index !== root.userIndex
                onClicked: { root.userIndex = index; password.text = ""; root.showUi(); }
            }
        }
        Pill { id: sessionPill; text: "Sessione"; visible: sessions.count > 1; onClicked: sessionMenu.open = !sessionMenu.open }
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
        anchors.left: parent.left; anchors.leftMargin: 28
        anchors.bottom: left.top; anchors.bottomMargin: 12
        visible: opacity > 0
        opacity: open ? 1 : 0
        scale: open ? 1 : 0.9
        transformOrigin: Item.BottomLeft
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

    // ---------- entrata e uscita ----------
    NumberAnimation { running: true; target: curtain; property: "opacity"; to: 0; duration: 500; easing.type: Easing.OutCubic }
    // accesso riuscito: restano lo sfondo sfocato e l'utente, e compare la barra;
    // la schermata di caricamento (Splash.qml) continua da qui, nello stesso punto
    NumberAnimation { running: root.done; target: clock; property: "opacity"; to: 0; duration: 300 }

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
        id: pill
        property alias text: pillText.text
        signal clicked()
        width: pillText.implicitWidth + 32; height: 36; radius: 18
        color: Qt.rgba(1, 1, 1, pillArea.containsMouse ? 0.3 : 0.18)
        Text { id: pillText; anchors.centerIn: parent; color: "white"; font.pixelSize: 13; font.family: "Inter" }
        MouseArea { id: pillArea; anchors.fill: parent; hoverEnabled: true; onClicked: pill.clicked() }
    }
}
