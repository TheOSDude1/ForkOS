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
