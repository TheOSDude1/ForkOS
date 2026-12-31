#!/bin/bash
# ForkOS (GPL-3.0-or-later): crea il pacchetto "forkos" con tutte le parti di
# ForkOS (aspetto, app, barra, schermate). Lo usano la ISO e gli aggiornamenti.
#   pacchetto.sh REPO CARTELLA_DESTINAZIONE [VERSIONE] [BUILD]
# Servono: dpkg-dev o dpkg, python3, librsvg2-bin, fontconfig, fonts-inter.
set -euo pipefail
REPO=$(cd "$1" && pwd); mkdir -p "$2"; OUT=$(cd "$2" && pwd)
VERSION=${3:-$(tr -d '[:space:]' < "$REPO/VERSION")}; BUILD=${4:-locale}
case "$VERSION" in ''|*[!0-9.]*) echo "ERRORE: versione non valida: $VERSION" >&2; exit 1 ;; esac
S=$(mktemp -d); trap 'rm -rf "$S"' EXIT

cp -a "$REPO/builder/rootfs/." "$S/"
python3 "$REPO/builder/tools/render-assets.py" "$REPO" "$S" >/dev/null
mkdir -p "$S/usr/share/forkos/logos" "$S/usr/share/icons/hicolor/scalable/apps"
cp "$REPO"/branding/logos/*.svg "$S/usr/share/forkos/logos/"
cp "$REPO/branding/logos/forkos-icon-dark.svg" "$S/usr/share/icons/hicolor/scalable/apps/forkos.svg"
# Installer e sessione live: solo nella ISO, non sul PC installato
rm -rf "$S/etc/calamares" "$S/etc/casper.conf" "$S/usr/share/calamares" "$S/usr/share/forkos/installer" \
       "$S/usr/libexec/forkos/save-installer-log"
# Schermata di blocco al posto di quella di Plasma (vedi preinst: dpkg-divert)
LOCK=usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen
mkdir -p "$S/$LOCK"; cp "$S/usr/share/forkos/lockscreen/LockScreen.qml" "$S/$LOCK/LockScreen.qml"
# Canale degli aggiornamenti: attivo solo se nel progetto c'è la chiave pubblica
U="$S/usr/share/forkos/aggiornamenti"
if [ ! -s "$U/chiave.asc" ]; then rm -f "$U/forkos.sources"; echo "::warning::manca chiave.asc: aggiornamenti di ForkOS non attivi"; fi
find "$S" \( -name .DS_Store -o -name __pycache__ \) -prune -exec rm -rf {} +
find "$S" -type d -exec chmod 755 {} +
find "$S" -type f -exec chmod u+rw,go+r,go-w {} +

mkdir "$S/DEBIAN"
(cd "$S" && find . -path ./DEBIAN -prune -o \( -type f -o -type l \) -print | sed 's|^\.||' | LC_ALL=C sort) > "$S/files.tmp"
# l'elenco dei file va dentro preinst: serve prima che dpkg apra il pacchetto
{ sed '/^@FILE@$/,$d' "$REPO/builder/pacchetto/preinst"; cat "$S/files.tmp"; sed '1,/^@FILE@$/d' "$REPO/builder/pacchetto/preinst"; } > "$S/DEBIAN/preinst"
rm "$S/files.tmp"
for f in postinst postrm; do sed "s/@BUILD@/$BUILD/g" "$REPO/builder/pacchetto/$f" > "$S/DEBIAN/$f"; done
chmod 755 "$S"/DEBIAN/*
(cd "$S" && find . -path ./DEBIAN -prune -o -type f -print0 | LC_ALL=C sort -z | xargs -0 md5sum | sed 's|  \./|  |') > "$S/DEBIAN/md5sums"
chmod 644 "$S/DEBIAN/md5sums"
# le novità stanno nel README, nel commento "novita:" (una per riga)
NEWS=$(sed -n '/^<!-- novita:/,/^-->/p' "$REPO/README.md" | sed -e '1d' -e '$d' -e '/^[[:space:]]*$/d' | tr '\n' '|' | sed 's/|$//')
[ -n "$NEWS" ] || { echo "README.md: manca il commento con le novità" >&2; exit 1; }
cat > "$S/DEBIAN/control" <<EOF
Package: forkos
Version: $VERSION
Architecture: all
Maintainer: TheOSDude1 <367453353+TheOSDude1@users.noreply.github.com>
Section: kde
Priority: optional
Protected: yes
Installed-Size: $(du -sk --exclude=DEBIAN "$S" | cut -f1)
Depends: ${FORKOS_DEPENDS:-python3, python3-dbus, python3-pyside6.qtquick, qt6-style-kvantum, kwin-wayland, sddm, plymouth, pkexec, libnotify-bin}
Homepage: https://github.com/TheOSDude1/ForkOS
Forkos-Novita: $NEWS
Description: ForkOS: aspetto, app e schermate
 Tutte le parti di ForkOS sopra Ubuntu e KDE Plasma.
EOF
dpkg-deb --root-owner-group -Zxz --build "$S" "$OUT/forkos_${VERSION}_all.deb"
