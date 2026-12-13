// ForkOS: funzioni comuni ai layout (Plasma desktop scripting).
var forkosLaunchers = [
    "applications:org.kde.dolphin.desktop",
    "applications:org.mozilla.firefox.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:vlc.desktop",
    "applications:org.kde.discover.desktop",
    "applications:systemsettings.desktop"
];

function forkosClearPanels() {
    var list = panels();
    for (var i = 0; i < list.length; i++) {
        list[i].remove();
    }
}

// Orologio ForkOS: cliccandolo si apre il calendario nello stile del Centro di controllo.
function forkosClock(panel) {
    return forkosBarMenu(panel, "calendar");
}

function forkosBarMenu(panel, kind) {
    var w = panel.addWidget("org.forkos.barmenu");
    w.currentConfigGroup = ["General"];
    w.writeConfig("kind", kind);
    return w;
}

function forkosTasks(panel) {
    var tasks = panel.addWidget("org.kde.plasma.icontasks");
    tasks.currentConfigGroup = ["General"];
    tasks.writeConfig("launchers", forkosLaunchers);
    tasks.writeConfig("fill", false);
    tasks.writeConfig("showOnlyCurrentDesktop", false);
    return tasks;
}

// Area di notifica: le icone che ForkOS già mostra nella barra (rete, volume,
// batteria, Bluetooth, luminosità, dischi, notifiche) finiscono sotto la freccia.
var forkosTrayHidden = [
    "org.kde.plasma.networkmanagement",
    "org.kde.plasma.volume",
    "org.kde.plasma.battery",
    "org.kde.plasma.bluetooth",
    "org.kde.plasma.brightness",
    "org.kde.plasma.devicenotifier",
    "org.kde.plasma.notifications"
];
function forkosTray(panel) {
    var tray = panel.addWidget("org.kde.plasma.systemtray");
    var trayId = tray.readConfig("SystrayContainmentId");
    if (trayId) {
        var tc = desktopById(trayId);
        if (tc) {
            tc.currentConfigGroup = ["General"];
            tc.writeConfig("hiddenItems", forkosTrayHidden);
        }
    }
    // menu ForkOS: dischi (solo se collegati), notifiche, reti, poi il Centro di controllo
    forkosBarMenu(panel, "devices");
    forkosBarMenu(panel, "notifications");
    forkosBarMenu(panel, "network");
    panel.addWidget("org.forkos.quicksettings");
    return tray;
}
