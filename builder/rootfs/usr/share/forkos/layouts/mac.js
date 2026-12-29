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
