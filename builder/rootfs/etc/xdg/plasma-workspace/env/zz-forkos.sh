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
# La schermata di blocco ForkOS legge le sue opzioni da ~/.config/forkosrc
export QML_XHR_ALLOW_FILE_READ=1
