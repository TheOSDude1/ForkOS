#!/bin/bash
# ForkOS: scrive una o più schermate affiancate nelle annotazioni di GitHub
# (al massimo 10 per passaggio, 4096 caratteri l'una), leggibili senza accesso.
#   anteprima.sh CARTELLA NOME...
set -u
d=$1; shift
command -v convert >/dev/null || sudo apt-get install -y -qq imagemagick webp >/dev/null 2>&1
f=()
for n in "$@"; do if [ -s "$d/$n.png" ]; then f+=("$d/$n.png"); fi; done
[ "${#f[@]}" -gt 0 ] || { echo "::warning::nessuna schermata tra: $*"; exit 0; }
convert "${f[@]}" -append -resize 1000x /tmp/a.png
for q in 80 65 50 40 30 20 12 6; do
    convert /tmp/a.png -quality "$q" /tmp/a.webp
    if [ "$(stat -c %s /tmp/a.webp)" -le 29000 ]; then break; fi
done
base64 -w 3900 /tmp/a.webp | head -n 10 | awk -v n="$1" '{ printf "::notice title=%s-%02d::%s\n", n, NR, $0 }'
