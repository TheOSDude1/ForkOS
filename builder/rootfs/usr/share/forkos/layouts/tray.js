// ForkOS: l'area di notifica di KDE non serve più (la sostituiscono la freccetta
// "Stato" e le notifiche ForkOS). Se un pannello ha già la freccetta ForkOS,
// toglie l'area di KDE rimasta da una versione precedente. Eseguito a ogni accesso.
var forkosPanels = panels();
for (var i = 0; i < forkosPanels.length; i++) {
    var p = forkosPanels[i];
    var hasStato = false;
    var menus = p.widgets("org.forkos.barmenu");
    for (var m = 0; m < menus.length; m++) {
        menus[m].currentConfigGroup = ["General"];
        if (menus[m].readConfig("kind", "") === "stato") hasStato = true;
    }
    if (!hasStato) continue;
    var ws = p.widgets("org.kde.plasma.systemtray");
    for (var j = 0; j < ws.length; j++) ws[j].remove();
}
