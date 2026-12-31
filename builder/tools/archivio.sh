#!/bin/bash
# ForkOS (GPL-3.0-or-later): elenco firmato degli aggiornamenti.
#   archivio.sh CARTELLA IMPRONTA_CHIAVE     (la chiave è già in GNUPGHOME)
# Nella cartella ci sono i file forkos_*.deb; crea Packages e InRelease.
set -euo pipefail
cd "$1"
apt-ftparchive packages . > Packages
gzip -9nkf Packages
rm -f Release InRelease
apt-ftparchive -o APT::FTPArchive::Release::Origin=ForkOS -o APT::FTPArchive::Release::Label=ForkOS \
    -o APT::FTPArchive::Release::Suite=stable release . > /tmp/Release.$$
# scade dopo un anno: un elenco vecchio non può essere riproposto per sempre
{ cat /tmp/Release.$$; } | sed "s/^Date: .*/&\nValid-Until: $(LC_ALL=C date -u -d '+365 days' '+%a, %d %b %Y %H:%M:%S UTC')/" > Release
rm -f /tmp/Release.$$
gpg --batch --yes --local-user "$2" --clearsign --digest-algo SHA512 -o InRelease Release
rm -f Release
