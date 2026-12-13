// ForkOS: spegne nell'area di notifica gli elementi di KDE che ForkOS già
// mostra a modo suo. Eseguito a ogni accesso e dopo un cambio di stile.
var forkosTrayHidden = ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume",
                        "org.kde.plasma.battery", "org.kde.plasma.bluetooth",
                        "org.kde.plasma.brightness", "org.kde.plasma.devicenotifier"];
// Spegne del tutto nell'area di notifica gli elementi di KDE che ForkOS
// sostituisce (non solo nascosti sotto la freccia): via da "extraItems",
// segnati in "knownItems" così Plasma non li riattiva da solo.
// Le notifiche di KDE restano attive (mostrano i fumetti a comparsa): solo nascoste.
var forkosTrayKeepHidden = ["org.kde.plasma.notifications"];
function forkosTrayClean(tc, ids) {
    function list(v) { return !v ? [] : (typeof v === "string" ? (v === "" ? [] : v.split(",")) : v); }
    tc.currentConfigGroup = ["General"];
    var extra = list(tc.readConfig("extraItems", [])).filter(function (x) { return ids.indexOf(x) < 0; });
    var known = list(tc.readConfig("knownItems", []));
    for (var k = 0; k < ids.length; k++) if (known.indexOf(ids[k]) < 0) known.push(ids[k]);
    tc.writeConfig("extraItems", extra);
    tc.writeConfig("knownItems", known);
    var hidden = list(tc.readConfig("hiddenItems", [])).filter(function (x) { return ids.indexOf(x) < 0; });
    for (var h = 0; h < forkosTrayKeepHidden.length; h++) if (hidden.indexOf(forkosTrayKeepHidden[h]) < 0) hidden.push(forkosTrayKeepHidden[h]);
    tc.writeConfig("hiddenItems", hidden);
    tc.writeConfig("shownItems", list(tc.readConfig("shownItems", [])).filter(function (x) { return ids.indexOf(x) < 0 && forkosTrayKeepHidden.indexOf(x) < 0; }));
    tc.reloadConfig();
}

var forkosPanels = panels();
for (var i = 0; i < forkosPanels.length; i++) {
    var ws = forkosPanels[i].widgets("org.kde.plasma.systemtray");
    for (var j = 0; j < ws.length; j++) {
        var trayId = ws[j].readConfig("SystrayContainmentId");
        var tc = trayId ? desktopById(trayId) : null;
        if (tc) forkosTrayClean(tc, forkosTrayHidden);
    }
}
