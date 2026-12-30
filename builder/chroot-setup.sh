#!/bin/bash
# ForkOS — configurazione del sistema DENTRO il chroot.
# Viene eseguito da build.sh; non lanciarlo a mano sul tuo computer.
set -euo pipefail

ARCH="${1:?architettura mancante (amd64|arm64)}"
SRC=/tmp/forkos
export DEBIAN_FRONTEND=noninteractive
export LC_ALL=C.UTF-8

log() { printf '\n\033[1;36m[chroot] %s\033[0m\n' "$*"; }

log "Blocco avvio servizi e installazione del bootloader durante la build"
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d
chmod +x /usr/sbin/policy-rc.d
# Nel chroot grub-install/update-grub non devono toccare i dischi della macchina di build.
for f in /usr/sbin/grub-install /usr/sbin/update-grub; do
    dpkg-divert --local --rename --add "$f"
    ln -sf /bin/true "$f"
done

log "Repository ufficiali Ubuntu (firme verificate con ubuntu-archive-keyring)"
install -m 0644 "$SRC/rootfs/etc/apt/preferences.d/forkos-no-snap" /etc/apt/preferences.d/
apt-get update
apt-get -y full-upgrade

log "Installazione pacchetti ($ARCH)"
mapfile -t PKGS < <(sed -e 's/#.*//' -e 's/[[:space:]]//g' "$SRC/packages/common.list" "$SRC/packages/$ARCH.list" | grep -v '^$')
printf '  %s\n' "${PKGS[@]}"
if ! apt-get install -y -o Dpkg::Options::=--force-confold "${PKGS[@]}" 2>&1 | tee /tmp/forkos-apt.log; then
    # l'errore di apt nel riepilogo della build (leggibile anche senza accesso ai log)
    grep -E '^E:|Depends:|Conflicts:|Breaks:|not installable|Unable to|unmet' /tmp/forkos-apt.log | head -15 | sed 's/^/::error::apt: /'
    exit 100
fi

log "Pacchetti facoltativi"
mapfile -t OPT < <(sed -e 's/#.*//' -e 's/[[:space:]]//g' "$SRC/packages/optional.list" | grep -v '^$')
for pkg in "${OPT[@]}"; do
    if ! apt-get install -y -o Dpkg::Options::=--force-confold "$pkg" > /tmp/forkos-apt-opt.log 2>&1; then
        echo "::warning::Pacchetto non installato: $pkg"
        grep -E '^E:|Depends:|Conflicts:|Breaks:|not installable|Unable to|unmet' /tmp/forkos-apt-opt.log | head -8 | sed "s/^/::warning::$pkg: /"
    fi
done

log "Controllo che nessun pacchetto Snap sia stato installato"
if dpkg -s snapd >/dev/null 2>&1; then echo "ERRORE: snapd installato" >&2; exit 1; fi

log "Flathub e Firefox (Flatpak ufficiale Mozilla, firma GPG verificata da flatpak)"
flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
if ! flatpak install --system -y --noninteractive flathub org.mozilla.firefox; then
    echo "::warning::Installazione Flatpak di Firefox non riuscita: la ISO sarà creata senza Firefox."
fi
# catalogo delle app Flathub già nella ISO: il Centro software lo mostra anche senza rete
if ! flatpak update --appstream --system flathub; then
    echo "::warning::Catalogo Flathub non scaricato: il Centro software lo scaricherà al primo avvio."
fi

log "File di configurazione ForkOS"
cp -a --no-preserve=ownership "$SRC/rootfs/." /

log "Calamares: configurazione usata dall'installer"
for f in /etc/calamares/settings.conf /etc/calamares/modules/{bootloader,packages,initramfscfg,grubcfg,users,displaymanager}.conf; do
    if [ -f "$f" ]; then echo "--- $f"; cat "$f"; fi
done
grep -q 'shellprocess@forkos_logs' /etc/calamares/settings.conf || { echo "ERRORE: settings.conf di ForkOS non applicato"; exit 1; }
# Ogni istanza del modulo di copia (unpackfs*) deve leggere il nostro squashfs.
find /etc/calamares /usr/share/calamares -name 'unpackfs*.conf' 2>/dev/null | while read -r f; do
    echo "--- $f (originale)"; cat "$f"
    install -m 0644 "$SRC/rootfs/etc/calamares/modules/unpackfs.conf" "$f"
done
# Prima pagina dell'installer: niente tasto "Dona" (l'indirizzo è nella
# configurazione di Kubuntu e vince su donateUrl del nostro branding)
find /etc/calamares /usr/share/calamares -name 'welcome*.conf' 2>/dev/null | while read -r f; do
    sed -i -E '/^[[:space:]]*showDonateUrl[[:space:]]*:/d' "$f"
    printf '\nshowDonateUrl: false\n' >> "$f"
    if [ "$(grep -c 'showDonateUrl' <(grep -v '^[[:space:]]*#' "$f"))" != 1 ]; then echo "::warning::$f: tasto Dona da controllare"; fi
done
if ! grep -rqs '^showDonateUrl: false' /etc/calamares /usr/share/calamares; then echo "::warning::welcome.conf di Calamares non trovato: il tasto Dona può restare"; fi

# Partizione creata con "Cancella disco": si chiama fork_os, non kubuntu_2604
PCONF=/etc/calamares/modules/partition.conf
if [ -f "$PCONF" ]; then
    sed -i -E 's/^([[:space:]]*-[[:space:]]*name:[[:space:]]*)"?kubuntu_boot"?/\1"fork_boot"/; s/^([[:space:]]*-[[:space:]]*name:[[:space:]]*)"?kubuntu_[0-9]+"?/\1"fork_os"/' "$PCONF"
    grep -n 'name:' "$PCONF" || true
fi
if ! grep -qs '"fork_os"' "$PCONF" || grep -rqsi 'name:.*kubuntu' "$PCONF"; then echo "::warning::partition.conf: nome della partizione da controllare"; fi
# Installer scuro: Calamares parte con sudo, senza le impostazioni dell'utente
CLAUNCH=/usr/bin/calamares-launch-normal
if grep -qsE '^calamares ' "$CLAUNCH"; then
    sed -i 's|^calamares |XDG_CONFIG_DIRS=/usr/share/forkos/installer:/etc/xdg XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 calamares |' "$CLAUNCH"
    tail -n 2 "$CLAUNCH"
else
    echo "::warning::$CLAUNCH diverso dal previsto: l'installer può restare chiaro"
fi
# "Installa il sistema" (calamares-data) è un doppione di "Installa ForkOS": resta solo la seconda
mkdir -p /usr/local/share/applications
printf '[Desktop Entry]\nType=Application\nName=Calamares\nNoDisplay=true\nHidden=true\n' > /usr/local/share/applications/calamares.desktop
echo "Voci dell'installer e pacchetti che le contengono:"
dpkg -S '*calamares*.desktop' || true

log "Aspetto ForkOS (Fase 4)"
# Cursore WhiteSur anche per login e applicazioni X11
update-alternatives --install /usr/share/icons/default/index.theme x-cursor-theme \
    /usr/share/icons/WhiteSur-cursors/index.theme 90
update-alternatives --set x-cursor-theme /usr/share/icons/WhiteSur-cursors/index.theme
for f in /usr/share/aurorae/themes/ForkOS/decoration.svg /usr/share/aurorae/themes/ForkOS-Dark/decoration.svg \
         /usr/share/color-schemes/ForkOSLight.colors /usr/share/color-schemes/ForkOSDark.colors \
         /usr/share/plasma/look-and-feel/org.forkos.desktop/metadata.json /usr/bin/forkos-style \
         /usr/share/forkos/xdg/kdeglobals /etc/xdg/plasma-workspace/env/zz-forkos.sh \
         /usr/share/icons/WhiteSur/index.theme /usr/share/icons/WhiteSur-cursors/index.theme; do
    if [ ! -e "$f" ]; then echo "ERRORE: manca $f"; exit 1; fi
done
# (niente "fc-list | grep -q": con pipefail il SIGPIPE farebbe fallire il controllo)
inter_family="$(fc-match -f '%{family}' 'Inter')"
echo "Font Inter risolto da fontconfig come: $inter_family"
case "$inter_family" in
    *Inter*) ;;
    *) echo "ERRORE: font Inter non installato"; exit 1 ;;
esac
echo "Impostazioni Kubuntu che potrebbero prevalere (solo informativo):"
grep -rls 'LookAndFeelPackage\|ColorScheme\|kdecoration2' /etc/xdg /usr/share/kubuntu-default-settings 2>/dev/null || true
ls /etc/xdg/plasma-workspace/env/ 2>/dev/null || true

log "Nome ForkOS al posto di Kubuntu/Ubuntu"
VERSION="$(cat "$SRC/VERSION")"
# os-release è di base-files: lo deviamo così gli aggiornamenti non lo sovrascrivono.
# ID resta "ubuntu" perché driver e strumenti Ubuntu lo usano per riconoscere il sistema.
dpkg-divert --local --rename --add /usr/lib/os-release
BUILD="$(cat "$SRC/BUILD" 2>/dev/null || echo locale)"
sed -i "s/@VERSION@/$VERSION/g" /usr/share/calamares/branding/forkos/branding.desc
sed -e "s/@VERSION@/$VERSION/g" -e "s/@BUILD@/$BUILD/g" /usr/share/forkos/os-release > /usr/lib/os-release
ln -sf ../usr/lib/os-release /etc/os-release
sed -i "s/^DISTRIB_DESCRIPTION=.*/DISTRIB_DESCRIPTION=\"ForkOS $VERSION\"/" /etc/lsb-release
printf 'ForkOS %s \\n \\l\n\n' "$VERSION" > /etc/issue
printf 'ForkOS %s\n' "$VERSION" > /etc/issue.net
cat /usr/lib/os-release

log "Rimozione degli sfondi Kubuntu"
# Prima segniamo tutto come installato manualmente: togliendo un pacchetto
# non deve partire la rimozione automatica delle sue dipendenze.
mapfile -t AUTO_PKGS < <(apt-mark showauto)
if [ "${#AUTO_PKGS[@]}" -gt 0 ]; then apt-mark manual "${AUTO_PKGS[@]}" >/dev/null; fi
apt-get purge -y kubuntu-wallpapers

log "Rimozione del centro di benvenuto (si apriva all'avvio della sessione live)"
for pkg in plasma-welcome kubuntu-welcome; do
    status="$(dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null || true)"
    if [ "$status" = "install ok installed" ]; then
        apt-get purge -y "$pkg"
    fi
done
find /etc/xdg/autostart /usr/share/autostart -iname '*welcome*' -print -delete 2>/dev/null || true
gtk-update-icon-cache -f /usr/share/icons/hicolor >/dev/null 2>&1 || true
if [ -d /usr/share/wallpapers ]; then ls /usr/share/wallpapers; fi

log "App tolte da ForkOS"
# Richiesta dell'utente: al loro posto KeePassXC (password), KWrite (testo),
# VLC (video) e Firefox (PDF). KWallet resta: conserva le password Wi-Fi.
FORKOS_TOLTE="kwalletmanager remmina remmina-common remmina-plugin-rdp remmina-plugin-vnc remmina-plugin-secret
 remmina-plugin-kwallet vim vim-gtk3 kmines ksudoku kmahjongg kate haruna khelpcenter okular neochat
 kcalc kpat"
for pkg in $FORKOS_TOLTE; do
    status="$(dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null || true)"
    if [ "$status" = "install ok installed" ]; then
        apt-get purge -y "$pkg"
    fi
done
# non reinstallarle con gli aggiornamenti
{
    echo "# ForkOS: app tolte dall'utente"
    for pkg in $FORKOS_TOLTE; do
        printf 'Package: %s\nPin: release *\nPin-Priority: -1\n\n' "$pkg"
    done
} > /etc/apt/preferences.d/90-forkos-app-tolte
# voci rimaste nel menu da pacchetti condivisi (es. vim.desktop di vim-common)
mkdir -p /usr/local/share/applications
for d in vim.desktop gvim.desktop org.kde.kate.desktop org.kde.khelpcenter.desktop org.kde.kcalc.desktop org.kde.kpat.desktop; do
    if [ -f "/usr/share/applications/$d" ]; then
        printf '[Desktop Entry]\nType=Application\nName=%s\nNoDisplay=true\nHidden=true\n' "$d" > "/usr/local/share/applications/$d"
    fi
done
for pkg in $FORKOS_TOLTE; do
    status="$(dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null || true)"
    [ "$status" != "install ok installed" ] || echo "::warning::$pkg è ancora installato"
done

log "Nomi delle app: Konsole -> Terminale, KSystemLog -> SystemLog, KCharSelect -> CharSelect, Skanpage -> ScanPage"
# copia in /usr/local (ha la precedenza su /usr/share e non viene toccata dagli aggiornamenti)
forkos_rename_app() {
    src="/usr/share/applications/$1"
    if [ ! -f "$src" ]; then echo "::warning::$1 non trovato"; return; fi
    # cambia solo il nome principale (non quello delle azioni come "Nuova finestra")
    awk -v n="$2" '
        /^\[/ { main = ($0 == "[Desktop Entry]") }
        main && /^(Name|GenericName)(\[[^]]*\])?=/ { next }
        { print }
        $0 == "[Desktop Entry]" { print "Name=" n; print "GenericName=" n }
    ' "$src" > "/usr/local/share/applications/$1"
    grep -n '^Name=' "/usr/local/share/applications/$1"
}
forkos_rename_app org.kde.konsole.desktop Terminale
forkos_rename_app org.kde.ksystemlog.desktop SystemLog
forkos_rename_app org.kde.kcharselect.desktop CharSelect
forkos_rename_app org.kde.skanpage.desktop ScanPage
update-desktop-database /usr/local/share/applications 2>/dev/null || true

log "Avvio (Plymouth), installer e nomi ForkOS"
# Immagini del campo password: quelle standard del tema Ubuntu "spinner"
for f in entry bullet lock capslock keyboard keymap-render; do
    if [ -f "/usr/share/plymouth/themes/spinner/$f.png" ]; then
        cp "/usr/share/plymouth/themes/spinner/$f.png" /usr/share/plymouth/themes/forkos/
    fi
done
update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth \
    /usr/share/plymouth/themes/forkos/forkos.plymouth 300
update-alternatives --set default.plymouth /usr/share/plymouth/themes/forkos/forkos.plymouth
# Spegnimento e riavvio: stesso Plymouth con il tema della scritta. plymouthd
# sceglie il tema dalla riga del kernel: gliene passiamo una nostra.
for pair in poweroff:spegnimento reboot:riavvio; do
    unit="plymouth-${pair%%:*}.service"; theme="forkos-${pair#*:}"
    test -f "/usr/share/plymouth/themes/$theme/$theme.plymouth"
    exe=$(sed -n 's/^ExecStart=//p' "/usr/lib/systemd/system/$unit" | head -n1)
    case "$exe" in
        */plymouthd\ --mode=*)
            mkdir -p "/etc/systemd/system/$unit.d"
            printf '[Service]\nExecStart=\nExecStart=%s "--kernel-command-line=quiet splash plymouth.splash=%s"\n' \
                "$exe" "$theme" > "/etc/systemd/system/$unit.d/forkos.conf"
            cat "/etc/systemd/system/$unit.d/forkos.conf" ;;
        *) echo "::warning::$unit diverso dal previsto ($exe): allo spegnimento resta il logo" ;;
    esac
done
for f in /usr/share/plymouth/themes/forkos/watermark.png /usr/share/plasma/look-and-feel/org.forkos.desktop/contents/splash/images/sfondo.png /usr/share/plymouth/themes/forkos/throbber-0001.png \
         /usr/share/calamares/branding/forkos/branding.desc /usr/share/calamares/branding/forkos/welcome.png \
         /usr/share/wallpapers/ForkOS/contents/images/3840x2160.png \
         /usr/share/wallpapers/ForkOS/contents/images_dark/3840x2160.png \
         /usr/share/kwin/effects/forkos_spring/contents/code/main.js \
         /usr/share/plasma/desktoptheme/ForkOS/widgets/tasks.svg; do
    if [ ! -e "$f" ]; then echo "ERRORE: manca $f"; exit 1; fi
done
# Installer: barra dei passaggi e pulsanti in QML solo se Calamares ha il
# supporto QML (libcalamaresui collegata a Qt Quick); altrimenti "widget".
CALUI=$(ls /usr/lib/*/libcalamaresui.so* /usr/lib/libcalamaresui.so* 2>/dev/null | head -n1 || true)
if [ -n "$CALUI" ] && grep -q 'libQt[56]Quick' < <(ldd "$CALUI"); then
    echo "Calamares con QML: barra dei passaggi ForkOS"
else
    echo "::warning::Calamares senza QML ($CALUI): installer con la barra dei passaggi classica"
    sed -i 's/^sidebar: qml/sidebar: widget/; s/^navigation: qml/navigation: widget/' /usr/share/calamares/branding/forkos/branding.desc
fi
# Moduli QML usati da Fork Island
QML=/usr/lib/x86_64-linux-gnu/qt6/qml
if [ "$ARCH" = arm64 ]; then QML=/usr/lib/aarch64-linux-gnu/qt6/qml; fi
for m in org/kde/notification org/kde/ksysguard/sensors org/kde/plasma/private/mpris org/kde/plasma/plasma5support org/kde/coreaddons org/kde/notificationmanager QtQuick/Effects; do
    if [ -d "$QML/$m" ]; then echo "QML ok: $m"; else echo "::warning::Modulo QML mancante per Fork Island: $m"; fi
done
for w in org.forkos.island org.forkos.logomenu org.forkos.launcher org.forkos.quicksettings org.forkos.widgets org.forkos.barmenu; do
    test -f "/usr/share/plasma/plasmoids/$w/contents/ui/main.qml"
done
test -x /usr/libexec/forkos/forkos-apps
test -x /usr/libexec/forkos/forkos-qs
test -x /usr/libexec/forkos/forkos-meteo
test -x /usr/libexec/forkos/forkos-bar
test -x /usr/bin/forkos-calcolatrice
test -x /usr/bin/forkos-note
test -x /usr/bin/forkos-promemoria
test -x /usr/libexec/forkos/forkos-stato
test -f /usr/share/forkos/note/Main.qml
test -f /usr/share/forkos/promemoria/Main.qml
test -f /usr/share/plasma/plasmoids/org.forkos.barmenu/contents/ui/StatoView.qml
test -f /usr/share/plasma/plasmoids/org.forkos.barmenu/contents/ui/Popups.qml
# Modifica di widget, barra e dock sul desktop
test -x /usr/libexec/forkos/forkos-desktop && test -x /usr/bin/forkos-modifica
for f in Livello Finestra Modifica ModificaWidget ModificaBarra; do test -f "/usr/share/forkos/modifica/$f.qml"; done
for w in launcher logomenu widgets; do test -f "/usr/share/plasma/plasmoids/org.forkos.$w/contents/ui/EditHook.qml"; done
test -f /usr/share/plasma/plasmoids/org.forkos.island/contents/ui/HomeView.qml
test -f /usr/share/plasma/plasmoids/org.forkos.barmenu/contents/ui/BatteryIcon.qml
# il desktop del primo accesso è la somma dei file dello stile Mac
(cd /usr/share/forkos/layouts && cat common.js mac.js wallpaper.js widgets.js) \
    | cmp - /usr/share/plasma/look-and-feel/org.forkos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js
python3 -c "import PySide6.QtQuick" || echo "::warning::PySide6 (QtQuick) mancante: Calcolatrice, Note e Promemoria non partiranno"
python3 -c "import dbus, dbus.service; from dbus.mainloop.glib import DBusGMainLoop; from gi.repository import GLib" \
    || echo "::warning::python3-dbus/python3-gi mancanti: il pannello Stato non vedrà le app in background"
command -v kscreen-doctor >/dev/null || echo "::warning::kscreen-doctor mancante: la pagina Schermi non funzionerà"
command -v notify-send >/dev/null || echo "::warning::notify-send mancante: i Promemoria non avviseranno"
test -f /usr/share/plasma/look-and-feel/org.forkos.desktop/contents/logout/Logout.qml
echo "App trovate per il menu Applicazioni: $(LANG=it_IT.UTF-8 HOME=/root /usr/libexec/forkos/forkos-apps | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))')"
# Schermata di blocco ForkOS al posto di quella di Plasma (dopo lo standby,
# Meta+L). dpkg-divert: gli aggiornamenti di Plasma non la sovrascrivono.
LOCKQML=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockScreen.qml
if [ -f "$LOCKQML" ] && [ -f /usr/share/forkos/lockscreen/LockScreen.qml ]; then
    dpkg-divert --package forkos --rename --divert "$LOCKQML.plasma" --add "$LOCKQML"
    install -m 0644 /usr/share/forkos/lockscreen/LockScreen.qml "$LOCKQML"
    grep -q "Schermata di blocco ForkOS" "$LOCKQML"
else
    echo "::warning::Schermata di blocco di Plasma non trovata in $LOCKQML: resta quella di KDE"
fi
# opzioni della schermata di blocco preparate all'accesso e a ogni modifica
systemctl --global enable forkos-lockscreen-sync.service forkos-lockscreen-sync.path
# le stesse scelte per la schermata di accesso (SDDM), controllate dal sistema
test -x /usr/libexec/forkos/forkos-accesso
systemd-tmpfiles --create forkos-accesso.conf
test -k /var/lib/forkos/accesso
ln -sfn /var/lib/forkos/schermata/theme.conf.user /usr/share/sddm/themes/forkos/theme.conf.user
systemctl enable forkos-accesso.path forkos-accesso.service
# Prova completa: un utente finto sceglie layout e sfondo, e la vera schermata
# di accesso di SDDM (in modalità di prova) deve mostrarli
AC=$(mktemp -d)
mkdir -p "$AC/.config"
printf '[LockScreen]\nLayout=left\nWeight=bold\n' > "$AC/.config/forkosrc"
chown -R nobody "$AC"
runuser -u nobody -- env HOME="$AC" XDG_CONFIG_HOME="$AC/.config" XDG_DATA_HOME="$AC/data" /usr/libexec/forkos/forkos-lockscreen-sync
/usr/libexec/forkos/forkos-accesso
grep -qx 'forkosLayout=left' /usr/share/sddm/themes/forkos/theme.conf.user
grep -qx 'forkosWeight=bold' /usr/share/sddm/themes/forkos/theme.conf.user
test -s /var/lib/forkos/schermata/sfondo.jpg
GREETER=$(command -v sddm-greeter-qt6 || command -v sddm-greeter || true)
HOME=$AC XDG_RUNTIME_DIR=$AC QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1 QT_LOGGING_RULES="*.debug=true;qt.*=false" \
    timeout -k 5 15 "$GREETER" --test-mode --theme /usr/share/sddm/themes/forkos > "$AC/log" 2>&1 || true
if grep -q 'forkos-login: layout=left sfondo=/var/lib/forkos/schermata/sfondo.jpg' "$AC/log" && ! grep -qE 'Main\.qml:[0-9]+.*(Error|is not)|allback' "$AC/log"; then
    echo "Schermata di accesso: caricata con layout e sfondo scelti"
else
    grep -vE '^\s*$' "$AC/log" | tail -8 | sed 's/^/::warning::schermata di accesso: /'
    echo "::warning::La prova della schermata di accesso non è riuscita"
fi
rm -rf "$AC" /var/lib/forkos/accesso/* /var/lib/forkos/schermata/*

# Dolphin ForkOS: barra in alto, tasto destro, barra a sinistra
test -f /usr/share/forkos/data/kxmlgui5/dolphin/dolphinui.rc && test -f /usr/share/forkos/xdg/dolphinrc
test -f /etc/skel/.local/share/user-places.xbel
grep -q 'version="148"' /usr/share/forkos/data/kxmlgui5/dolphin/dolphinui.rc
dpkg-query -W -f='Dolphin ${Version}\n' dolphin || true

# "Questo computer": cartella con i dischi e lo spazio libero
test -x /usr/libexec/forkos/forkos-questo-computer
systemctl --global enable forkos-questo-computer.service
# KDE deve riconoscere i collegamenti ai dischi dal contenuto (non hanno estensione)
QC=$(mktemp -d)
echo "/dev/sda2 / ext4 rw 0 0" > "$QC/mounts"    # nel chroot il disco principale non è nell'elenco
HOME=$QC XDG_DATA_HOME=$QC XDG_CONFIG_HOME=$QC FORKOS_MOUNTS=$QC/mounts /usr/libexec/forkos/forkos-questo-computer
HOME=$QC python3 - "$QC/forkos/Questo computer" <<'PY'
import os, sys
from PySide6.QtCore import QMimeDatabase
names = [n for n in os.listdir(sys.argv[1]) if n != ".directory"]
kinds = [QMimeDatabase().mimeTypeForFile(os.path.join(sys.argv[1], n)).name() for n in names]
print("Questo computer:", list(zip(names, kinds)))
if not kinds or any(k != "application/x-desktop" for k in kinds):
    print("::warning::Questo computer: collegamenti ai dischi non riconosciuti:", kinds)
PY
rm -rf "$QC"

# Impostazioni ForkOS
test -x /usr/bin/forkos-impostazioni && test -f /usr/share/forkos/impostazioni/Main.qml
# Le pagine di KDE aperte dalle Impostazioni devono esistere (cambiano nome tra una versione e l'altra)
for k in $(grep -oE 'kde\("[^"]+"\)|"kcm": "[^"]+"' /usr/share/forkos/impostazioni/Main.qml /usr/bin/forkos-impostazioni | grep -oE 'kcm[A-Za-z0-9_-]+' | sort -u); do
    [ "$k" != kcm ] || continue
    if ! compgen -G "/usr/lib/*/qt6/plugins/plasma/kcms/*/$k.so" >/dev/null && ! compgen -G "/usr/lib/*/qt6/plugins/plasma/kcms/$k.so" >/dev/null \
        && [ ! -f "/usr/share/applications/$k.desktop" ]; then
        echo "::warning::Impostazioni: la pagina di KDE $k non esiste"
    fi
done
# Portachiavi (KWallet) aperto da solo con la password di login
test -x /usr/libexec/forkos/forkos-portachiavi
grep -H kwallet /etc/pam.d/sddm /etc/pam.d/sddm-autologin 2>/dev/null || echo "::warning::PAM di SDDM senza KWallet: lo apre forkos-portachiavi"
compgen -G '/usr/lib/*/security/pam_kwallet5.so' >/dev/null || echo "::warning::pam_kwallet5 assente: il portachiavi lo apre forkos-portachiavi"
# Terminale ForkOS e avviso sulla modalità RAID del disco
test -f /usr/share/konsole/ForkOS.profile && test -x /usr/libexec/forkos/forkos-avviso-raid
# Centro software ForkOS
python3 -c 'import gi; gi.require_version("Flatpak", "1.0"); from gi.repository import Flatpak; Flatpak.Transaction.new_for_installation' \
    || echo "::warning::Libreria Flatpak per Python mancante: il Centro software installerà senza percentuale"
test -x /usr/bin/forkos-software && test -f /usr/share/forkos/software/Main.qml
python3 -c 'import gi; gi.require_version("PackageKitGlib", "1.0"); from gi.repository import PackageKitGlib' \
    || echo "::warning::Libreria di PackageKit per Python mancante: il Centro software non potrà installare pacchetti Ubuntu."

ls /usr/lib/*/qt6/qml/org/kde/layershell/qmldir >/dev/null 2>&1 \
    || echo "::warning::Modulo QML di layer-shell-qt assente: la Fork Island si apre sotto la barra e non si chiude col clic sul desktop"

# Stile ForkOS per le app (Kvantum): pulsanti e caselle arrotondati, colore blu di serie
log "Tema Kvantum ForkOS"
/usr/libexec/forkos/forkos-kvantum /usr/share/Kvantum --accent "#2563EB" --radius 12 --transparency 20
# finestre trasparenti: barra del titolo al 20% (di serie) e sfocatura nelle app ForkOS
/usr/libexec/forkos/forkos-vetro /usr/share/aurorae/themes 20
grep -q 'id="mask-center"' /usr/share/aurorae/themes/ForkOS-Dark-T20/decoration.svg
python3 /usr/share/forkos/python/forkos_vetro.py || echo "::warning::Sfocatura non disponibile nelle app ForkOS (libKF6WindowSystem)"
python3 - <<'PY' || echo "::warning::Configurazione di fastfetch non valida"
import re, json
json.loads(re.sub(r"^\s*//.*$", "", open("/etc/xdg/fastfetch/config.jsonc").read(), flags=re.M))
PY
command -v fastfetch >/dev/null || echo "::warning::fastfetch non installato"
test -x /usr/libexec/forkos/forkos-firefox-stile && test -f /usr/share/forkos/firefox/userChrome.css
test -f /usr/share/forkos/impostazioni/BatteryIcon.qml
test -f /usr/share/Kvantum/ForkOS/ForkOS.svg && test -f /usr/share/Kvantum/ForkOSDark/ForkOSDark.kvconfig
if ! compgen -G '/usr/lib/*/qt6/plugins/styles/*kvantum*' >/dev/null; then
    echo "::warning::Stile Kvantum assente: le app restano con lo stile Breeze"
    sed -i 's/^widgetStyle=kvantum.*/widgetStyle=Breeze/' /usr/share/forkos/xdg/kdeglobals \
        /usr/share/plasma/look-and-feel/org.forkos.desktop/contents/defaults
fi

# Cambio chiaro/scuro: con un vero desktop (KWin senza schermo, plasmashell e
# Dolphin) tanti cambi di fila non devono chiudere né riavviare niente
bash "$SRC/tools/prova-aspetto.sh" || echo "::warning::La prova del cambio chiaro/scuro non è riuscita"

# Schermata di accesso ForkOS: anche se un altro file di SDDM sceglie un tema, vince ForkOS
# (nel registro della build: configurazione di SDDM e driver di input di Xorg)
for f in /usr/lib/sddm/sddm.conf.d/*.conf /etc/sddm.conf /etc/sddm.conf.d/*.conf; do
    [ -f "$f" ] && { echo "--- $f"; cat "$f"; }
done
if ! command -v kwin_wayland >/dev/null || ! compgen -G '/usr/lib/*/qt6/plugins/wayland-shell-integration/*layer*' >/dev/null; then
    echo "::warning::KWin o layer-shell-qt assenti: la schermata di accesso resta con le impostazioni di SDDM"
    sed -i -e '/^DisplayServer=/d' -e '/^GreeterEnvironment=/d' -e '/^CompositorCommand=/d' /etc/sddm.conf.d/zz-forkos.conf
fi
test -f /usr/share/sddm/themes/forkos/Main.qml
for f in /etc/sddm.conf /etc/sddm.conf.d/*.conf; do
    [ -f "$f" ] && [ "$(basename "$f")" != zz-forkos.conf ] && sed -i -e 's/^Current=.*/Current=forkos/' -e 's/^InputMethod=.*/InputMethod=/' -e '/^DisplayServer=/d' -e '/^CompositorCommand=/d' -e '/^GreeterEnvironment=/d' "$f"
done
# Collegamenti dell'installer e simili che riportano ancora "Kubuntu"
mapfile -t KUBUNTU_FILES < <(grep -rl 'Kubuntu' /usr/share/applications /etc/skel 2>/dev/null || true)
for f in "${KUBUNTU_FILES[@]}"; do
    echo "Rinomino Kubuntu -> ForkOS in $f"
    sed -i -e 's/Kubuntu 26\.04/ForkOS/g' -e 's/Kubuntu/ForkOS/g' "$f"
done

log "Rimozione dei temi non usati da ForkOS"
# I temi tolti vengono anche esclusi da dpkg, così gli aggiornamenti non li riportano.
EXCL=/etc/dpkg/dpkg.cfg.d/90-forkos-temi
echo "# ForkOS: temi KDE/Kubuntu non usati (non reinstallarli con gli aggiornamenti)" > "$EXCL"
remove_theme() {
    echo "Tolgo: $1"
    echo "path-exclude=$1/*" >> "$EXCL"
    rm -rf "$1"
}
# toglie da update-alternatives le voci che puntano a temi tolti
drop_alternatives() {
    local name="$1" path
    while IFS= read -r path; do
        if [ ! -e "$path" ]; then update-alternatives --remove "$name" "$path" || true; fi
    done < <(update-alternatives --list "$name" 2>/dev/null || true)
}
hide_plasma_package() {   # resta installato (serve come base) ma non compare nelle Impostazioni
    if [ -f "$1/metadata.json" ] && command -v python3 >/dev/null; then
        python3 - "$1/metadata.json" <<'PYEOF'
import json, sys
p = sys.argv[1]
d = json.load(open(p))
d.setdefault("KPlugin", {})["Hidden"] = True
json.dump(d, open(p, "w"), indent=4)
PYEOF
        echo "Nascosto: $1"
    fi
}
hide_icon_theme() {
    if ! grep -q '^Hidden=' "$1/index.theme"; then
        sed -i '0,/^\[Icon Theme\]/s//[Icon Theme]\nHidden=true/' "$1/index.theme"
    fi
    echo "Nascosto: $1"
}

# Solo temi con nomi noti: niente che serva alla schermata di accesso o a KWin.
# Temi globali e schermate d'avvio (Brezza resta: ForkOS ne usa blocco schermo e uscita)
for n in org.kde.breezedark.desktop org.kde.breezetwilight.desktop org.kubuntu.desktop org.kubuntu.dark.desktop; do
    if [ -d "/usr/share/plasma/look-and-feel/$n" ]; then remove_theme "/usr/share/plasma/look-and-feel/$n"; fi
done
# Stili di Plasma ("default"/Brezza resta: è la base dello stile ForkOS)
for n in breeze-dark breeze-light oxygen kubuntu kubuntu-dark; do
    if [ -d "/usr/share/plasma/desktoptheme/$n" ]; then remove_theme "/usr/share/plasma/desktoptheme/$n"; fi
done
# Colori: solo quelli ForkOS
for f in /usr/share/color-schemes/*.colors; do
    case "$(basename "$f")" in
        ForkOS*) ;;
        *) echo "Tolgo: $f"; echo "path-exclude=$f" >> "$EXCL"; rm -f "$f" ;;
    esac
done
# Decorazioni delle finestre (temi Aurorae): solo ForkOS.
# Il modulo della decorazione Brezza resta: KWin lo usa come riserva.
for d in /usr/share/aurorae/themes/*/; do
    d="${d%/}"
    case "$(basename "$d")" in ForkOS*) ;; *) remove_theme "$d" ;; esac
done
# Animazione d'avvio (Plymouth): restano ForkOS e i temi di testo di emergenza
for d in /usr/share/plymouth/themes/*/; do
    d="${d%/}"
    case "$(basename "$d")" in
        forkos|forkos-spegnimento|forkos-riavvio|details|text|ubuntu-text) ;;
        *) remove_theme "$d" ;;
    esac
done
drop_alternatives default.plymouth
update-alternatives --set default.plymouth /usr/share/plymouth/themes/forkos/forkos.plymouth
# Puntatori e icone: restano installati (servono come riserva al sistema e alla
# schermata di accesso) ma vengono nascosti dalle Impostazioni.
for d in /usr/share/icons/*/; do
    d="${d%/}"
    case "$(basename "$d")" in WhiteSur*|hicolor|default|locolor) continue ;; esac
    if [ -f "$d/index.theme" ]; then hide_icon_theme "$d"; fi
done
echo "Temi rimasti:"
ls /usr/share/plasma/look-and-feel /usr/share/plasma/desktoptheme /usr/share/color-schemes \
   /usr/share/aurorae/themes /usr/share/plymouth/themes /usr/share/sddm/themes /usr/share/icons

log "Avvio senza notifiche di arresti anomali"
# kaccess (tasti permanenti e simili) si chiude per errore nelle macchine virtuali
# a ogni accesso: non lo avviamo in automatico.
while IFS= read -r f; do
    if ! grep -q '^Hidden=true' "$f"; then echo "Hidden=true" >> "$f"; fi
    echo "Avvio automatico disattivato: $f"
done < <(grep -l 'kaccess' /etc/xdg/autostart/*.desktop 2>/dev/null || true)
# niente rapporti di errore rimasti dalla costruzione dell'immagine
rm -rf /var/crash/* /var/lib/systemd/coredump/* 2>/dev/null || true

log "Lingua, tastiera e fuso orario predefiniti (italiano)"
locale-gen it_IT.UTF-8 en_US.UTF-8
update-locale LANG=it_IT.UTF-8 LANGUAGE=it_IT:it
cat > /etc/default/keyboard <<'EOF'
XKBMODEL="pc105"
XKBLAYOUT="it"
XKBVARIANT=""
XKBOPTIONS=""
BACKSPACE="guess"
EOF
ln -sf /usr/share/zoneinfo/Europe/Rome /etc/localtime
echo "Europe/Rome" > /etc/timezone
echo "forkos" > /etc/hostname
printf '127.0.0.1\tlocalhost\n127.0.1.1\tforkos\n::1\tlocalhost ip6-localhost ip6-loopback\n' > /etc/hosts

log "Identificativo ForkOS"
cat > /etc/forkos-release <<EOF
FORKOS_VERSION="$(cat "$SRC/VERSION")"
FORKOS_ARCH="$ARCH"
FORKOS_BUILD="$(cat "$SRC/BUILD" 2>/dev/null || echo locale)"
FORKOS_BUILD_DATE="$(date -u +%Y-%m-%d)"
EOF

log "Ripristino grub-install/update-grub per il sistema installato"
for f in /usr/sbin/grub-install /usr/sbin/update-grub; do
    rm -f "$f"
    dpkg-divert --local --rename --remove "$f"
done
rm -f /usr/sbin/policy-rc.d

log "Initramfs con casper (avvio live)"
update-initramfs -u -k all
INITRD="$(find /boot -maxdepth 1 -name 'initrd.img-*' | sort -V | tail -n1)"
lsinitramfs "$INITRD" > /tmp/initrd-files.txt
if ! grep -q 'scripts/casper' /tmp/initrd-files.txt; then
    echo "ERRORE: casper non è presente in $INITRD" >&2
    exit 1
fi

log "Pulizia"
apt-get -y autoremove --purge
apt-get clean
rm -rf /var/lib/apt/lists/* /var/cache/apt/*.bin /tmp/* /var/tmp/*
: > /etc/machine-id
rm -f /var/lib/dbus/machine-id
rm -f /etc/ssh/ssh_host_* 2>/dev/null || true
log "Chroot completato"
