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
apt-get install -y -o Dpkg::Options::=--force-confold "${PKGS[@]}"

log "Controllo che nessun pacchetto Snap sia stato installato"
if dpkg -s snapd >/dev/null 2>&1; then echo "ERRORE: snapd installato" >&2; exit 1; fi

log "Flathub e Firefox (Flatpak ufficiale Mozilla, firma GPG verificata da flatpak)"
flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
if ! flatpak install --system -y --noninteractive flathub org.mozilla.firefox; then
    echo "::warning::Installazione Flatpak di Firefox non riuscita: la ISO sarà creata senza Firefox."
fi

log "File di configurazione ForkOS"
cp -a "$SRC/rootfs/." /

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
sed "s/@VERSION@/$VERSION/g" /usr/share/forkos/os-release > /usr/lib/os-release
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
for f in /usr/share/plymouth/themes/forkos/watermark.png /usr/share/plymouth/themes/forkos/throbber-0001.png \
         /usr/share/calamares/branding/forkos/branding.desc /usr/share/calamares/branding/forkos/welcome.png \
         /usr/share/wallpapers/ForkOS/contents/images/3840x2160.png \
         /usr/share/wallpapers/ForkOS/contents/images_dark/3840x2160.png \
         /usr/share/kwin/effects/forkos_spring/contents/code/main.js \
         /usr/share/plasma/desktoptheme/ForkOS/widgets/tasks.svg; do
    if [ ! -e "$f" ]; then echo "ERRORE: manca $f"; exit 1; fi
done
# Moduli QML usati da Fork Island
QML=/usr/lib/x86_64-linux-gnu/qt6/qml
if [ "$ARCH" = arm64 ]; then QML=/usr/lib/aarch64-linux-gnu/qt6/qml; fi
for m in org/kde/notification org/kde/ksysguard/sensors org/kde/plasma/private/mpris org/kde/plasma/plasma5support; do
    if [ -d "$QML/$m" ]; then echo "QML ok: $m"; else echo "::warning::Modulo QML mancante per Fork Island: $m"; fi
done
test -f /usr/share/plasma/plasmoids/org.forkos.island/contents/ui/main.qml
# Collegamenti dell'installer e simili che riportano ancora "Kubuntu"
mapfile -t KUBUNTU_FILES < <(grep -rl 'Kubuntu' /usr/share/applications /etc/skel 2>/dev/null || true)
for f in "${KUBUNTU_FILES[@]}"; do
    echo "Rinomino Kubuntu -> ForkOS in $f"
    sed -i 's/Kubuntu/ForkOS/g' "$f"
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

# Temi globali e schermate d'avvio: resta Brezza come base nascosta (blocco schermo, uscita)
for d in /usr/share/plasma/look-and-feel/*/; do
    d="${d%/}"
    case "$(basename "$d")" in
        org.forkos.desktop) ;;
        org.kde.breeze.desktop) hide_plasma_package "$d" ;;
        *) remove_theme "$d" ;;
    esac
done
# Stili di Plasma: "default" (Brezza) resta come base del tema ForkOS, nascosto
for d in /usr/share/plasma/desktoptheme/*/; do
    d="${d%/}"
    case "$(basename "$d")" in
        ForkOS) ;;
        default) hide_plasma_package "$d" ;;
        *) remove_theme "$d" ;;
    esac
done
# Colori
for f in /usr/share/color-schemes/*.colors; do
    case "$(basename "$f")" in
        ForkOS*) ;;
        *) echo "Tolgo: $f"; echo "path-exclude=$f" >> "$EXCL"; rm -f "$f" ;;
    esac
done
# Decorazioni delle finestre: solo ForkOS (Aurorae); via la decorazione Brezza
for d in /usr/share/aurorae/themes/*/; do
    d="${d%/}"
    case "$(basename "$d")" in ForkOS*) ;; *) remove_theme "$d" ;; esac
done
while IFS= read -r f; do
    echo "Tolgo: $f"; echo "path-exclude=$f" >> "$EXCL"; rm -f "$f"
done < <(find /usr/lib/*/qt6/plugins -path '*kdecoration*' -iname '*breeze*' 2>/dev/null)
# Animazione d'avvio (Plymouth): restano ForkOS e i temi di testo di emergenza
for d in /usr/share/plymouth/themes/*/; do
    d="${d%/}"
    case "$(basename "$d")" in
        forkos|details|text|ubuntu-text) ;;
        *) remove_theme "$d" ;;
    esac
done
drop_alternatives default.plymouth
update-alternatives --set default.plymouth /usr/share/plymouth/themes/forkos/forkos.plymouth
# Schermate di accesso (SDDM): resta solo quella usata da ForkOS
for d in /usr/share/sddm/themes/*/; do
    d="${d%/}"
    case "$(basename "$d")" in breeze) ;; *) remove_theme "$d" ;; esac
done
# Puntatori e icone: i temi di soli puntatori vengono tolti; i temi di icone che
# servono come riserva (Brezza, Adwaita) restano ma vengono nascosti.
for d in /usr/share/icons/*/; do
    d="${d%/}"
    n="$(basename "$d")"
    case "$n" in WhiteSur*|hicolor|default|locolor) continue ;; esac
    others="$(find "$d" -mindepth 1 -maxdepth 1 ! -name cursors ! -name index.theme ! -name cursor.theme ! -name icon-theme.cache -print -quit)"
    if [ -d "$d/cursors" ] && [ -z "$others" ]; then
        remove_theme "$d"
    elif [ -f "$d/index.theme" ]; then
        hide_icon_theme "$d"
    fi
done
drop_alternatives x-cursor-theme
update-alternatives --set x-cursor-theme /usr/share/icons/WhiteSur-cursors/index.theme || true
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
