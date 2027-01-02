/*
 * ForkOS: apertura e chiusura "a molla" di finestre e menu.
 * Finestre: da 90% a 100% con un piccolo rimbalzo (QEasingCurve.OutBack) e comparsa
 * rapida; alla chiusura rimpiccioliscono e svaniscono.
 * Menu (tasto destro, menu a tendina, menu ForkOS): nascono dall'angolo vicino al
 * puntatore con un lieve rimbalzo e ci rientrano quando si chiudono.
 * Suggerimenti, notifiche e altre finestrelle: semplice dissolvenza, come l'effetto
 * "fadingpopups" di KWin, che qui è spento (kwinrc).
 * Stessa struttura degli effetti "Scala" e "Dissolvenza" di KWin; GPL-3.0-or-later.
 */
"use strict";

var OPEN_MS = 420, OPEN_FROM = 0.9;
var FADE_IN_MS = 160;
var CLOSE_MS = 220, CLOSE_TO = 0.9;
var MENU_OPEN_MS = 330, MENU_FROM = 0.84;
var MENU_CLOSE_MS = 210, MENU_TO = 0.88;
var ignoredClasses = [
    "ksmserver ksmserver", "ksmserver-logout-greeter ksmserver-logout-greeter",
    "kscreenlocker_greet kscreenlocker_greet", "ksplashqml ksplashqml"
];
var shellClasses = [
    "org.kde.plasmashell org.kde.plasmashell", "org.kde.plasmashell plasmashell",
    "plasmashell plasmashell", "plasmashell org.kde.plasmashell"
];

var forkosSpring = {
    // "window", "menu", "fade" oppure "" (non si anima)
    kind: function (window) {
        if (effects.hasActiveFullScreenEffect || !window.visible) return "";
        if (ignoredClasses.indexOf(window.windowClass) !== -1 || window.lockScreen) return "";
        if (window.caption === "forkos-menu") return "menu";
        if (window.outline) return "fade";
        if (window.popupWindow) {
            // i suggerimenti sono bassi: un menu ha almeno un paio di voci
            return window.tooltip || window.height < 56 || window.width < 56 ? "fade" : "menu";
        }
        if (window.notification || window.onScreenDisplay || window.criticalNotification || window.appletPopup
                || window.splash || window.toolbar || (!window.managed && !window.utility)) return "fade";
        if (shellClasses.indexOf(window.windowClass) !== -1) return "";
        return window.normalWindow || window.dialog ? "window" : "";
    },
    // angolo del menu più vicino al puntatore: -1 sinistra/alto, 1 destra/basso
    corner: function (window) {
        if (window.caption === "forkos-menu") return { x: -1, y: -1 };
        var c = effects.cursorPos, g = window.geometry;
        return { x: c.x > g.x + g.width / 2 ? 1 : -1, y: c.y > g.y + g.height / 2 ? 1 : -1 };
    },
    // KWin ingrandisce dal centro: lo spostamento tiene fermo l'angolo
    shift: function (window, corner, scale) {
        return { value1: corner.x * window.width * (1 - scale) / 2, value2: corner.y * window.height * (1 - scale) / 2 };
    },
    windowAdded: function (window) {
        var kind = forkosSpring.kind(window);
        if (kind === "" || !effect.grab(window, Effect.WindowAddedGrabRole)) return;
        var list = [{ type: Effect.Opacity, from: 0.0, to: 1.0, duration: animationTime(kind === "window" ? FADE_IN_MS : 120), curve: QEasingCurve.OutCubic }];
        if (kind === "window") {
            list.push({ type: Effect.Scale, from: OPEN_FROM, to: 1.0, duration: animationTime(OPEN_MS), curve: QEasingCurve.OutBack });
        } else if (kind === "menu") {
            window.forkosCorner = forkosSpring.corner(window);
            list.push({ type: Effect.Scale, from: MENU_FROM, to: 1.0, duration: animationTime(MENU_OPEN_MS), curve: QEasingCurve.OutBack });
            list.push({ type: Effect.Translation, from: forkosSpring.shift(window, window.forkosCorner, MENU_FROM), to: { value1: 0, value2: 0 },
                        duration: animationTime(MENU_OPEN_MS), curve: QEasingCurve.OutBack });
        }
        // lo sfondo sfocato resta anche mentre la finestra si muove
        window.setData(Effect.WindowForceBlurRole, true);
        window.forkosOpen = animate({ window: window, animations: list });
    },
    windowClosed: function (window) {
        var kind = forkosSpring.kind(window);
        if (kind === "" || window.skipsCloseAnimation || !effect.grab(window, Effect.WindowClosedGrabRole)) return;
        if (window.forkosOpen) {
            cancel(window.forkosOpen);
            delete window.forkosOpen;
        }
        var ms = animationTime(kind === "window" ? CLOSE_MS : kind === "menu" ? MENU_CLOSE_MS : 150);
        var list = [{ type: Effect.Opacity, from: 1.0, to: 0.0, duration: ms, curve: QEasingCurve.InCubic }];
        if (kind === "window") {
            list.push({ type: Effect.Scale, from: 1.0, to: CLOSE_TO, duration: ms, curve: QEasingCurve.InCubic });
        } else if (kind === "menu") {
            // InBack: prima si gonfia appena, poi rientra nell'angolo
            var corner = window.forkosCorner || forkosSpring.corner(window);
            list.push({ type: Effect.Scale, from: 1.0, to: MENU_TO, duration: ms, curve: QEasingCurve.InBack });
            list.push({ type: Effect.Translation, from: { value1: 0, value2: 0 }, to: forkosSpring.shift(window, corner, MENU_TO), duration: ms, curve: QEasingCurve.InBack });
        }
        window.setData(Effect.WindowForceBlurRole, true);
        animate({ window: window, animations: list });
    },
    // un altro effetto (per esempio lo scorrimento dei pannelli) ha la precedenza
    dataChanged: function (window, role) {
        if (role === Effect.WindowAddedGrabRole && window.forkosOpen && effect.isGrabbed(window, role)) {
            cancel(window.forkosOpen);
            delete window.forkosOpen;
        }
    },
    animationEnded: function (window) {
        if (window.forkosOpen) delete window.forkosOpen;
        window.setData(Effect.WindowForceBlurRole, null);
    },
    init: function () {
        effects.windowAdded.connect(forkosSpring.windowAdded);
        effects.windowClosed.connect(forkosSpring.windowClosed);
        effects.windowDataChanged.connect(forkosSpring.dataChanged);
        effect.animationEnded.connect(forkosSpring.animationEnded);
    }
};

forkosSpring.init();
