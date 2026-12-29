// Isola grande con Claude Code: stato, cronometro e cartella del progetto.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: cv
    property var island
    spacing: 6

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Sparkle { width: 20; height: 20; color: cv.island.claudeColor; spinning: cv.island.claudeState === "run" }
        Text { text: "Claude Code"; color: cv.island.textColor; font.pixelSize: 15; font.weight: Font.DemiBold }
        Text {
            Layout.fillWidth: true; elide: Text.ElideRight
            color: cv.island.subColor; font.pixelSize: 12
            text: cv.island.claudeState === "run" ? "sta scrivendo…"
                : cv.island.claudeState === "wait" ? "aspetta una tua risposta"
                : "risposta pronta in " + Math.round(cv.island.claudeSecs) + " s"
            + (cv.island.claudeRunning > 1 ? " · " + cv.island.claudeRunning + " sessioni" : "")
        }
    }
    Text {
        text: cv.island.fmt(cv.island.claudeSecs)
        color: cv.island.claudeColor
        font.pixelSize: 42; font.weight: Font.Light
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Text {
            Layout.fillWidth: true; elide: Text.ElideMiddle
            color: cv.island.subColor; font.pixelSize: 12
            text: (cv.island.claudeCwd !== "" ? cv.island.claudeCwd.replace(/^\/home\/[^\/]+/, "~") : "Claude Code")
        }
        CircleButton {
            island: cv.island
            visible: cv.island.claudeCwd !== ""
            label: "Apri cartella"
            onClicked: cv.island.runCommand("dolphin " + cv.island.shellQuote(cv.island.claudeCwd))
        }
    }
}
