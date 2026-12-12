// ForkOS, stile Windows: una taskbar in basso con Start e applicazioni
// centrati, area di notifica e orologio a destra.
forkosClearPanels();

var bar = new Panel;
bar.location = "bottom";
bar.height = Math.round(gridUnit * 2.7);
bar.floating = false;
bar.lengthMode = "fill";
bar.addWidget("org.kde.plasma.panelspacer");
var start = bar.addWidget("org.forkos.launcher");
start.currentConfigGroup = ["General"];
start.writeConfig("icon", "forkos-symbolic");
start.globalShortcut = "Alt+F1";
forkosTasks(bar);
bar.addWidget("org.kde.plasma.panelspacer");
bar.addWidget("org.kde.plasma.systemtray");
forkosClock(bar);
bar.addWidget("org.forkos.island");
bar.addWidget("org.kde.plasma.showdesktop");
