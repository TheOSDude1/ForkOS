// Pannello "Stato" (la freccetta): app in background, voce Schermi (apre la sua
// pagina con la disposizione) e KDE Connect. Anteprima approvata:
// docs/mockups/forkos-note-promemoria-stato.html
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: v
    property var th
    property var ctl
    readonly property var apps: ctl ? ctl.apps : []
    readonly property var scr: ctl ? ctl.screens : ({ outputs: [], mode: "" })
    readonly property var phones: ctl ? ctl.phones : []
    readonly property string page: ctl ? ctl.statoPage : "main"

    implicitHeight: page === "screens" ? screensPage.implicitHeight
                  : page === "menu" ? menuPage.implicitHeight : mainPage.implicitHeight
    Behavior on implicitHeight { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    clip: true

    readonly property var modeNames: ({ single: "Solo questo", mirror: "Duplica", extend: "Estendi", external: "Solo esterno" })
    function screensSubtitle() {
        var n = (scr.outputs || []).length;
        if (n < 2) return "1 schermo";
        return (modeNames[scr.mode] || "Personalizzata") + " · " + n + " collegati";
    }

    // ================================================================ pagina principale
    ColumnLayout {
        id: mainPage
        width: v.width
        spacing: 8
        visible: opacity > 0
        opacity: v.page === "main" ? 1 : 0
        x: v.page === "main" ? 0 : -40
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        Text { text: "In background"; font.pixelSize: 15; font.weight: Font.DemiBold; color: th.ink; Layout.leftMargin: 4; Layout.bottomMargin: 2 }
        Text {
            visible: v.apps.length === 0
            text: "Nessuna app in background."
            font.pixelSize: 12; color: th.ink2; Layout.leftMargin: 4; Layout.bottomMargin: 4
        }
        GridLayout {
            visible: v.apps.length > 0
            Layout.fillWidth: true
            columns: 4; columnSpacing: 8; rowSpacing: 8
            Repeater {
                model: v.apps
                Rectangle {
                    id: tile
                    Layout.fillWidth: true
                    Layout.preferredWidth: 10
                    Layout.preferredHeight: 78
                    radius: 20
                    color: tileArea.containsMouse ? Qt.darker(th.chip, th.dark ? 0.85 : 1.04) : th.chip
                    scale: tileArea.pressed ? 0.94 : 1
                    Behavior on scale { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.004 } }
                    // comparsa a cascata
                    opacity: 0
                    Component.onCompleted: appear.start()
                    SequentialAnimation {
                        id: appear
                        PauseAnimation { duration: index * 30 }
                        NumberAnimation { target: tile; property: "opacity"; to: 1; duration: 200 }
                    }
                    Rectangle {
                        id: ic
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 10
                        width: 36; height: 36; radius: 12
                        color: th.dark ? Qt.rgba(1, 1, 1, 0.10) : "white"
                        Kirigami.Icon { anchors.centerIn: parent; width: 24; height: 24; source: modelData.icon }
                        Rectangle {
                            visible: !!modelData.attention
                            width: 8; height: 8; radius: 4; color: th.accent
                            anchors.right: parent.right; anchors.top: parent.top; anchors.margins: -2
                        }
                    }
                    Text {
                        anchors.top: ic.bottom; anchors.topMargin: 6
                        anchors.left: parent.left; anchors.right: parent.right; anchors.margins: 4
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.title; elide: Text.ElideRight
                        font.pixelSize: 11; color: th.ink
                    }
                    MouseArea {
                        id: tileArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.ArrowCursor
                        onClicked: (m) => {
                            if (m.button === Qt.RightButton || (modelData.itemIsMenu && modelData.menu !== "")) v.ctl.openAppMenu(modelData);
                            else v.ctl.activateApp(modelData);
                        }
                    }
                }
            }
        }

        Pill {
            th: v.th
            Layout.topMargin: 4
            icon: "video-display-symbolic"
            title: "Schermi"
            subtitle: v.screensSubtitle()
            mark: "go-next-symbolic"
            onClicked: v.ctl.openScreens()
        }

        // ---------- KDE Connect (solo con un telefono associato)
        RowLayout {
            visible: v.phones.length > 0
            Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; Layout.topMargin: 6
            Text { text: "KDE Connect"; font.pixelSize: 13; font.weight: Font.DemiBold; color: th.ink }
            Item { Layout.fillWidth: true }
            Text { text: v.phones.length === 1 ? "1 dispositivo" : v.phones.length + " dispositivi"; font.pixelSize: 12; color: th.ink2 }
        }
        Repeater {
            model: v.phones
            ColumnLayout {
                id: phoneCol
                readonly property string phoneId: modelData.id
                Layout.fillWidth: true
                spacing: 8
                Pill {
                    th: v.th
                    icon: modelData.type === "tablet" ? "tablet-symbolic" : "smartphone-symbolic"
                    title: modelData.name
                    subtitle: !modelData.reachable ? "Non raggiungibile"
                              : modelData.battery >= 0 ? "Collegato · batteria " + modelData.battery + "%" + (modelData.charging ? " (in carica)" : "")
                              : "Collegato"
                    onClicked: v.ctl.phoneAction(modelData.id, "app")
                }
                RowLayout {
                    visible: modelData.reachable
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: [["document-send-symbolic", "Invia file", "share"], ["find-location-symbolic", "Trova", "ring"],
                                ["edit-paste-symbolic", "Appunti", "clip"], ["mail-message-symbolic", "SMS", "sms"]]
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 10
                            Layout.preferredHeight: 34
                            radius: 14
                            color: actArea.containsMouse ? Qt.darker(th.chip, th.dark ? 0.85 : 1.04) : th.chip
                            scale: actArea.pressed ? 0.94 : 1
                            Behavior on scale { SpringAnimation { spring: 4; damping: 0.32; epsilon: 0.004 } }
                            Row {
                                anchors.centerIn: parent
                                spacing: 5
                                Kirigami.Icon { width: 14; height: 14; source: modelData[0]; isMask: true; color: th.ink; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: modelData[1]; font.pixelSize: 11; color: th.ink; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea {
                                id: actArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor
                                onClicked: v.ctl.phoneAction(phoneCol.phoneId, modelData[2])
                            }
                        }
                    }
                }
            }
        }
        Text {
            visible: v.ctl && v.ctl.statoMessage !== ""
            Layout.leftMargin: 4; Layout.fillWidth: true; wrapMode: Text.Wrap
            text: v.ctl ? v.ctl.statoMessage : ""
            font.pixelSize: 12; color: th.ink2
        }
        Foot {
            th: v.th
            leftText: v.apps.length === 1 ? "1 app" : v.apps.length + " app"
            rightText: "KDE Connect ›"
            onRightClicked: v.ctl.openApp("systemsettings kcm_kdeconnect")
        }
    }

    // ================================================================ pagina Schermi
    ColumnLayout {
        id: screensPage
        width: v.width
        spacing: 10
        visible: opacity > 0
        opacity: v.page === "screens" ? 1 : 0
        x: v.page === "screens" ? 0 : 40
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        Text {
            text: "‹ Stato"; font.pixelSize: 13; color: th.accent; Layout.leftMargin: 4
            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.ArrowCursor; onClicked: v.ctl.statoPage = "main" }
        }
        Text { text: "Schermi"; font.pixelSize: 15; font.weight: Font.DemiBold; color: th.ink; Layout.leftMargin: 4 }

        readonly property bool many: (v.scr.outputs || []).length >= 2
        Text {
            visible: !screensPage.many
            Layout.leftMargin: 4; Layout.fillWidth: true; wrapMode: Text.Wrap
            text: "Collega uno schermo esterno per scegliere come usarlo."
            font.pixelSize: 12; color: th.ink2
        }
        GridLayout {
            visible: screensPage.many
            Layout.fillWidth: true
            columns: 4; columnSpacing: 8
            Repeater {
                model: [["single", "Solo questo"], ["mirror", "Duplica"], ["extend", "Estendi"], ["external", "Solo esterno"]]
                Rectangle {
                    readonly property bool on: v.scr.mode === modelData[0]
                    Layout.fillWidth: true
                    Layout.preferredWidth: 10
                    Layout.preferredHeight: 64
                    radius: 18
                    color: on ? th.accent : (modeArea.containsMouse ? Qt.darker(th.chip, th.dark ? 0.85 : 1.04) : th.chip)
                    Behavior on color { ColorAnimation { duration: 160 } }
                    scale: modeArea.pressed ? 0.93 : 1
                    Behavior on scale { SpringAnimation { spring: 4; damping: 0.3; epsilon: 0.004 } }
                    ModeGlyph {
                        anchors.horizontalCenter: parent.horizontalCenter; y: 10
                        mode: modelData[0]
                        ink: parent.on ? "white" : th.ink
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom; anchors.bottomMargin: 9
                        text: modelData[1]; font.pixelSize: 11
                        color: parent.on ? "white" : th.ink
                    }
                    MouseArea { id: modeArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor; onClicked: v.ctl.setScreenMode(modelData[0]) }
                }
            }
        }

        // schema degli schermi: si trascinano per disporli
        Rectangle {
            id: arr
            visible: screensPage.many && v.scr.mode === "extend"
            Layout.fillWidth: true
            Layout.preferredHeight: 130
            radius: 18
            color: th.dark ? Qt.rgba(1, 1, 1, 0.05) : "#eef1f6"
            readonly property var outs: (v.scr.outputs || []).filter(o => o.enabled)
            // scala che fa stare tutti gli schermi nel riquadro
            readonly property var box: {
                var minx = 1e9, miny = 1e9, maxx = -1e9, maxy = -1e9;
                for (var i = 0; i < outs.length; i++) {
                    var o = outs[i];
                    minx = Math.min(minx, o.x); miny = Math.min(miny, o.y);
                    maxx = Math.max(maxx, o.x + o.w); maxy = Math.max(maxy, o.y + o.h);
                }
                if (!outs.length) return { minx: 0, miny: 0, s: 1 };
                var s = Math.min((width - 40) / Math.max(1, maxx - minx), (height - 30) / Math.max(1, maxy - miny)) * 0.8;
                return { minx: minx, miny: miny, s: s,
                         ox: (width - (maxx - minx) * s) / 2, oy: (height - (maxy - miny) * s) / 2 };
            }
            Repeater {
                model: arr.outs
                Rectangle {
                    id: mon
                    readonly property var o: modelData
                    x: arr.box.ox + (o.x - arr.box.minx) * arr.box.s
                    y: arr.box.oy + (o.y - arr.box.miny) * arr.box.s
                    width: o.w * arr.box.s; height: o.h * arr.box.s
                    radius: 6
                    color: th.dark ? "#2a2e37" : "white"
                    border.width: 2
                    border.color: index === 0 ? th.accent : th.ink2
                    z: drag.active ? 2 : 1
                    scale: drag.active ? 1.04 : 1
                    Behavior on scale { NumberAnimation { duration: 120 } }
                    Text {
                        anchors.centerIn: parent
                        text: (index + 1) + " · " + mon.o.label
                        font.pixelSize: 10; color: index === 0 ? th.accent : th.ink2
                        width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                    }
                    DragHandler {
                        id: drag
                        target: mon
                        cursorShape: Qt.ArrowCursor
                        onActiveChanged: if (!active) v.ctl.dropScreen(arr.outs, index,
                                                                      arr.box.minx + (mon.x - arr.box.ox) / arr.box.s,
                                                                      arr.box.miny + (mon.y - arr.box.oy) / arr.box.s)
                    }
                }
            }
        }
        Foot {
            th: v.th
            leftText: arr.visible ? "Trascina gli schermi per disporli" : ""
            rightText: "Altre impostazioni ›"
            onRightClicked: v.ctl.openApp("systemsettings kcm_kscreen")
        }
    }

    // ================================================================ menu di un'app (tasto destro)
    ColumnLayout {
        id: menuPage
        width: v.width
        spacing: 2
        visible: opacity > 0
        opacity: v.page === "menu" ? 1 : 0
        x: v.page === "menu" ? 0 : 40
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        Text {
            text: v.ctl && v.ctl.menuStack.length > 1 ? "‹ Indietro" : "‹ Stato"
            font.pixelSize: 13; color: th.accent; Layout.leftMargin: 4; Layout.bottomMargin: 6
            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.ArrowCursor; onClicked: v.ctl.menuBack() }
        }
        RowLayout {
            Layout.leftMargin: 4; Layout.bottomMargin: 6
            spacing: 8
            Kirigami.Icon { source: v.ctl && v.ctl.menuApp ? v.ctl.menuApp.icon : ""; Layout.preferredWidth: 20; Layout.preferredHeight: 20 }
            Text { text: v.ctl && v.ctl.menuApp ? v.ctl.menuApp.title : ""; font.pixelSize: 15; font.weight: Font.DemiBold; color: th.ink }
        }
        Text {
            visible: v.ctl && v.ctl.menuItems.length === 0
            text: v.ctl && v.ctl.menuLoading ? "Caricamento…" : "Questa app non ha un menu."
            font.pixelSize: 12; color: th.ink2; Layout.leftMargin: 4; Layout.bottomMargin: 6
        }
        Repeater {
            model: v.ctl ? v.ctl.menuItems : []
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: modelData.sep ? 9 : 34
                Rectangle {
                    visible: !!modelData.sep
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 16; x: 8; height: 1
                    color: th.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.08)
                }
                Rectangle {
                    visible: !modelData.sep
                    anchors.fill: parent
                    radius: 12
                    color: itemArea.containsMouse && modelData.enabled ? th.chip : "transparent"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                        spacing: 8
                        Text {
                            text: modelData.checked ? "✓" : ""
                            Layout.preferredWidth: 12
                            font.pixelSize: 13; color: th.accent
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.label || ""
                            elide: Text.ElideRight
                            font.pixelSize: 13
                            color: modelData.enabled ? th.ink : th.ink2
                            opacity: modelData.enabled ? 1 : 0.6
                        }
                        Text { visible: !!modelData.children; text: "›"; font.pixelSize: 16; color: th.ink2 }
                    }
                    MouseArea {
                        id: itemArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor
                        enabled: !modelData.sep && modelData.enabled
                        onClicked: v.ctl.menuPick(modelData)
                    }
                }
            }
        }
    }
}
