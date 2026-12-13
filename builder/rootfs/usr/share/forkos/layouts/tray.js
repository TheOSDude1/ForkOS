// ForkOS: nell'area di notifica nasconde (sotto la freccia) le icone che il
// Pannello rapido già mostra. Eseguito a ogni accesso e dopo un cambio di stile,
// quando l'area di notifica esiste già (al primo avvio non è ancora pronta).
var forkosHide = ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume",
                  "org.kde.plasma.battery", "org.kde.plasma.bluetooth",
                  "org.kde.plasma.brightness", "org.kde.plasma.devicenotifier",
                  "org.kde.plasma.notifications"];
var forkosPanels = panels();
for (var i = 0; i < forkosPanels.length; i++) {
    var ws = forkosPanels[i].widgets("org.kde.plasma.systemtray");
    for (var j = 0; j < ws.length; j++) {
        var trayId = ws[j].readConfig("SystrayContainmentId");
        var tc = trayId ? desktopById(trayId) : null;
        if (!tc) continue;
        tc.currentConfigGroup = ["General"];
        var hidden = tc.readConfig("hiddenItems", []);
        if (typeof hidden === "string") hidden = hidden === "" ? [] : hidden.split(",");
        for (var k = 0; k < forkosHide.length; k++) {
            if (hidden.indexOf(forkosHide[k]) < 0) hidden.push(forkosHide[k]);
        }
        tc.writeConfig("hiddenItems", hidden);
        var shown = tc.readConfig("shownItems", []);
        if (typeof shown === "string") shown = shown === "" ? [] : shown.split(",");
        tc.writeConfig("shownItems", shown.filter(function (x) { return forkosHide.indexOf(x) < 0; }));
        tc.reloadConfig();
    }
}
