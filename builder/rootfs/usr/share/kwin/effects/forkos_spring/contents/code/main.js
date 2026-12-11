/*
 * ForkOS: apertura e chiusura delle finestre "a molla".
 * Apertura: da 86% a 100% con un piccolo rimbalzo (QEasingCurve.OutBack) e comparsa rapida.
 * Chiusura: rimpicciolisce al 90% e svanisce.
 * Stessa struttura dell'effetto "Scala" di KWin; licenza GPL-3.0-or-later.
 */
"use strict";

var OPEN_MS = 420;
var FADE_IN_MS = 160;
var CLOSE_MS = 200;
var ignoredClasses = [
    "ksmserver ksmserver", "ksmserver-logout-greeter ksmserver-logout-greeter",
    "ksplashqml ksplashqml", "org.kde.plasmashell org.kde.plasmashell",
    "org.kde.plasmashell plasmashell", "plasmashell plasmashell", "plasmashell org.kde.plasmashell"
];

var forkosSpring = {
    eligible: function (window) {
        if (effects.hasActiveFullScreenEffect) return false;
        if (!window.visible || window.skipsCloseAnimation) return false;
        if (ignoredClasses.indexOf(window.windowClass) !== -1) return false;
        if (window.popupWindow || window.outline || window.lockScreen) return false;
        return window.normalWindow || window.dialog;
    },
    windowAdded: function (window) {
        if (!forkosSpring.eligible(window)) return;
        if (!effect.grab(window, Effect.WindowAddedGrabRole)) return;
        window.forkosOpen = animate({
            window: window,
            animations: [
                { type: Effect.Scale, from: 0.86, to: 1.0, duration: OPEN_MS, curve: QEasingCurve.OutBack },
                { type: Effect.Opacity, from: 0.0, to: 1.0, duration: FADE_IN_MS, curve: QEasingCurve.OutCubic }
            ]
        });
    },
    windowClosed: function (window) {
        if (!forkosSpring.eligible(window)) return;
        if (!effect.grab(window, Effect.WindowClosedGrabRole)) return;
        if (window.forkosOpen) {
            cancel(window.forkosOpen);
            delete window.forkosOpen;
        }
        animate({
            window: window,
            animations: [
                { type: Effect.Scale, from: 1.0, to: 0.9, duration: CLOSE_MS, curve: QEasingCurve.InCubic },
                { type: Effect.Opacity, from: 1.0, to: 0.0, duration: CLOSE_MS, curve: QEasingCurve.InCubic }
            ]
        });
    },
    init: function () {
        effects.windowAdded.connect(forkosSpring.windowAdded);
        effects.windowClosed.connect(forkosSpring.windowClosed);
    }
};

forkosSpring.init();
