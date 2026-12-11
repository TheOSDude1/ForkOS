/*
 * ForkOS: schermata di caricamento dopo il login (KSplash).
 * Identica alla schermata di avvio: logo con scritta e barra che scorre di continuo.
 * Stesse proporzioni del tema Plymouth (logo 150 px e barra 220 px a 1920 px di larghezza).
 */
import QtQuick 2.15

Rectangle {
    id: root
    color: "#0b0d11"
    property int stage

    readonly property real unit: width / 1920

    Image {
        id: logo
        source: "images/forkos-logo.svg"
        fillMode: Image.PreserveAspectFit
        width: Math.round(150 * root.unit)
        sourceSize.width: width * 2
        smooth: true
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - paintedHeight) * 0.45)
    }

    Item {
        id: track
        width: Math.round(220 * root.unit)
        height: Math.max(3, Math.round(4 * root.unit))
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) * 0.62)
        clip: true

        Rectangle { anchors.fill: parent; radius: height / 2; color: "#ffffff"; opacity: 0.16 }

        // Due segmenti con le stesse curve dell'anteprima approvata.
        Rectangle {
            id: segA
            property real l: -35
            property real r: 100
            x: track.width * l / 100
            width: Math.max(0, track.width * (100 - r - l) / 100)
            height: track.height; radius: height / 2; color: "#ffffff"
        }
        Rectangle {
            id: segB
            property real l: -200
            property real r: 100
            x: track.width * l / 100
            width: Math.max(0, track.width * (100 - r - l) / 100)
            height: track.height; radius: height / 2; color: "#ffffff"
        }

        SequentialAnimation {
            running: true; loops: Animation.Infinite
            ParallelAnimation {
                NumberAnimation { target: segA; property: "l"; from: -35; to: 100; duration: 1260
                    easing.type: Easing.BezierSpline; easing.bezierCurve: [0.65, 0.815, 0.735, 0.395, 1, 1] }
                NumberAnimation { target: segA; property: "r"; from: 100; to: -90; duration: 1260
                    easing.type: Easing.BezierSpline; easing.bezierCurve: [0.65, 0.815, 0.735, 0.395, 1, 1] }
            }
            PauseAnimation { duration: 840 }
        }
        Timer { interval: 1150; running: true; onTriggered: animB.start() }
        SequentialAnimation {
            id: animB
            running: false; loops: Animation.Infinite
            ParallelAnimation {
                NumberAnimation { target: segB; property: "l"; from: -200; to: 107; duration: 1260
                    easing.type: Easing.BezierSpline; easing.bezierCurve: [0.165, 0.84, 0.44, 1, 1, 1] }
                NumberAnimation { target: segB; property: "r"; from: 100; to: -8; duration: 1260
                    easing.type: Easing.BezierSpline; easing.bezierCurve: [0.165, 0.84, 0.44, 1, 1, 1] }
            }
            PauseAnimation { duration: 840 }
        }
    }
}
