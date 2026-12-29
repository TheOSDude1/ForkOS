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
    timeout -k 5 150 runuser -u nobody -- env -i PATH="$PATH" LC_ALL=C.UTF-8 HOME="$W" XDG_RUNTIME_DIR="$W/run" \
        XDG_CONFIG_DIRS=/usr/share/forkos/xdg:/etc/xdg XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 \
        XDG_SESSION_TYPE=wayland LIBGL_ALWAYS_SOFTWARE=1 KWIN_COMPOSE=Q \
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
[ "$got" = "kvantum ForkOSLight" ] || { echo "::warning::prova aspetto: alla fine risulta '$got'"; exit 1; }
echo "Cambio chiaro/scuro: 11 cambi di fila, KWin, plasmashell e Dolphin sempre aperti"
