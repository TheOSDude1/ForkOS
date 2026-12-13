// Primo avvio: colonna di widget ForkOS a sinistra del desktop.
var forkosDesktops = desktops();
for (var i = 0; i < forkosDesktops.length; i++) {
    forkosDesktops[i].addWidget("org.forkos.widgets", 20, 20, 300, 640);
}
