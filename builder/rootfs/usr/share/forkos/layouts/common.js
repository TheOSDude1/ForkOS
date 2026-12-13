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

function forkosClock(panel) {
    var clock = panel.addWidget("org.kde.plasma.digitalclock");
    clock.currentConfigGroup = ["Appearance"];
    clock.writeConfig("showDate", true);
    clock.writeConfig("dateDisplayFormat", "BesideTime");
    clock.writeConfig("dateFormat", "custom");
    clock.writeConfig("customDateFormat", "ddd d MMM");
    // dimensione fissa come nel mockup (non segue l'altezza della barra)
    clock.writeConfig("autoFontAndSize", false);
    clock.writeConfig("fontFamily", "Inter");
    clock.writeConfig("fontWeight", 500);
    clock.writeConfig("fontSize", 10);
    return clock;
}

function forkosTasks(panel) {
    var tasks = panel.addWidget("org.kde.plasma.icontasks");
    tasks.currentConfigGroup = ["General"];
    tasks.writeConfig("launchers", forkosLaunchers);
    tasks.writeConfig("fill", false);
    tasks.writeConfig("showOnlyCurrentDesktop", false);
    return tasks;
}

// Area di notifica: le icone che il Pannello rapido ForkOS già mostra
// (rete, volume, batteria, Bluetooth, luminosità) finiscono sotto la freccia.
function forkosTray(panel) {
    var tray = panel.addWidget("org.kde.plasma.systemtray");
    var trayId = tray.readConfig("SystrayContainmentId");
    if (trayId) {
        var tc = desktopById(trayId);
        if (tc) {
            tc.currentConfigGroup = ["General"];
            tc.writeConfig("hiddenItems", [
                "org.kde.plasma.networkmanagement",
                "org.kde.plasma.volume",
                "org.kde.plasma.battery",
                "org.kde.plasma.bluetooth",
                "org.kde.plasma.brightness"
            ]);
        }
    }
    panel.addWidget("org.forkos.quicksettings");
    return tray;
}
