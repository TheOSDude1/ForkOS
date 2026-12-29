// ForkOS, stile Windows: una taskbar in basso con Start e applicazioni
// centrati (o a sinistra), area di notifica e orologio a destra.
forkosClearPanels();

var bar = new Panel;
bar.location = "bottom";
bar.height = Math.round(gridUnit * 2.7);
bar.floating = false;
bar.lengthMode = "fill";
if (forkosCfg.winAlign !== "left") bar.addWidget("org.kde.plasma.panelspacer");
var start = bar.addWidget("org.forkos.launcher");
start.currentConfigGroup = ["General"];
start.writeConfig("icon", "forkos-symbolic");
start.globalShortcut = "Alt+F1";
forkosTasks(bar);
bar.addWidget("org.kde.plasma.panelspacer");
forkosItems(bar, forkosCfg.winbar);
bar.addWidget("org.kde.plasma.showdesktop");
forkosGlass(bar);
