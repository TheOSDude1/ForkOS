# ForkOS: le impostazioni predefinite di ForkOS hanno la precedenza su quelle
# di Kubuntu. Le scelte dell'utente (~/.config) restano comunque prioritarie.
case ":${XDG_CONFIG_DIRS:-}:" in
    *:/usr/share/forkos/xdg:*) ;;
    *) export XDG_CONFIG_DIRS="/usr/share/forkos/xdg:${XDG_CONFIG_DIRS:-/etc/xdg}" ;;
esac
