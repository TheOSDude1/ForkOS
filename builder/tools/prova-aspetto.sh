#!/bin/bash
# ForkOS (GPL-3.0-or-later): prova del cambio chiaro/scuro, usata da chroot-setup.sh.
# Avvia un desktop senza schermo come utente "nobody" e cambia aspetto molte volte
# di fila: KWin, plasmashell e Dolphin devono restare gli stessi processi.
set -u

if [ "${1:-}" != dentro ]; then
    W=$(mktemp -d)
    install -m 0755 "$0" "$W/prova.sh"
    mkdir -m 0700 "$W/run"; mkdir -p "$W/.config"
    chown -R nobody "$W"
    timeout -k 5 240 runuser -u nobody -- env -i PATH="$PATH" LC_ALL=C.UTF-8 HOME="$W" XDG_RUNTIME_DIR="$W/run" \
        XDG_CONFIG_DIRS=/usr/share/forkos/xdg:/etc/xdg XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 \
        XDG_SESSION_TYPE=wayland LIBGL_ALWAYS_SOFTWARE=1 QT_LOGGING_RULES="kwin_*=true;js*=true;qml*=true" KWIN_COMPOSE=Q \
        dbus-run-session -- bash "$W/prova.sh" dentro
    rc=$?
    if [ "$rc" != 0 ]; then
        for f in kwin plasmashell dolphin; do
            [ -f "$W/$f.log" ] && tail -n 3 "$W/$f.log" | cut -c1-220 | sed "s/^/::warning::prova aspetto, $f: /"
        done
    fi
    rm -rf "$W"
    exit "$rc"
fi

cd "$HOME" || exit 1
declare -A PIDS
trap 'kill "${PIDS[@]}" 2>/dev/null' EXIT
alive() {
    for n in "${!PIDS[@]}"; do
        kill -0 "${PIDS[$n]}" 2>/dev/null || { echo "::warning::prova aspetto: $n si è chiuso ($1)"; return 1; }
    done
}

kwin_wayland --virtual --no-lockscreen --no-global-shortcuts --socket forkos-prova > kwin.log 2>&1 &
PIDS[kwin]=$!
for _ in $(seq 40); do [ -S "$XDG_RUNTIME_DIR/forkos-prova" ] && break; sleep 0.5; done
alive "all'avvio" || exit 1
export WAYLAND_DISPLAY=forkos-prova QT_QPA_PLATFORM=wayland
plasmashell --no-respawn > plasmashell.log 2>&1 &
PIDS[plasmashell]=$!
dolphin "$HOME" > dolphin.log 2>&1 &
PIDS[dolphin]=$!
sleep 12
alive "prima dei cambi" || exit 1

# uno dopo l'altro, poi tutti insieme come con tanti clic veloci
for m in light dark light dark light; do forkos-style "$m"; alive "cambio $m" || exit 1; done
W=()
for m in dark light dark light dark light; do forkos-style "$m" & W+=($!); sleep 0.1; done
wait "${W[@]}"
sleep 3
alive "cambi veloci" || exit 1
got="$(kreadconfig6 --file kdeglobals --group KDE --key widgetStyle) $(kreadconfig6 --file kdeglobals --group General --key ColorScheme)"
case "$got" in "kvantum ForkOSLight"|"kvantum-dark ForkOSLight") got=ok ;; esac
[ "$got" = ok ] || { echo "::warning::prova aspetto: alla fine risulta '$got'"; exit 1; }
echo "Cambio chiaro/scuro: 11 cambi di fila, KWin, plasmashell e Dolphin sempre aperti"

# Menu applicazioni con la barra di Windows: al centro dello schermo e staccato dalla barra
forkos-style windows
sleep 8
dbus-send --session --print-reply --dest=org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu >/dev/null 2>&1
sleep 4
cat > finestre.js <<'JS'
for (const w of workspace.windowList()) {
    const g = w.frameGeometry, o = w.output.geometry;
    if (w.resourceClass.indexOf("plasmashell") >= 0) print("PROVA " + [g.width, g.height, g.x + g.width / 2 - o.width / 2, o.height - g.y - g.height].map(Math.round).join(" "));
}
JS
dbus-send --session --print-reply --dest=org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "string:$HOME/finestre.js" string:prova >/dev/null 2>&1
dbus-send --session --print-reply --dest=org.kde.KWin /Scripting org.kde.kwin.Scripting.start >/dev/null 2>&1
sleep 2
grep -hoE 'PROVA [-0-9 ]+' kwin.log | sort -u > finestre.txt
# larghezza, altezza, distanza dal centro, distanza dal basso
if ! awk '$2 >= 600 && $2 < 800 && $3 >= 500 && $4 >= -3 && $4 <= 3 { ok = 1 } END { exit !ok }' finestre.txt; then
    echo "::warning::prova menu Windows: finestre trovate: $(tr '\n' ';' < finestre.txt) $(grep -h 'org.forkos.launcher' plasmashell.log | tail -n 2 | cut -c1-200)"
else
    echo "Menu applicazioni con la barra di Windows: centrato ($(tr '\n' ';' < finestre.txt))"
fi
exit 0
