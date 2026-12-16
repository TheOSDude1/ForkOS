/*
 * Applicazioni ForkOS (GPL-3.0-or-later): il pannello con tutte le app del
 * design system. Si apre dal primo pulsante della dock (stile macOS), dal pulsante
 * Start (stile Windows) o con il tasto Meta. Ricerca per nome, griglia a 6 colonne,
 * piede con l'utente e lo spegnimento.
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    toolTipMainText: "Applicazioni"
    toolTipSubText: "Tutte le app di ForkOS"
    hideOnWindowDeactivate: true

    property var apps: []
    property string query: ""
    readonly property var shown: {
        var q = query.trim().toLowerCase();
        if (q === "") return apps;
        return apps.filter(a => a.name.toLowerCase().indexOf(q) >= 0 || a.keys.indexOf(q) >= 0);
    }

    Loader { id: runner; source: "Runner.qml" }
    Loader { id: user; source: "User.qml" }
    Connections {
        target: runner.item
        function onOutput(cmd, out) {
            if (cmd.indexOf("forkos-apps") >= 0) {
                try { root.apps = JSON.parse(out); } catch (e) { console.warn("ForkOS: elenco app non valido", e); }
            }
        }
    }
    function refresh() { if (runner.item) runner.item.run("/usr/libexec/forkos/forkos-apps"); }
    function launch(file) {
        root.expanded = false;
        var f = "'" + file.replace(/'/g, "'\\''") + "'";
        if (runner.item) runner.item.run("kioclient exec " + f + " || gio launch " + f);
    }
    function shutdown() {
        root.expanded = false;
        // schermata di Plasma con le opzioni; il servizio si avvia prima (vedi logomenu)
        if (runner.item) runner.item.run("sh -c 'sleep 0.25; "
            + "dbus-send --session --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.StartServiceByName string:org.kde.LogoutPrompt uint32:0 >/dev/null 2>&1; "
            + "for i in 1 2 3 4 5 6 7 8 9 10; do "
            + "dbus-send --session --print-reply --dest=org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptShutDown >/dev/null 2>&1 && exit 0; sleep 0.3; done; exit 1'");
    }
    onExpandedChanged: if (expanded) { query = ""; refresh(); }
    Component.onCompleted: refresh()

    compactRepresentation: MouseArea {
        id: btn
        readonly property bool inDock: height > 40
        Layout.minimumWidth: height
        Layout.preferredWidth: height
        hoverEnabled: true
        cursorShape: Qt.ArrowCursor
        onClicked: root.expanded = !root.expanded
        // nella dock: tessera come le altre app; nella taskbar: logo ForkOS
        Rectangle {
            visible: Plasmoid.configuration.icon !== "forkos-symbolic"
            anchors.centerIn: parent
            width: Math.round(parent.height * 0.6); height: width
            radius: width * 0.24
            gradient: Gradient {
                GradientStop { position: 0; color: "#64748b" }
                GradientStop { position: 1; color: "#334155" }
            }
            scale: btn.pressed ? 0.92 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }
            Kirigami.Icon {
                anchors.centerIn: parent
                width: Math.round(parent.width * 0.55); height: width
                source: "view-app-grid-symbolic"
                isMask: true; color: "white"
            }
        }
        Rectangle {
            visible: Plasmoid.configuration.icon === "forkos-symbolic"
            anchors.fill: parent; anchors.margins: 3
            radius: 8
            color: Kirigami.Theme.textColor
            opacity: root.expanded ? 0.14 : (btn.containsMouse ? 0.08 : 0)
        }
        Kirigami.Icon {
            visible: Plasmoid.configuration.icon === "forkos-symbolic"
            anchors.centerIn: parent
            width: Math.round(parent.height * 0.6); height: width
            source: "forkos-symbolic"
        }
    }

    fullRepresentation: ColumnLayout {
        id: panel
        Layout.preferredWidth: 600
        Layout.minimumWidth: 600
        Layout.maximumWidth: 600
        Layout.preferredHeight: 520
        Layout.minimumHeight: 520
        spacing: 12

        QQC2.TextField {
            id: search
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            placeholderText: "Cerca app, file, impostazioni…"
            font.pixelSize: 14
            // come le caselle del Centro di controllo: grigia trasparente (scura nel
            // tema scuro), bordo del colore di sistema quando ci scrivi
            leftPadding: 38
            color: Kirigami.Theme.textColor
            placeholderTextColor: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.5)
            background: Rectangle {
                radius: 12
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, search.activeFocus ? 0.10 : 0.07)
                border.width: search.activeFocus ? 2 : 0
                border.color: Kirigami.Theme.highlightColor
                Kirigami.Icon {
                    source: "search"; isMask: true; color: Kirigami.Theme.textColor; opacity: 0.55
                    width: 16; height: 16
                    anchors.left: parent.left; anchors.leftMargin: 13; anchors.verticalCenter: parent.verticalCenter
                }
            }
            text: root.query
            onTextChanged: root.query = text
            focus: true
            Keys.onReturnPressed: if (root.shown.length > 0) root.launch(root.shown[0].file)
            Keys.onDownPressed: grid.forceActiveFocus()
            Connections {
                target: root
                function onExpandedChanged() { if (root.expanded) search.forceActiveFocus(); }
            }
        }
        Text {
            text: root.query === "" ? "App" : "Risultati"
            font.pixelSize: 12; font.weight: Font.DemiBold
            color: Kirigami.Theme.textColor; opacity: 0.6
        }
        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            // le celle lasciano libero lo spazio della barra di scorrimento
            cellWidth: Math.floor((width - gridBar.width - 6) / 6)
            cellHeight: 96
            model: root.shown
            keyNavigationEnabled: true
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: QQC2.ScrollBar { id: gridBar }
            Keys.onReturnPressed: if (currentIndex >= 0) root.launch(root.shown[currentIndex].file)
            delegate: MouseArea {
                id: cell
                width: grid.cellWidth; height: grid.cellHeight
                hoverEnabled: true
                onClicked: root.launch(modelData.file)
                Rectangle {
                    anchors.fill: parent; anchors.margins: 3
                    radius: 14
                    color: Kirigami.Theme.highlightColor
                    opacity: cell.containsMouse || (grid.activeFocus && grid.currentIndex === index) ? 0.16 : 0
                }
                Kirigami.Icon {
                    id: ico
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 10
                    width: 48; height: 48
                    source: modelData.icon
                    scale: cell.pressed ? 0.9 : 1
                    Behavior on scale { NumberAnimation { duration: 120 } }
                }
                Text {
                    anchors.top: ico.bottom; anchors.topMargin: 6
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.leftMargin: 4; anchors.rightMargin: 4
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData.name
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                    font.pixelSize: 12
                    color: Kirigami.Theme.textColor
                }
            }
            Text {
                anchors.centerIn: parent
                visible: grid.count === 0
                text: root.apps.length === 0 ? "Carico le app…" : "Nessuna app trovata"
                color: Kirigami.Theme.textColor; opacity: 0.6
            }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Kirigami.Theme.textColor; opacity: 0.12 }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Rectangle {
                width: 28; height: 28; radius: 14
                color: Kirigami.Theme.highlightColor
                Text {
                    anchors.centerIn: parent
                    text: (user.item && user.item.loginName ? user.item.loginName : "U").charAt(0).toUpperCase()
                    color: Kirigami.Theme.highlightedTextColor; font.pixelSize: 13; font.weight: Font.DemiBold
                }
            }
            Text {
                text: user.item ? (user.item.fullName || user.item.loginName) : "Utente"
                font.pixelSize: 13; color: Kirigami.Theme.textColor
                Layout.fillWidth: true
            }
            MouseArea {
                implicitWidth: offRow.implicitWidth + 20; implicitHeight: 30
                hoverEnabled: true
                cursorShape: Qt.ArrowCursor
                onClicked: root.shutdown()
                Rectangle { anchors.fill: parent; radius: 15; color: Kirigami.Theme.textColor; opacity: parent.containsMouse ? 0.08 : 0 }
                RowLayout {
                    id: offRow
                    anchors.centerIn: parent
                    Text { text: "Spegni"; font.pixelSize: 13; color: Kirigami.Theme.textColor; opacity: 0.75 }
                    Kirigami.Icon { source: "system-shutdown-symbolic"; implicitWidth: 13; implicitHeight: 13; Layout.preferredWidth: 13; Layout.preferredHeight: 13; Layout.maximumWidth: 13; Layout.maximumHeight: 13; isMask: true; color: Kirigami.Theme.textColor; opacity: 0.75 }
                }
            }
        }
    }
}
