#!/bin/bash
# ForkOS (GPL-3.0-or-later): prova degli aggiornamenti in un container ubuntu:26.04.
# Chiave e canale sono finti e creati qui: non si usa mai la chiave vera.
set -u
[ -f /.dockerenv ] || { echo "Solo in un container"; exit 1; }
REPO=$(cd "$(dirname "$0")/.." && pwd); R=/tmp/repo; A=/usr/libexec/forkos/forkos-aggiorna
export DEBIAN_FRONTEND=noninteractive PYTHONDONTWRITEBYTECODE=1
FAIL=0
ok() { echo "ok: $*"; }
no() { echo "::error::$*"; FAIL=1; }
is() { if grep -qF -- "$2" <<< "$3"; then ok "$1"; else no "$1: atteso «$2», trovato «$(tail -n 2 <<< "$3" | cut -c1-300)»"; [ ! -s /var/lib/forkos/aggiornamenti/ultimo.log ] || tail -n 6 /var/lib/forkos/aggiornamenti/ultimo.log | cut -c1-250 | sed 's/^/::warning::log: /'; fi; }
apt-get update -qq
apt-get install -y -qq --no-install-recommends python3 librsvg2-bin fontconfig fonts-inter apt-utils gnupg xz-utils base-files libnotify-bin >/tmp/apt.log 2>&1 \
    || { grep '^E:' /tmp/apt.log; exit 1; }

export GNUPGHOME=/tmp/gpg; mkdir -m 700 "$GNUPGHOME"
for n in buona falsa; do gpg --batch --quiet --passphrase '' --quick-gen-key "$n@prova.test" ed25519 sign 1d; done
key() { gpg --batch --with-colons --list-keys "$1@prova.test" | awk -F: '$1 == "fpr" { print $10; exit }'; }
cp -a "$REPO" "$R"; U=$R/builder/rootfs/usr/share/forkos/aggiornamenti
gpg --armor --export "$(key buona)" > "$U/chiave.asc"
sed -i 's|^URIs:.*|URIs: http://127.0.0.1:8099/|' "$U/forkos.sources"
export FORKOS_DEPENDS=python3
mkdir -p /tmp/debs /tmp/web
"$R/builder/tools/pacchetto.sh" "$R" /tmp/debs 9.0.0 uno || { no "pacchetto non creato"; exit 1; }
echo "file nuovo" > "$R/builder/rootfs/usr/share/forkos/nuovo.txt"; rm "$R/builder/rootfs/usr/bin/forkos-calcolatrice"
"$R/builder/tools/pacchetto.sh" "$R" /tmp/debs 9.0.1 due
# 9.0.2: pacchetto con un errore durante l'installazione
sed -i 's|^set -e$|set -e; if [ "$1" = configure ]; then exit 1; fi|' "$R/builder/pacchetto/postinst"
"$R/builder/tools/pacchetto.sh" "$R" /tmp/debs 9.0.2 rotta
echo "::warning::pacchetto: $(du -h /tmp/debs/forkos_9.0.0_all.deb | cut -f1), $(dpkg-deb -c /tmp/debs/forkos_9.0.0_all.deb | wc -l) voci"

# il PC di partenza: una vecchia ForkOS copiata a mano, più un file di un altro pacchetto
cp -a --no-preserve=ownership "$REPO/builder/rootfs/." /
L=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockScreen.qml
mkdir -p /tmp/altro/DEBIAN "/tmp/altro/$(dirname $L)" /tmp/altro/etc/xdg
printf 'Package: altro\nVersion: 1\nArchitecture: all\nMaintainer: x <x@x>\nDescription: prova\n' > /tmp/altro/DEBIAN/control
echo "originale KDE" > "/tmp/altro$L"; echo "originale KDE" > /tmp/altro/etc/xdg/kwinrc
dpkg-deb -b /tmp/altro /tmp/altro.deb >/dev/null; dpkg -i /tmp/altro.deb >/dev/null || no "pacchetto altro"
O=$(apt-get install -y /tmp/debs/forkos_9.0.0_all.deb 2>&1); is "passaggio da una vecchia ForkOS" "Setting up forkos (9.0.0)" "$O"
[ "$(dpkg-query -W -f='${db:Status-Status}' forkos)" = installed ] && ok "installato" || { no "stato di forkos: $(tail -n 5 <<< "$O" | tr '\n' ' ' | cut -c1-600)"; exit 1; }
is "schermata di blocco ForkOS" "ForkOS" "$(cat $L)"; is "originale di KDE da parte" "originale" "$(cat $L.plasma)$(cat /etc/xdg/kwinrc.forkos-orig)"
is "nome del sistema" "ForkOS 9.0.0" "$(cat /etc/os-release)"
sed -i 's/$/ v2/; s/^Version: 1 v2/Version: 2/; s/ v2$//' /tmp/altro/DEBIAN/control; dpkg-deb -b /tmp/altro /tmp/altro.deb >/dev/null; dpkg -i /tmp/altro.deb >/dev/null
is "un aggiornamento di KDE non rimette il suo file" "ForkOS" "$(cat $L)"
[ -z "$(dpkg -V forkos)" ] && ok "file integri" || no "file cambiati: $(dpkg -V forkos | head -3)"

useradd -m utente; mkdir /home/utente/Documenti; echo prezioso > /home/utente/Documenti/tesi.txt
runuser -u utente -- sh -c 'mkdir -p ~/.config; printf "[Style]\nAccent=#16A34A\n" > ~/.config/forkosrc'
H=$(find /home/utente -type f ! -path '*/.cache/*' -exec sha256sum {} + | sort | sha256sum)
u() { runuser -u utente -- env HOME=/home/utente "$A" "$@" 2>/tmp/u.err; }
(cd /tmp/web && exec python3 -m http.server 8099 --bind 127.0.0.1 >/tmp/web.log 2>&1) & W=$!; sleep 1
trap 'kill $W' EXIT
publish() { sleep 2; rm -f /tmp/web/*; for v in $1; do cp "/tmp/debs/forkos_${v}_all.deb" /tmp/web/; done; "$REPO/builder/tools/archivio.sh" /tmp/web "$(key "$2")" >/dev/null; }
mkfifo /tmp/aperto; exec 8<>/tmp/aperto           # ingresso sempre aperto, come dalle Impostazioni
root() { timeout 120 "$A" "$@" 2>&1 <&8; }

is "canale vuoto" "nessun aggiornamento pubblicato" "$(u controlla)"
publish "9.0.0" buona; is "già aggiornato" '"nuova": ""' "$(u controlla)"
is "niente da installare" "già aggiornato" "$(root installa)"
publish "9.0.0 9.0.1" falsa
is "firma falsa vista dall'utente" "firma del file non corrisponde" "$(u controlla)"
is "firma falsa rifiutata" "firma del file non corrisponde" "$(root installa)"
publish "9.0.0 9.0.1" buona
printf 'x' | dd of=/tmp/web/forkos_9.0.1_all.deb bs=1 seek=5000 conv=notrunc 2>/dev/null
is "file alterato rifiutato" "firma del file non corrisponde" "$(root installa)"
[ "$(dpkg-query -W -f='${Version}' forkos)" = 9.0.0 ] && ok "ancora alla 9.0.0" || no "versione cambiata"
publish "9.0.0 9.0.1" buona
S=$(u controlla); is "vede la 9.0.1" '"nuova": "9.0.1"' "$S"; is "novità" "Ripristino della versione" "$S"; echo "$S"
is "senza amministratore non si installa" "serve l'amministratore" "$(u installa; cat /tmp/u.err)"
O=$(echo annulla | "$A" installa 2>&1); is "annullato" '"annullato": true' "$O"
[ "$(dpkg-query -W -f='${Version}' forkos)" = 9.0.0 ] && ok "dopo annulla ancora 9.0.0" || no "installato dopo annulla"
O=$(root installa); is "aggiornato alla 9.0.1" '"ok": true, "versione": "9.0.1"' "$O"; echo "$O" | cut -c1-80 | tr '\n' ' '
is "nome nuovo" "ForkOS 9.0.1" "$(cat /etc/os-release)"
{ [ -f /usr/share/forkos/nuovo.txt ] && [ ! -e /usr/bin/forkos-calcolatrice ]; } && ok "file nuovi e tolti" || no "file nuovi/tolti sbagliati"
S=$(u stato); is "precedente salvata" '"precedente": "9.0.0"' "$S"; is "chiede il riavvio" '"riavvio": "9.0.1"' "$S"
kill $W; O=$(root ripristina); is "ripristino senza rete" '"ok": true, "versione": "9.0.0"' "$O"
{ [ ! -e /usr/share/forkos/nuovo.txt ] && [ -x /usr/bin/forkos-calcolatrice ]; } && ok "file di prima" || no "ripristino incompleto"
is "nome dopo il ripristino" "ForkOS 9.0.0" "$(cat /etc/os-release)"
is "blocco dopo il ripristino" "ForkOS" "$(cat $L)"
[ -z "$(dpkg -V forkos)" ] && ok "file integri dopo il ripristino" || no "file cambiati dopo il ripristino: $(dpkg -V forkos | head -3)"
is "rete assente" "Impossibile raggiungere" "$(u controlla)"
(cd /tmp/web && exec python3 -m http.server 8099 --bind 127.0.0.1 >/tmp/web.log 2>&1) & W=$!; sleep 1
publish "9.0.0 9.0.2" buona; is "versione rotta: torna indietro da sola" "ho rimesso ForkOS 9.0.0" "$(root installa)"
[ "$(dpkg-query -W -f='${db:Status-Status} ${Version}' forkos)" = "installed 9.0.0" ] && ok "sistema a posto dopo l'errore" || no "stato dopo l'errore: $(dpkg-query -W -f='${db:Status-Status} ${Version}' forkos)"
[ "$H" = "$(find /home/utente -type f ! -path '*/.cache/*' -exec sha256sum {} + | sort | sha256sum)" ] && ok "documenti e impostazioni intatti" || no "file dell'utente cambiati"
[ "$FAIL" = 0 ] && echo "::notice::Aggiornamenti: tutte le prove riuscite"
exit "$FAIL"
