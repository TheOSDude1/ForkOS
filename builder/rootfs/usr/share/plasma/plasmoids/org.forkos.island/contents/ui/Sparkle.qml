// Stellina a quattro punte (simbolo generico, non il logo di Claude).
import QtQuick

Canvas {
    id: sp
    property color color: "#e9a07a"
    property bool spinning: false
    width: 16; height: 16
    onColorChanged: requestPaint()
    onPaint: {
        var c = getContext("2d"), w = width, h = height;
        c.reset();
        c.fillStyle = color;
        c.beginPath();
        c.moveTo(w * 0.5, 0);
        c.quadraticCurveTo(w * 0.58, h * 0.42, w, h * 0.5);
        c.quadraticCurveTo(w * 0.58, h * 0.58, w * 0.5, h);
        c.quadraticCurveTo(w * 0.42, h * 0.58, 0, h * 0.5);
        c.quadraticCurveTo(w * 0.42, h * 0.42, w * 0.5, 0);
        c.fill();
    }
    RotationAnimation on rotation {
        running: sp.spinning; loops: Animation.Infinite
        from: 0; to: 360; duration: 2400
    }
    Binding on rotation { when: !sp.spinning; value: 0 }
}
