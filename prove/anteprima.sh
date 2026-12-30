#!/bin/bash
# ForkOS: scrive una o più schermate affiancate nelle annotazioni di GitHub
# (al massimo 10 per passaggio, 4096 caratteri l'una), leggibili senza accesso.
#   anteprima.sh CARTELLA NOME...
set -u
d=$1; shift
command -v cwebp >/dev/null && command -v convert >/dev/null || { sudo apt-get update -qq; sudo apt-get install -y -qq imagemagick webp; } >/dev/null 2>&1
f=()
for n in "$@"; do if [ -s "$d/$n.png" ]; then f+=("$d/$n.png"); fi; done
[ "${#f[@]}" -gt 0 ] || { echo "::warning::nessuna schermata tra: $*"; exit 0; }
convert "${f[@]}" -background black -alpha remove -alpha off -append -resize 1100x /tmp/a.png
cwebp -quiet -noalpha -size 28500 -pass 6 -m 6 /tmp/a.png -o /tmp/a.webp || { echo "::warning::conversione non riuscita: $*"; exit 0; }
base64 -w 3900 /tmp/a.webp | head -n 10 | awk -v n="$1" '{ printf "::notice title=%s-%02d::%s\n", n, NR, $0 }'
