// ForkOS: funzioni comuni ai layout (Plasma desktop scripting).
// Le scelte dell'utente arrivano da "forkos-desktop config", che mette davanti a
// questo file "var forkosCfg = {...};". Al primo avvio valgono i valori qui sotto.
if (typeof forkosCfg === "undefined") {
    var forkosCfg = {
        bar: ["appmenu", "stato", "devices", "notifications", "control", "calendar", "island"],
        winbar: ["stato", "devices", "notifications", "control", "calendar", "island"],
        launchers: [
            "applications:org.kde.dolphin.desktop",
            "applications:org.mozilla.firefox.desktop",
            "applications:org.kde.konsole.desktop",
            "applications:vlc.desktop",
            "applications:org.forkos.software.desktop",
            "applications:org.forkos.impostazioni.desktop"
        ],
        dockPos: "bottom", trash: true, winAlign: "center"
    };
}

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

function forkosBarMenu(panel, kind) {
    var w = panel.addWidget("org.forkos.barmenu");
    w.currentConfigGroup = ["General"];
    w.writeConfig("kind", kind);
    return w;
}

function forkosTasks(panel) {
    var tasks = panel.addWidget("org.kde.plasma.icontasks");
    tasks.currentConfigGroup = ["General"];
    tasks.writeConfig("launchers", forkosCfg.launchers);
    tasks.writeConfig("fill", false);
    tasks.writeConfig("showOnlyCurrentDesktop", false);
    return tasks;
}

// Gli elementi della barra, nell'ordine scelto. Al posto dell'area di notifica di
// KDE ci sono la freccetta "Stato" (app in background, Schermi, KDE Connect), i
// dischi (solo se collegati), la campanella e il Centro di controllo.
function forkosItems(panel, items) {
    for (var i = 0; i < items.length; i++) {
        var k = items[i];
        if (k === "appmenu") continue;                  // sta a sinistra, vedi mac.js
        else if (k === "control") panel.addWidget("org.forkos.quicksettings");
        else if (k === "island") panel.addWidget("org.forkos.island");
        else forkosBarMenu(panel, k);
    }
}
// ForkOS, stile macOS: barra in alto (menu globale, area di notifica, orologio)
// e dock flottante (in basso, a sinistra o a destra).
forkosClearPanels();

var bar = new Panel;
bar.location = "top";
bar.height = Math.round(gridUnit * 1.6);
bar.floating = false;
bar.addWidget("org.forkos.logomenu");
if (forkosCfg.bar.indexOf("appmenu") >= 0) bar.addWidget("org.kde.plasma.appmenu");
bar.addWidget("org.kde.plasma.panelspacer");
forkosItems(bar, forkosCfg.bar);

var dock = new Panel;
dock.location = forkosCfg.dockPos;
dock.height = Math.round(gridUnit * 3.4);
dock.floating = true;
dock.lengthMode = "fit";
dock.alignment = "center";
dock.hiding = "none";
var apps = dock.addWidget("org.forkos.launcher");
apps.globalShortcut = "Alt+F1";
forkosTasks(dock);
if (forkosCfg.trash) {
    dock.addWidget("org.kde.plasma.marginsseparator");
    dock.addWidget("org.kde.plasma.trash");
}
forkosGlass(bar);
forkosGlass(dock);
// ForkOS: sfondo predefinito "Biforcazione" (versione chiara o scura automatica).
var forkosDesktops = desktops();
for (var d = 0; d < forkosDesktops.length; d++) {
    forkosDesktops[d].wallpaperPlugin = "org.kde.image";
    forkosDesktops[d].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    forkosDesktops[d].writeConfig("Image", "file:///usr/share/wallpapers/ForkOS/");
}
// Primo avvio: i widget ForkOS a sinistra del desktop (posizioni sulla griglia di
// 16 px di Plasma). Le stesse di WIDGETS in /usr/libexec/forkos/forkos-desktop, che
// dopo il primo accesso controlla che siano al loro posto.
var forkosWidgets = [
    ["clock", 16, 16, 304, 128], ["weather", 16, 160, 144, 144], ["calendar", 176, 160, 144, 144],
    ["system", 16, 320, 304, 112], ["reminders", 16, 448, 304, 176]
];
var forkosDesktops = desktops();
for (var i = 0; i < forkosDesktops.length; i++) {
    for (var n = 0; n < forkosWidgets.length; n++) {
        var f = forkosWidgets[n];
        var fw = forkosDesktops[i].addWidget("org.forkos.widgets", f[1], f[2], f[3], f[4]);
        fw.currentConfigGroup = ["General"];
        fw.writeConfig("kind", f[0]); fw.writeConfig("posX", f[1]); fw.writeConfig("posY", f[2]);
    }
    // icone del desktop (es. "Installa ForkOS") a destra, lontano dai widget
    forkosDesktops[i].currentConfigGroup = ["General"];
    forkosDesktops[i].writeConfig("alignment", 1);
    forkosDesktops[i].writeConfig("arrangement", 1);
}
