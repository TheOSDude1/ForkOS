# ForkOS: le impostazioni predefinite di ForkOS hanno la precedenza su quelle
# di Kubuntu. Le scelte dell'utente (~/.config) restano comunque prioritarie.
case ":${XDG_CONFIG_DIRS:-}:" in
    *:/usr/share/forkos/xdg:*) ;;
    *) export XDG_CONFIG_DIRS="/usr/share/forkos/xdg:${XDG_CONFIG_DIRS:-/etc/xdg}" ;;
esac
# File di interfaccia ForkOS (per ora la barra in alto di Dolphin)
case ":${XDG_DATA_DIRS:-}:" in
    *:/usr/share/forkos/data:*) ;;
    *) export XDG_DATA_DIRS="/usr/share/forkos/data:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" ;;
esac
# App Flatpak (Firefox): le loro voci nel menu e nel dock stanno qui. Se
# XDG_DATA_DIRS era vuota, la riga sopra le avrebbe tolte e Firefox non partiva.
for d in "${XDG_DATA_HOME:-$HOME/.local/share}/flatpak/exports/share" /var/lib/flatpak/exports/share; do
    case ":${XDG_DATA_DIRS}:" in
        *:"$d":*) ;;
        *) export XDG_DATA_DIRS="${XDG_DATA_DIRS}:$d" ;;
    esac
done
