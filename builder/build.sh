#!/bin/bash
# ForkOS — costruisce la ISO live/installabile.
# Pensato per girare in GitHub Actions dentro un container ubuntu:26.04 privilegiato:
#   docker run --rm --privileged -v "$PWD:/work" -w /work ubuntu:26.04 bash builder/build.sh amd64
# NON eseguirlo direttamente sul tuo computer: crea un intero sistema Linux.
set -euo pipefail

ARCH="${1:?uso: build.sh amd64|arm64}"
case "$ARCH" in amd64|arm64) ;; *) echo "Architettura non supportata: $ARCH" >&2; exit 1 ;; esac

REPO="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$REPO/VERSION")"
SUITE=resolute                       # Ubuntu 26.04 LTS
WORK="$REPO/work/$ARCH"
CHROOT="$WORK/chroot"
ISO="$WORK/iso"
OUT="$REPO/out"
NAME="ForkOS-$VERSION-$ARCH"
if [ "$ARCH" = amd64 ]; then MIRROR=http://archive.ubuntu.com/ubuntu; SECMIRROR=http://security.ubuntu.com/ubuntu
else MIRROR=http://ports.ubuntu.com/ubuntu-ports; SECMIRROR=$MIRROR; fi
KEYRING=/usr/share/keyrings/ubuntu-archive-keyring.gpg

log() { printf '\n\033[1;35m[build %s] %s\033[0m\n' "$ARCH" "$*"; }

[ "$(id -u)" = 0 ] || { echo "Serve root (container privilegiato)." >&2; exit 1; }
[ -f /.dockerenv ] || [ "${FORKOS_ALLOW_HOST:-}" = 1 ] || { echo "Rifiuto di girare fuori da un container." >&2; exit 1; }

umount_chroot() {
    for m in dev/pts dev proc run; do
        mountpoint -q "$CHROOT/$m" && umount -lf "$CHROOT/$m" || true
    done
}
trap umount_chroot EXIT

log "Strumenti di build"
export DEBIAN_FRONTEND=noninteractive
apt-get update
HOSTPKGS=(debootstrap ubuntu-keyring squashfs-tools xorriso mtools dosfstools zstd rsync ca-certificates grub-common grub2-common git gtk-update-icon-cache python3 librsvg2-bin fontconfig fonts-inter)
if [ "$ARCH" = amd64 ]; then HOSTPKGS+=(grub-pc-bin grub-efi-amd64-bin); else HOSTPKGS+=(grub-efi-arm64-bin); fi
apt-get install -y --no-install-recommends "${HOSTPKGS[@]}"
# Numero di build (commit) visibile nel menu di avvio e in /etc/forkos-release,
# per riconoscere subito quale ISO si sta provando.
BUILD_ID="$(git -c safe.directory='*' -C "$REPO" rev-parse --short=7 HEAD 2>/dev/null || echo locale)"
echo "Build: $BUILD_ID"

rm -rf "$WORK"; mkdir -p "$CHROOT" "$ISO" "$OUT"

log "debootstrap $SUITE (firma del Release verificata con $KEYRING)"
debootstrap --arch="$ARCH" --keyring="$KEYRING" --components=main,restricted,universe,multiverse \
    "$SUITE" "$CHROOT" "$MIRROR"

cat > "$CHROOT/etc/apt/sources.list.d/ubuntu.sources" <<EOF
Types: deb
URIs: $MIRROR
Suites: $SUITE $SUITE-updates $SUITE-backports
Components: main restricted universe multiverse
Signed-By: $KEYRING

Types: deb
URIs: $SECMIRROR
Suites: $SUITE-security
Components: main restricted universe multiverse
Signed-By: $KEYRING
EOF
rm -f "$CHROOT/etc/apt/sources.list"

log "Icone e cursore WhiteSur (GPL-3.0), bloccati a un commit verificato"
# Ogni componente è scaricato dal repository ufficiale dell'autore al commit
# indicato in third-party/README.md; git verifica che commit e albero dei file
# corrispondano esattamente agli hash attesi, altrimenti la build si ferma.
fetch_pinned() { # url commit tree dir
    rm -rf "$4"; git init -q "$4"
    git -C "$4" fetch -q --depth 1 "$1" "$2"
    git -C "$4" -c advice.detachedHead=false checkout -q FETCH_HEAD
    local got_c got_t
    got_c="$(git -C "$4" rev-parse HEAD)"; got_t="$(git -C "$4" rev-parse 'HEAD^{tree}')"
    if [ "$got_c" != "$2" ] || [ "$got_t" != "$3" ]; then
        echo "ERRORE: $1 non corrisponde al commit atteso ($got_c / $got_t)"; exit 1
    fi
    echo "Verificato: $1 @ $got_c (albero $got_t)"
    git -C "$4" archive --format=tar HEAD | sha256sum | sed 's/-$/(tar dei file)/'
}
TP="$WORK/third-party"; mkdir -p "$TP" "$CHROOT/usr/share/icons" "$CHROOT/usr/share/doc/forkos-third-party"
fetch_pinned https://github.com/vinceliuice/WhiteSur-icon-theme.git \
    73d8040da51a9ed74e47c7366e7e9ff437601a5c efe0724af4acffe00184718e68d65f3d53c2802f "$TP/icons"
fetch_pinned https://github.com/vinceliuice/WhiteSur-cursors.git \
    e190baf618ed95ee217d2fd45589bd309b37672b 283038576426ac9149bdad3b49da9e8068f4ab04 "$TP/cursors"
# -p sostituisce il logo Apple con quello di KDE (marchio di terzi: non lo usiamo).
(cd "$TP/icons" && DESKTOP_SESSION='' bash ./install.sh -d "$CHROOT/usr/share/icons" -p)
rm -rf "$CHROOT/usr/share/icons/WhiteSur-cursors"
cp -R "$TP/cursors/dist" "$CHROOT/usr/share/icons/WhiteSur-cursors"
for c in icons cursors; do
    mkdir -p "$CHROOT/usr/share/doc/forkos-third-party/WhiteSur-$c"
    cp "$TP/$c"/{COPYING,LICENSE} "$CHROOT/usr/share/doc/forkos-third-party/WhiteSur-$c/" 2>/dev/null || true
done
# Cestino ForkOS (disegno originale, simile a macOS) solo per la dock: il widget
# Cestino di Plasma, quando sta in un pannello, usa le icone "-symbolic".
# Il file manager (icone normali "user-trash") tiene il cestino di WhiteSur.
trash_n=0
while IFS= read -r f; do
    case "$(basename "$f")" in
        *full*) src="$REPO/branding/icons/user-trash-full.svg" ;;
        *) src="$REPO/branding/icons/user-trash.svg" ;;
    esac
    cp --remove-destination "$src" "$f"
    trash_n=$((trash_n + 1))
done < <(find "$CHROOT"/usr/share/icons/WhiteSur* \( -type f -o -type l \) \
           \( -name 'user-trash-symbolic.svg' -o -name 'user-trash-full-symbolic.svg' \) )
# se WhiteSur non ha la versione per i pannelli, la aggiungiamo
for t in "$CHROOT"/usr/share/icons/WhiteSur "$CHROOT"/usr/share/icons/WhiteSur-dark; do
    for n in user-trash user-trash-full; do
        found="$(find "$t" -name "$n-symbolic.svg" -print -quit)"
        if [ -z "$found" ]; then
            mkdir -p "$t/places/scalable"
            cp "$REPO/branding/icons/$n.svg" "$t/places/scalable/$n-symbolic.svg"
            trash_n=$((trash_n + 1))
        fi
    done
done
echo "Icone del cestino sostituite: $trash_n"
for t in "$CHROOT"/usr/share/icons/WhiteSur*; do
    if [ -f "$t/index.theme" ]; then gtk-update-icon-cache -f "$t" >/dev/null 2>&1 || true; fi
done
ls -d "$CHROOT"/usr/share/icons/WhiteSur*
test -f "$CHROOT/usr/share/icons/WhiteSur/index.theme"
test -f "$CHROOT/usr/share/icons/WhiteSur-cursors/index.theme"

mkdir -p "$CHROOT/usr/share/forkos/logos"
cp "$REPO"/branding/logos/*.svg "$CHROOT/usr/share/forkos/logos/"
mkdir -p "$CHROOT/usr/share/icons/hicolor/scalable/apps"
cp "$REPO/branding/logos/forkos-icon-dark.svg" "$CHROOT/usr/share/icons/hicolor/scalable/apps/forkos.svg"

log "Immagini ForkOS: avvio, installer, sfondi 4K"
python3 "$REPO/builder/tools/render-assets.py" "$REPO" "$CHROOT"

log "Configurazione del sistema nel chroot"
mount --bind /dev "$CHROOT/dev"
mount -t devpts devpts "$CHROOT/dev/pts"
mount -t proc proc "$CHROOT/proc"
# /sys non viene montato: i pacchetti di avvio non devono vedere il firmware della macchina di build.
mount -t tmpfs tmpfs "$CHROOT/run"
# In 26.04 /etc/resolv.conf è un link a systemd-resolved (che nel chroot non gira):
# lo sostituiamo con un file vero solo durante la build e lo ripristiniamo dopo.
rm -f "$CHROOT/etc/resolv.conf"
cp -L /etc/resolv.conf "$CHROOT/etc/resolv.conf"
mkdir -p "$CHROOT/tmp/forkos"
cp -a "$REPO/builder/packages" "$REPO/builder/rootfs" "$REPO/builder/tools" "$REPO/VERSION" "$CHROOT/tmp/forkos/"
echo "$BUILD_ID" > "$CHROOT/tmp/forkos/BUILD"
cp "$REPO/builder/chroot-setup.sh" "$CHROOT/tmp/forkos/"
# Le parti di ForkOS arrivano come pacchetto: lo stesso degli aggiornamenti
"$REPO/builder/tools/pacchetto.sh" "$REPO" "$WORK/pacchetto" "$VERSION" "$BUILD_ID"
cp "$WORK/pacchetto/forkos_${VERSION}_all.deb" "$CHROOT/tmp/forkos/forkos.deb"
chroot "$CHROOT" /bin/bash /tmp/forkos/chroot-setup.sh "$ARCH"
rm -f "$CHROOT/etc/resolv.conf"; ln -s ../run/systemd/resolve/stub-resolv.conf "$CHROOT/etc/resolv.conf"
umount_chroot

log "Struttura della ISO"
mkdir -p "$ISO/casper" "$ISO/boot/grub/fonts" "$ISO/.disk" "$ISO/EFI/boot"
KVER="$(find "$CHROOT/boot" -maxdepth 1 -name 'vmlinuz-*' -printf '%f\n' | sed 's/^vmlinuz-//' | sort -V | tail -n1)"
echo "Kernel: $KVER"
cp "$CHROOT/boot/vmlinuz-$KVER" "$ISO/casper/vmlinuz"
cp "$CHROOT/boot/initrd.img-$KVER" "$ISO/casper/initrd"
echo "ForkOS $VERSION \"Fork\" - Release $ARCH ($(date -u +%Y%m%d))" > "$ISO/.disk/info"
echo "full_cd/single" > "$ISO/.disk/cd_type"
sed -e "s/@VERSION@/$VERSION/g" -e "s/@BUILD@/$BUILD_ID/g" "$REPO/builder/iso/grub.cfg" > "$ISO/boot/grub/grub.cfg"
cp /usr/share/grub/unicode.pf2 "$ISO/boot/grub/fonts/" 2>/dev/null || true
chroot "$CHROOT" dpkg-query -W --showformat='${Package} ${Version}\n' > "$ISO/casper/filesystem.manifest"
cp "$ISO/casper/filesystem.manifest" "$OUT/$NAME.manifest"

log "Bootloader UEFI"
EFIDIR="$WORK/efi/EFI/boot"; mkdir -p "$EFIDIR"
if [ "$ARCH" = amd64 ]; then
    # Catena firmata Microsoft -> shim (Canonical) -> GRUB firmato -> kernel firmato = Secure Boot.
    SHIM=""
    for c in shimx64.efi.signed.latest shimx64.efi.signed shimx64.efi.signed.previous; do
        if [ -f "$CHROOT/usr/lib/shim/$c" ]; then SHIM="$CHROOT/usr/lib/shim/$c"; break; fi
    done
    [ -n "$SHIM" ] || { echo "ERRORE: shim firmato non trovato" >&2; ls -l "$CHROOT/usr/lib/shim" >&2 || true; exit 1; }
    echo "shim: $SHIM"
    cp "$SHIM" "$EFIDIR/bootx64.efi"
    cp "$CHROOT/usr/lib/shim/mmx64.efi" "$EFIDIR/mmx64.efi"
    cp "$CHROOT/usr/lib/grub/x86_64-efi-signed/gcdx64.efi.signed" "$EFIDIR/grubx64.efi"
else
    grub-mkstandalone -O arm64-efi -o "$EFIDIR/bootaa64.efi" \
        --modules="part_gpt part_msdos fat iso9660 search search_fs_file configfile normal linux all_video gfxterm font" \
        --locales="" --themes="" "boot/grub/grub.cfg=$REPO/builder/iso/embedded.cfg"
fi
cp -a "$WORK/efi/EFI/." "$ISO/EFI/"
EFIIMG="$WORK/efiboot.img"
truncate -s 16M "$EFIIMG"
mkfs.vfat -n FORKOS_EFI "$EFIIMG" >/dev/null
mmd -i "$EFIIMG" ::/EFI ::/EFI/boot
mcopy -i "$EFIIMG" "$EFIDIR"/* ::/EFI/boot/

if [ "$ARCH" = amd64 ]; then
    log "Bootloader BIOS legacy"
    grub-mkstandalone -O i386-pc --format=i386-pc -o "$WORK/core.img" \
        --install-modules="linux normal iso9660 biosdisk memdisk search tar ls configfile all_video gfxterm font" \
        --modules="linux normal iso9660 biosdisk search configfile" \
        --locales="" --fonts="" "boot/grub/grub.cfg=$REPO/builder/iso/embedded.cfg"
    cat /usr/lib/grub/i386-pc/cdboot.img "$WORK/core.img" > "$ISO/boot/grub/bios.img"
fi

log "Immagine squashfs del sistema"
du -sx --block-size=1 "$CHROOT" | cut -f1 > "$ISO/casper/filesystem.size"
mksquashfs "$CHROOT" "$ISO/casper/filesystem.squashfs" -noappend -comp zstd -Xcompression-level 15 -b 1M
ls -lh "$ISO/casper"

log "Creazione ISO"
VOL="FORKOS_${VERSION//./_}_${ARCH^^}"
ESP_GUID=28732ac11ff8d211ba4b00a0c93ec93b
if [ "$ARCH" = amd64 ]; then
    xorriso -as mkisofs -r -iso-level 3 -volid "$VOL" -output "$OUT/$NAME.iso" \
        -eltorito-boot boot/grub/bios.img -no-emul-boot -boot-load-size 4 -boot-info-table \
        --eltorito-catalog boot/grub/boot.cat --grub2-boot-info \
        --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img \
        -partition_offset 16 --mbr-force-bootable \
        -append_partition 2 "$ESP_GUID" "$EFIIMG" -appended_part_as_gpt \
        -iso_mbr_part_type a2a0d0ebe5b9334487c068b6b72699c7 \
        -eltorito-alt-boot -e '--interval:appended_partition_2:::' -no-emul-boot \
        "$ISO"
else
    xorriso -as mkisofs -r -iso-level 3 -volid "$VOL" -output "$OUT/$NAME.iso" \
        -partition_offset 16 \
        -append_partition 2 "$ESP_GUID" "$EFIIMG" -appended_part_as_gpt \
        -e '--interval:appended_partition_2:::' -no-emul-boot \
        "$ISO"
fi

(cd "$OUT" && sha256sum "$NAME.iso" > "$NAME.iso.sha256")
log "Fatto"
ls -lh "$OUT"
cat "$OUT/$NAME.iso.sha256"
