/*
 * Schermata di blocco ForkOS (GPL-3.0-or-later).
 * Stesso stile della schermata di accesso (tema SDDM "forkos"); orologio e
 * layout si scelgono in Impostazioni → Sfondo e stili → Lock screen
 * (~/.config/forkosrc, gruppo [LockScreen]).
 *
 * Installata al posto di lockscreen/LockScreen.qml della shell di Plasma
 * (dpkg-divert in chroot-setup.sh). Usa solo moduli di Qt: se qualcosa non si
 * carica, kscreenlocker mostra la sua schermata di riserva e si sblocca lo stesso.
 *
 * Oggetti forniti da kscreenlocker: authenticator, wallpaper,
 * kscreenlocker_userName, kscreenlocker_userImage.
 */
import QtQuick
import QtQuick.Effects
import QtCore

Item {
    id: root
    implicitWidth: 800
    implicitHeight: 600

    // proprietà e segnali che kscreenlocker cerca
    property bool debug: false
    property string notification
    signal clearPassword()
    signal notificationRepeated()
    property bool viewVisible: false
    property bool suspendToRamSupported: false
    property bool suspendToDiskSupported: false
    signal suspendToDisk()
    signal suspendToRam()

    onClearPassword: { pw.text = ""; }

    // ---------------------------------------------------------------- opzioni
    // ~/.config/forkos/LockConfig.qml, scritto da /usr/libexec/forkos/forkos-lockscreen-sync
    // (Impostazioni → Sfondo e stili → Lock screen). Un file QML si carica sempre,
    // anche senza le variabili d'ambiente della sessione (questa schermata parte da KWin).
    property var cfg: ({ Layout: "center", Weight: "light", Size: "big", Color: "white", H24: "true", Seconds: "false", Date: "true", Wallpaper: "" })
    Loader {
        id: cfgLoader
        source: String(StandardPaths.writableLocation(StandardPaths.ConfigLocation)) + "/forkos/LockConfig.qml"
        onLoaded: {
            var o = item;
            root.cfg = { Layout: o.layout, Weight: o.weight, Size: o.size, Color: o.color,
                         H24: o.h24 ? "true" : "false", Seconds: o.seconds ? "true" : "false",
                         Date: o.date ? "true" : "false", Wallpaper: o.wallpaper || "" };
        }
        onStatusChanged: if (status === Loader.Error) console.log("forkos-lockscreen: opzioni non trovate, uso quelle predefinite")
    }
    readonly property string layoutId: cfg.Layout === "left" || cfg.Layout === "bottom" ? cfg.Layout : "center"
    readonly property color accent: "#2563EB"
    readonly property color clockColor: cfg.Color === "accent" ? Qt.lighter(palette.highlight, 1.6) : "white"

    // ---------------------------------------------------------------- stato
    property bool uiVisible: false
    property bool busy: false
    property bool needsButton: false    // sblocco senza password (impronta, nessuna password)
    function showUi() {
        if (!uiVisible) { uiVisible = true; authenticator.startAuthenticating(); }
        hideTimer.restart();
        pw.forceActiveFocus();
    }
    Timer { id: hideTimer; interval: 15000; onTriggered: if (pw.text === "" && !root.busy) root.uiVisible = false }
    Timer { id: graceTimer; interval: 2500; onTriggered: { root.busy = false; pw.text = ""; authenticator.startAuthenticating(); } }
    Timer { id: noteTimer; interval: 3500; onTriggered: root.notification = "" }

    Connections {
        target: authenticator
        function onFailed(kind) {
            if (kind != 0) return;           // gli altri metodi (impronta…) non mostrano errori qui
            root.notification = "Password errata";
            noteTimer.restart();
            shake.restart();
            graceTimer.restart();
        }
        function onSucceeded() {
            if (authenticator.hadPrompt) { leave.start(); }
            else { root.needsButton = true; root.uiVisible = true; }
        }
        function onInfoMessageChanged() { if (authenticator.infoMessage) { root.notification = authenticator.infoMessage; noteTimer.restart(); } }
        function onErrorMessageChanged() { if (authenticator.errorMessage) { root.notification = authenticator.errorMessage; noteTimer.restart(); } }
        function onPromptForSecretChanged() { root.busy = false; pw.forceActiveFocus(); }
    }

    // ---------------------------------------------------------------- sfondo
    // lo sfondo (Impostazioni → Sfondo e stili → Sfondo) lo disegna kscreenlocker
    // sotto questa schermata: qui si sfoca quando compare la password
    // sfondo: quello scelto nelle Impostazioni (di norma lo stesso del desktop);
    // se manca, quello che disegna kscreenlocker
    Rectangle { anchors.fill: parent; color: "#1d3c8f"; visible: !root.wallItem }
    Image {
        id: ownWall
        anchors.fill: parent
        source: root.cfg.Wallpaper
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 2560
        asynchronous: false
        cache: false
        visible: false
    }
    readonly property bool hasOwnWall: ownWall.status === Image.Ready
    readonly property var wallItem: hasOwnWall ? ownWall : (typeof wallpaper !== "undefined" ? wallpaper : null)
    Image { anchors.fill: parent; source: ownWall.source; fillMode: Image.PreserveAspectCrop; sourceSize.width: 2560; visible: root.hasOwnWall && GraphicsInfo.api === GraphicsInfo.Software }
    MultiEffect {
        anchors.fill: parent
        visible: GraphicsInfo.api !== GraphicsInfo.Software && !!root.wallItem
        source: root.wallItem
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: root.uiVisible ? 1 : 0
        brightness: root.uiVisible ? -0.08 : 0
        Behavior on blur { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
        Behavior on brightness { NumberAnimation { duration: 450 } }
    }
    Rectangle { anchors.fill: parent; color: Qt.rgba(0.04, 0.06, 0.1, root.uiVisible ? 0.22 : 0.08); Behavior on color { ColorAnimation { duration: 400 } } }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.ArrowCursor
        property point last: Qt.point(-1, -1)
        onPressed: root.showUi()
        onPositionChanged: (m) => {
            // un piccolo movimento non basta (il mouse può spostarsi da solo)
            if (last.x >= 0 && Math.abs(m.x - last.x) + Math.abs(m.y - last.y) > 6) root.showUi();
            last = Qt.point(m.x, m.y);
        }
    }

    // ---------------------------------------------------------------- orologio
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }
    Column {
        id: clock
        spacing: 6
        x: root.layoutId === "center" ? (root.width - width) / 2 : root.width * 0.07
        y: root.layoutId === "bottom" ? root.height * 0.91 - height
           : root.height * (root.layoutId === "center" ? (root.uiVisible ? 0.1 : 0.14) : 0.09)
        Behavior on y { SpringAnimation { spring: 2.6; damping: 0.32; epsilon: 0.3 } }
        scale: root.layoutId === "center" && root.uiVisible ? 0.82 : 1
        transformOrigin: root.layoutId === "center" ? Item.Top : Item.TopLeft
        Behavior on scale { SpringAnimation { spring: 2.6; damping: 0.32; epsilon: 0.002 } }
        Text {
            x: root.layoutId === "center" ? (parent.width - width) / 2 : 0
            text: Qt.formatTime(root.now, root.cfg.H24 === "false" ? "h:mm" : "HH:mm")
                  + (root.cfg.Seconds === "true" ? Qt.formatTime(root.now, ":ss") : "")
                  + (root.cfg.H24 === "false" ? Qt.formatTime(root.now, " AP") : "")
            color: root.clockColor
            font.pixelSize: Math.round(root.height * (root.cfg.Size === "small" ? 0.1 : 0.15))
            font.weight: root.cfg.Weight === "bold" ? Font.Bold : root.cfg.Weight === "normal" ? Font.Normal : Font.ExtraLight
            font.family: "Inter"
            style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.12)
        }
        Text {
            x: root.layoutId === "center" ? (parent.width - width) / 2 : 0
            visible: root.cfg.Date !== "false"
            text: Qt.locale().toString(root.now, "dddd d MMMM")
            color: "white"; opacity: 0.88
            font.pixelSize: Math.round(root.height * 0.024); font.family: "Inter"
        }
    }

    // ---------------------------------------------------------------- utente e password
    Column {
        id: who
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.layoutId === "bottom" ? root.height * 0.32 : root.height * (root.uiVisible ? 0.5 : 0.58)
        Behavior on y { SpringAnimation { spring: 2.6; damping: 0.32; epsilon: 0.3 } }
        spacing: 12
        transform: Translate { id: shakeT }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 92; height: 92
            scale: root.uiVisible ? 1 : 0.9
            Behavior on scale { SpringAnimation { spring: 3; damping: 0.3; epsilon: 0.002 } }
            Rectangle {
                anchors.fill: parent; radius: width / 2
                gradient: Gradient { GradientStop { position: 0; color: "#7aa7ff" } GradientStop { position: 1; color: root.accent } }
                border.width: 3; border.color: Qt.rgba(1, 1, 1, 0.35)
                Text { anchors.centerIn: parent; visible: face.status !== Image.Ready; text: String(kscreenlocker_userName || "?").charAt(0).toUpperCase(); color: "white"; font.pixelSize: 36; font.weight: Font.DemiBold; font.family: "Inter" }
            }
            Image {
                id: face
                anchors.fill: parent; anchors.margins: 3
                source: kscreenlocker_userImage ? "file://" + kscreenlocker_userImage : ""
                fillMode: Image.PreserveAspectCrop; sourceSize.width: 184; visible: false
            }
            Rectangle { id: faceMask; anchors.fill: face; radius: width / 2; layer.enabled: true; visible: false }
            MultiEffect { anchors.fill: face; source: face; maskEnabled: true; maskSource: faceMask; visible: face.status === Image.Ready }
        }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: kscreenlocker_userName || ""; color: "white"; font.pixelSize: 18; font.weight: Font.DemiBold; font.family: "Inter" }

        // casella della password (o pulsante "Sblocca" se non serve la password)
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 260; height: 40; radius: 20
            color: Qt.rgba(1, 1, 1, pw.activeFocus ? 0.28 : 0.2)
            border.width: pw.activeFocus ? 1 : 0; border.color: Qt.rgba(1, 1, 1, 0.45)
            opacity: root.uiVisible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 250 } }
            visible: !root.needsButton
            TextInput {
                id: pw
                anchors.left: parent.left; anchors.right: go.left; anchors.leftMargin: 16; anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                color: "white"; font.pixelSize: 15; font.family: "Inter"
                echoMode: TextInput.Password; passwordCharacter: "●"
                selectionColor: Qt.rgba(1, 1, 1, 0.3)
                enabled: !root.busy && !graceTimer.running
                clip: true; focus: true
                onTextChanged: if (text !== "") root.showUi()
                onAccepted: if (text !== "") { root.busy = true; authenticator.respond(text); }
                Keys.onEscapePressed: { text = ""; root.uiVisible = false; }
                Text { visible: !pw.text; anchors.verticalCenter: parent.verticalCenter; text: "Password"; color: Qt.rgba(1, 1, 1, 0.7); font: pw.font }
            }
            Rectangle {
                id: go
                anchors.right: parent.right; anchors.rightMargin: 5; anchors.verticalCenter: parent.verticalCenter
                width: 30; height: 30; radius: 15
                color: Qt.rgba(1, 1, 1, pw.text ? 0.9 : 0.25)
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
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pw.accepted() }
            }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.needsButton
            width: 160; height: 40; radius: 20; color: Qt.rgba(1, 1, 1, 0.9)
            Text { anchors.centerIn: parent; text: "Sblocca"; color: "#1d2027"; font.pixelSize: 15; font.weight: Font.DemiBold; font.family: "Inter" }
            MouseArea { anchors.fill: parent; onClicked: leave.start() }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.notification || (root.uiVisible ? "" : "Premi un tasto o clicca per sbloccare")
            color: "white"; opacity: root.notification ? 1 : 0.7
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

    // sospensione (in basso a destra)
    Rectangle {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 28
        visible: root.suspendToRamSupported
        opacity: root.uiVisible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 250 } }
        width: sl.implicitWidth + 32; height: 36; radius: 18
        color: Qt.rgba(1, 1, 1, sa.containsMouse ? 0.3 : 0.18)
        Text { id: sl; anchors.centerIn: parent; text: "Sospendi"; color: "white"; font.pixelSize: 13; font.family: "Inter" }
        MouseArea { id: sa; anchors.fill: parent; hoverEnabled: true; onClicked: root.suspendToRam() }
    }

    // uscita: tutto si allarga e sparisce, poi si sblocca
    ParallelAnimation {
        id: leave
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 260; easing.type: Easing.InCubic }
        NumberAnimation { target: root; property: "scale"; to: 1.06; duration: 260; easing.type: Easing.InCubic }
        onFinished: Qt.quit()
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape) { pw.text = ""; root.uiVisible = false; event.accepted = true; return; }
        root.showUi();
        if (event.text !== "" && !pw.activeFocus) { pw.text += event.text; event.accepted = true; }
    }
    focus: true
}
