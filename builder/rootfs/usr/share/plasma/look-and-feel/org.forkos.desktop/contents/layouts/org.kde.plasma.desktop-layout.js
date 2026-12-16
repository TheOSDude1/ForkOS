// ForkOS: funzioni comuni ai layout (Plasma desktop scripting).
var forkosLaunchers = [
    "applications:org.kde.dolphin.desktop",
    "applications:org.mozilla.firefox.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:vlc.desktop",
    "applications:org.forkos.software.desktop",
    "applications:org.forkos.impostazioni.desktop"
];

// Vetro smerigliato sempre (anche con una finestra ingrandita): "Opacità" del pannello
// = traslucido. Se l'interfaccia di scripting cambiasse, resta il valore di Plasma.
function forkosGlass(panel) {
    try {
        var views = new ConfigFile("plasmashellrc", "PlasmaViews");
        var cfg = new ConfigFile(views, "Panel " + panel.id);
        cfg.writeEntry("panelOpacity", 2);
    } catch (e) {
        print("ForkOS: opacità del pannello non impostata: " + e);
    }
}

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

function forkosTray(panel) {
    // Al posto dell'area di notifica di KDE: la freccetta "Stato" (app in
    // background, Schermi, KDE Connect), i dischi (solo se collegati), la
    // campanella (che mostra anche le notifiche a comparsa) e il Centro di controllo.
    var stato = forkosBarMenu(panel, "stato");
    forkosBarMenu(panel, "devices");
    forkosBarMenu(panel, "notifications");
    panel.addWidget("org.forkos.quicksettings");
    return stato;
}
// ForkOS, stile macOS: barra in alto (menu globale, area di notifica, orologio)
// e dock flottante centrato in basso.
forkosClearPanels();

var bar = new Panel;
bar.location = "top";
bar.height = Math.round(gridUnit * 1.6);
bar.floating = false;
bar.addWidget("org.forkos.logomenu");
bar.addWidget("org.kde.plasma.appmenu");
bar.addWidget("org.kde.plasma.panelspacer");
forkosTray(bar);
forkosClock(bar);
bar.addWidget("org.forkos.island");

var dock = new Panel;
dock.location = "bottom";
dock.height = Math.round(gridUnit * 3.4);
dock.floating = true;
dock.lengthMode = "fit";
dock.alignment = "center";
dock.hiding = "none";
var apps = dock.addWidget("org.forkos.launcher");
apps.globalShortcut = "Alt+F1";
forkosTasks(dock);
dock.addWidget("org.kde.plasma.marginsseparator");
dock.addWidget("org.kde.plasma.trash");
forkosGlass(bar);
forkosGlass(dock);
// ForkOS: sfondo predefinito "Biforcazione" (versione chiara o scura automatica).
var forkosDesktops = desktops();
for (var d = 0; d < forkosDesktops.length; d++) {
    forkosDesktops[d].wallpaperPlugin = "org.kde.image";
    forkosDesktops[d].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    forkosDesktops[d].writeConfig("Image", "file:///usr/share/wallpapers/ForkOS/");
}
// Primo avvio: colonna di widget ForkOS a sinistra del desktop.
var forkosDesktops = desktops();
for (var i = 0; i < forkosDesktops.length; i++) {
    forkosDesktops[i].addWidget("org.forkos.widgets", 20, 20, 300, 640);
    // icone del desktop (es. "Installa ForkOS") a destra, lontano dai widget
    forkosDesktops[i].currentConfigGroup = ["General"];
    forkosDesktops[i].writeConfig("alignment", 1);
    forkosDesktops[i].writeConfig("arrangement", 1);
}
