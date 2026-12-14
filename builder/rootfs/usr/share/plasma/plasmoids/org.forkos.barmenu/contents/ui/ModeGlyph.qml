// Disegnino della modalità degli schermi (solo questo, duplica, estendi, solo esterno).
import QtQuick

Item {
    id: g
    property string mode
    property color ink
    width: 34; height: 22
    Rectangle {           // schermo "principale"
        visible: g.mode !== "external"
        x: g.mode === "extend" ? 1 : (g.mode === "mirror" ? 2 : 6)
        y: g.mode === "extend" ? 5 : 3
        width: g.mode === "extend" ? 15 : (g.mode === "mirror" ? 16 : 22)
        height: g.mode === "extend" ? 12 : (g.mode === "mirror" ? 12 : 15)
        radius: 3; color: "transparent"; border.width: 2; border.color: g.ink
    }
    Rectangle {           // schermo esterno
        visible: g.mode !== "single"
        x: g.mode === "extend" ? 18 : (g.mode === "mirror" ? 14 : 12)
        y: g.mode === "extend" ? 5 : (g.mode === "mirror" ? 7 : 3)
        width: g.mode === "external" ? 20 : (g.mode === "extend" ? 15 : 16)
        height: g.mode === "external" ? 15 : 12
        radius: 3
        color: g.mode === "mirror" ? Qt.rgba(g.ink.r, g.ink.g, g.ink.b, 0.35) : "transparent"
        border.width: g.mode === "mirror" ? 0 : 2; border.color: g.ink
    }
    Rectangle {           // "solo esterno": il portatile spento, in piccolo
        visible: g.mode === "external"
        x: 2; y: 7; width: 12; height: 9; radius: 2
        color: "transparent"; border.width: 1.5; border.color: g.ink; opacity: 0.4
    }
}
