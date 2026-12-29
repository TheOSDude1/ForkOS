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
