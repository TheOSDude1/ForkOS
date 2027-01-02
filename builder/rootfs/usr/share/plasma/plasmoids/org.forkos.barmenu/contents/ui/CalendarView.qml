// Orologio, calendario del mese e promemoria (dai widget del desktop).
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: v
    property var th
    property var ctl
    spacing: 10
    property date shown: new Date()
    readonly property date today: ctl ? ctl.now : new Date()
    readonly property var months: ["Gennaio", "Febbraio", "Marzo", "Aprile", "Maggio", "Giugno", "Luglio",
                                   "Agosto", "Settembre", "Ottobre", "Novembre", "Dicembre"]
    function move(d) { var x = new Date(shown); x.setDate(1); x.setMonth(x.getMonth() + d); shown = x; }
    Connections { target: v.ctl; ignoreUnknownSignals: true; function onPanelOpenChanged() { if (v.ctl.panelOpen) v.shown = new Date(); } }

    ColumnLayout {
        spacing: 0
        Layout.leftMargin: 4
        Text { text: Qt.formatTime(v.today, "HH:mm"); font.family: "Inter"; font.pixelSize: 34; font.weight: Font.Light; color: th.ink }
        Text {
            text: { var s = v.today.toLocaleDateString(Qt.locale("it_IT"), "dddd d MMMM"); return s.charAt(0).toUpperCase() + s.slice(1); }
            font.pixelSize: 13; color: th.ink2
        }
    }
    RowLayout {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; Layout.topMargin: 4
        Text { text: v.months[v.shown.getMonth()] + " " + v.shown.getFullYear(); font.pixelSize: 15; font.weight: Font.DemiBold; color: th.ink; Layout.fillWidth: true }
        Repeater {
            model: ["‹", "›"]
            Rectangle {
                width: 28; height: 28; radius: 14
                color: navArea.containsMouse ? th.chip : "transparent"
                Text { anchors.centerIn: parent; text: modelData; font.pixelSize: 18; color: th.ink2 }
                MouseArea { id: navArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor; onClicked: v.move(index === 0 ? -1 : 1) }
            }
        }
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: grid.implicitHeight + 20
        radius: 22
        color: th.chip
        Grid {
            id: grid
            anchors.centerIn: parent
            columns: 7; columnSpacing: 4; rowSpacing: 2
            readonly property int cell: 36
            Repeater {
                model: ["L", "M", "M", "G", "V", "S", "D"]
                Text { width: grid.cell; height: 20; text: modelData; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; font.weight: Font.DemiBold; color: th.ink2 }
            }
            Repeater {
                model: 42
                Rectangle {
                    readonly property date first: new Date(v.shown.getFullYear(), v.shown.getMonth(), 1)
                    readonly property int offset: (first.getDay() + 6) % 7
                    readonly property date day: new Date(v.shown.getFullYear(), v.shown.getMonth(), 1 + index - offset)
                    readonly property bool inMonth: day.getMonth() === v.shown.getMonth()
                    readonly property bool isToday: day.toDateString() === v.today.toDateString()
                    visible: index < 35 || offset + new Date(v.shown.getFullYear(), v.shown.getMonth() + 1, 0).getDate() > 35
                    width: grid.cell; height: 32; radius: 16
                    color: isToday ? th.accent : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: parent.day.getDate()
                        font.pixelSize: 13; font.weight: parent.isToday ? Font.DemiBold : Font.Normal
                        color: parent.isToday ? "white" : th.ink
                        opacity: parent.inMonth ? 1 : 0.35
                    }
                }
            }
        }
    }
    Repeater {
        model: v.ctl ? v.ctl.reminders : []
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 44; radius: 18; color: th.chip
            Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 4; height: 24; radius: 2; color: th.accent }
            Column {
                x: 26; anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 36
                Text { width: parent.width; text: modelData.text; elide: Text.ElideRight; font.pixelSize: 13; color: th.ink }
                Text { text: "Promemoria"; font.pixelSize: 11; color: th.ink2 }
            }
        }
    }
    Foot {
        th: v.th
        leftText: ""
        rightText: "Impostazioni data e ora ›"
        onRightClicked: v.ctl.openApp("systemsettings kcm_clock")
    }
}
