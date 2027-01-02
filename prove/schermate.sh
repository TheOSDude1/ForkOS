#!/bin/bash
# ForkOS (GPL-3.0-or-later): schermate di prova in un vero KDE senza schermo.
# Usato solo da .github/workflows/prove.yml, dentro un container ubuntu:26.04.
#   schermate.sh CARTELLA_RISULTATI
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"

if [ "${1:-}" != dentro ]; then
    [ -f /.dockerenv ] || { echo "Solo in un container"; exit 1; }
    OUT=$1; mkdir -p "$OUT"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq --no-install-recommends kactivitymanagerd plasma-desktop plasma-workspace kwin-wayland dolphin kde-spectacle \
        qt6-style-kvantum kwin-style-aurorae calamares calamares-settings-kubuntu fonts-inter dbus-x11 python3-pyside6.qtquick python3-pyside6.qtqml python3-pyside6.qtgui qml6-module-qtquick-controls qml6-module-qtquick-layouts qml6-module-qtquick-window qml6-module-org-kde-layershell python3-pyside6.qtwidgets \
        qml6-module-qtquick-effects librsvg2-bin imagemagick libgl1-mesa-dri mesa-utils fastfetch layer-shell-qt \
        breeze-icon-theme plasma-workspace-wallpapers qml6-module-org-kde-plasma-plasma5support qml6-module-org-kde-notifications qml6-module-org-kde-ksysguard fontconfig git kde-cli-tools kde-config-gtk-style > /tmp/apt.log 2>&1 \
        || { grep '^E:' /tmp/apt.log | sed 's/^/::error::apt: /'; exit 1; }
    # componenti consigliati: senza, plasmashell parte ma non mostra barra e dock
    apt-get install -y -qq plasma-desktop plasma-workspace kactivitymanagerd libqt6sql6-sqlite breeze kio-extras plasma-nm- plasma-discover- >> /tmp/apt.log 2>&1 || echo "::warning::apt: $(grep '^E:' /tmp/apt.log | head -2 | tr '\n' ' ')"
    cp -a --no-preserve=ownership "$REPO/builder/rootfs/." /
    # l'effetto dei menu racconta che cosa anima
    sed -i 's/^        if (kind === "" || !effect.grab(window, Effect.WindowAddedGrabRole)) return;/        print("FORKOS nuova", kind, window.caption, window.windowClass, window.width, window.height, window.popupWindow, window.tooltip, effect.isGrabbed(window, Effect.WindowAddedGrabRole));\n&/' \
        /usr/share/kwin/effects/forkos_spring/contents/code/main.js
    python3 "$REPO/builder/tools/render-assets.py" "$REPO" / > /dev/null
    sed -i 's/@VERSION@/prova/g' /usr/share/calamares/branding/forkos/branding.desc
    sed -e 's/@VERSION@/9.9.9/' /usr/share/forkos/os-release > /usr/lib/os-release
    /usr/libexec/forkos/forkos-kvantum /usr/share/Kvantum --transparency 20
    /usr/libexec/forkos/forkos-vetro /usr/share/aurorae/themes 20
    # le stesse righe di chroot-setup.sh per l'installer
    sed -n '/^# Partizione creata con/,/^dpkg -S/p' "$REPO/builder/chroot-setup.sh" > /tmp/installer.sh
    bash -e /tmp/installer.sh
    # installer: una sequenza finta che resta ferma sulla barra di avanzamento
    C=/tmp/calprova; mkdir -p "$C/modules"; cp -a /etc/calamares/. "$C/"
    mkdir -p "$C/branding" "$C/qml"; cp -a /usr/share/calamares/qml/. "$C/qml/" 2>/dev/null; cp -a /usr/share/calamares/branding/forkos "$C/branding/"
    printf 'dontChroot: true\ntimeout: 200\nscript:\n  - "sleep 1"\n' > "$C/modules/breve.conf"
    printf 'dontChroot: true\ntimeout: 200\nscript:\n  - "sleep 150"\n' > "$C/modules/lungo.conf"
    cat > "$C/settings.conf" <<'EOF'
---
modules-search: [ local ]
instances:
- { id: breve, module: shellprocess, config: breve.conf }
- { id: lungo, module: shellprocess, config: lungo.conf }
sequence:
- exec: [ shellprocess@breve, shellprocess@lungo ]
- show: [ welcome, locale, keyboard, users, summary, finished ]
branding: forkos
prompt-install: false
dont-chroot: true
oem-setup: false
disable-cancel: false
disable-cancel-during-exec: false
EOF
    W=/tmp/casa; mkdir -p "$W/run" "$W/.config" "$W/Documenti" "$W/Immagini" "$W/Musica"; touch "$W/appunti.txt" "$W/lista.md"
    chmod 700 "$W/run"; install -m 0755 "$0" "$W/prova.sh"; install -m 0755 "$REPO/prove/tocco.py" "$W/tocco.py"; cp /usr/share/plasma/plasmoids/org.forkos.launcher/contents/ui/DockZoom.qml "$W/"; chmod a+w /usr/share/plasma/plasmoids/org.forkos.launcher/contents/ui/DockZoom.qml
    if [ -e /dev/dri ]; then ls -l /dev/dri; chmod -R a+rw /dev/dri; else echo "::warning::niente /dev/dri: KWin senza OpenGL"; fi
    useradd -d "$W" prova; chown -R prova "$W"
    fastfetch -c /etc/xdg/fastfetch/config.jsonc --pipe > "$OUT/fastfetch.txt" 2>&1; XDG_CONFIG_DIRS=/etc/xdg:/usr/share/kubuntu fastfetch -c /etc/xdg/fastfetch/config.jsonc --pipe 2>&1 | grep -i 'sistema\|build' | sed 's/^/::warning::fastfetch: /'
    grep 'name:' /etc/calamares/modules/partition.conf | sed 's/^/::warning::partizioni: /'
    dpkg -S '*calamares*.desktop' | sed 's/^/::warning::voce installer: /'
    # Calamares gira come amministratore: serve lo stesso schermo dell'utente
    timeout -k 5 420 runuser -u prova -- env -i PATH="$PATH" LC_ALL=C.UTF-8 LANG=it_IT.UTF-8 HOME="$W" XDG_RUNTIME_DIR="$W/run" \
        XDG_CONFIG_DIRS=/usr/share/forkos/xdg:/etc/xdg XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 \
        XDG_SESSION_TYPE=wayland LIBGL_ALWAYS_SOFTWARE=1 KWIN_EFFECTS_FORCE_ANIMATIONS=1 KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 \
        dbus-run-session -- bash "$W/prova.sh" dentro
    cp "$W"/*.png "$W"/*.log "$OUT/" 2>/dev/null
    for f in kwin calamares; do [ -f "$W/$f.log" ] && grep -iE 'opengl|error|fail|warn' "$W/$f.log" | head -4 | cut -c1-200 | sed "s/^/::warning::$f: /"; done
    exit 0
fi

cd "$HOME" || exit 1
export QT_LOGGING_RULES="kwin_scripting.debug=true;js.debug=true"
kwin_wayland --virtual --width 1280 --height 800 --no-lockscreen --socket fk > kwin.log 2>&1 &
for _ in $(seq 40); do [ -S "$XDG_RUNTIME_DIR/fk" ] && break; sleep 0.5; done
unset QT_LOGGING_RULES
export WAYLAND_DISPLAY=fk QT_QPA_PLATFORM=wayland
dbus-send --session --print-reply --dest=org.kde.KWin /KWin org.kde.KWin.supportInformation 2>/dev/null | grep -E 'Compositing Type|OpenGL renderer|^blur|blendchanges' | head -5 | sed 's/^/::warning::kwin: /'
shot() { timeout 25 spectacle -b -n -f -o "$HOME/$1.png" >/dev/null 2>&1; [ -s "$HOME/$1.png" ] || echo "::warning::schermata $1 non riuscita"; }
kjs() { # esegue uno script di KWin
    printf '%s\n' "$1" > k.js
    n="k$RANDOM"
    dbus-send --session --print-reply --dest=org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "string:$HOME/k.js" "string:$n" >/dev/null 2>&1
    dbus-send --session --print-reply --dest=org.kde.KWin /Scripting org.kde.kwin.Scripting.start >/dev/null 2>&1; sleep 1
}
for a in /usr/lib/*/libexec/kactivitymanagerd /usr/libexec/kactivitymanagerd; do [ -x "$a" ] && { "$a" > attivita.log 2>&1 & break; }; done
sleep 3; pgrep -c kactivitymanag | sed 's/^/::warning::attività attive: /'; tail -n 2 attivita.log | cut -c1-200 | sed 's/^/::warning::attività: /'
plasmashell --no-respawn > plasmashell.log 2>&1 &
sleep 20
dolphin "$HOME" > dolphin.log 2>&1 &
cat > menu.py <<'PY'
import sys
from PySide6.QtWidgets import QApplication, QWidget, QMenu, QPushButton, QLineEdit, QComboBox, QVBoxLayout, QListWidget
from PySide6.QtCore import QTimer, QPoint
from PySide6.QtGui import QIcon
a = QApplication(sys.argv)
w = QWidget(); w.setWindowTitle("Prova menu"); w.resize(420, 380); l = QVBoxLayout(w)
c = QComboBox(); c.addItems(["1920 × 1080", "1280 × 720"]); li = QListWidget(); li.addItems(["Uno", "Due", "Tre"])
for x in (QPushButton("Pulsante"), QLineEdit("Casella"), c, li): l.addWidget(x)
w.show(); m = QMenu(w)
for t, i in (("Apri", "document-open"), ("Taglia", "edit-cut"), ("Copia", "edit-copy"), ("Rinomina…", "edit-rename"), ("Sposta nel cestino", "user-trash"), ("Proprietà", "document-properties")):
    m.addAction(QIcon.fromTheme(i), t)
QTimer.singleShot(9000, lambda: m.popup(w.mapToGlobal(QPoint(120, 90))))
sys.exit(a.exec())
PY
python3 menu.py > menu.log 2>&1 &
sleep 6
kjs 'for (const w of workspace.windowList()) { if (w.resourceClass.indexOf("dolphin") >= 0) w.frameGeometry = {x: 40, y: 60, width: 640, height: 460}; else if (w.caption.indexOf("Prova menu") >= 0 && w.normalWindow) w.frameGeometry = {x: 760, y: 60, width: 420, height: 380}; }'
sleep 5; shot 1-scuro
pkill -f menu.py
t() { python3 tocco.py "$@" || echo "::warning::tocco: $*"; }
tail -n 4 plasmashell.log | cut -c1-200 | sed 's/^/::warning::plasmashell: /'; pgrep -c plasmashell | sed 's/^/::warning::plasmashell attivi: /'
# --- dock con e senza ingrandimento: il mouse entra, esce di colpo, rientra, esce piano
Z=/usr/share/plasma/plasmoids/org.forkos.launcher/contents/ui/DockZoom.qml
giro() {
    t muovi 826 700 muovi 826 755; sleep 1.5; shot "f$1-1"
    t muovi 640 560; sleep 1.5; shot "f$1-2"
    t muovi 826 755; sleep 1.2
    t muovi 826 748 muovi 826 740 muovi 826 733 muovi 826 726 muovi 826 718 muovi 826 705 muovi 826 680 muovi 800 620 muovi 700 560; sleep 1.5; shot "f$1-3"
}
giro con
printf 'import QtQuick\nItem { property Item button }\n' > "$Z"
kquitapp6 plasmashell >/dev/null 2>&1; sleep 2; pkill plasmashell; sleep 1
plasmashell --no-respawn > plasmashell2.log 2>&1 &
sleep 15; giro senza
cp DockZoom.qml "$Z"; kquitapp6 plasmashell >/dev/null 2>&1; sleep 2; pkill plasmashell; sleep 1
plasmashell --no-respawn > plasmashell.log 2>&1 &
sleep 15
convert fcon-1.png fcon-2.png fcon-3.png fsenza-1.png fsenza-2.png fsenza-3.png -crop 700x230+400+570 +repage -append f-dock.png
# --- dock: ingrandimento, e il clic apre ancora le app
t muovi 820 700 muovi 826 755; sleep 1.5; shot a-dock
n0=$(pgrep -fc 'forkos-impostazioni|forkos-software|konsole|firefox|vlc')
t muovi 640 300; sleep 1; shot a2-dock-uscito
t clic 800 762; sleep 5
echo "::warning::dock: programmi prima $n0, dopo il clic $(pgrep -fc 'forkos-impostazioni|forkos-software|konsole|firefox|vlc')"
t muovi 640 300; sleep 1; shot a3-dock-dopo-clic
pkill -f forkos-impostazioni; pkill -f forkos-software
# --- ricerca veloce: Meta+Spazio, "sch", poi Esc
dbus-send --session --print-reply --dest=org.kde.kglobalaccel /component/org_forkos_cerca_desktop org.kde.kglobalaccel.Component.shortcutNames 2>&1 | tail -3 | tr '\n' ' ' | sed 's/^/::warning::scorciatoia: /'; echo
pgrep -af 'forkos-cerca' | sed 's/^/::warning::in attesa: /'
t tasti 125+57 pausa 1.2 tasti 31 tasti 46 tasti 35; sleep 1.5; shot b-ricerca
t tasti 1; sleep 1; shot b2-ricerca-chiusa
# --- menu ForkOS staccato dalla barra
t clic 22 12; sleep 1.5; shot c-menu-forkos
t tasti 1; t clic 1000 500; sleep 1
# --- menu del desktop, con animazioni 8 volte più lente per vederle a metà
t destro 1000 400; sleep 1.5; shot d-menu-desktop; t tasti 1; sleep 1
kwriteconfig6 --notify --file kdeglobals --group KDE --key AnimationDurationFactor 40
dbus-send --session --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure; sleep 2
for e in forkos_spring fadingpopups slidingpopups; do dbus-send --session --print-reply=literal --dest=org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded "string:$e" | sed "s/^/::warning::effetto $e: /"; done
t destro 1000 400; shot d2-menu-a-meta; sleep 14; t tasti 1; shot d3-menu-chiude
kwriteconfig6 --notify --file kdeglobals --group KDE --key AnimationDurationFactor 1
dbus-send --session --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure; sleep 5
# --- app ForkOS: clic fuori dalla ricerca
forkos-impostazioni aspetto > app.log 2>&1 &
sleep 5
kjs 'for (const w of workspace.windowList()) if (w.caption.indexOf("Impostazioni") >= 0) { w.frameGeometry = {x: 200, y: 60, width: 980, height: 640}; workspace.activeWindow = w; }'
t clic 330 125; sleep 1; shot e-cerca-attiva; t clic 800 640; sleep 1; shot e2-cerca-lasciata
pkill -f forkos-impostazioni
forkos-style light; sleep 1; shot 3-chiaro
grep -hE 'forkos|TypeError|ReferenceError' plasmashell.log app.log | grep -v 'isola aperta' | head -24 | cut -c1-220 | sed 's/^/::warning::registro: /'
grep -E 'FORKOS' kwin.log | grep -v dolphin | tail -n 9 | cut -c1-200 | sed 's/^/::warning::effetto: /'
grep -iE 'forkos_spring|TypeError|ReferenceError|script' kwin.log | sort -u | head -6 | cut -c1-220 | sed 's/^/::warning::kwin: /'
pkill dolphin; sleep 1
XDG_CONFIG_DIRS=/usr/share/forkos/installer:/etc/xdg calamares -D8 -c /tmp/calprova > calamares.log 2>&1 &
sleep 14; shot 5-installazione
exit 0
