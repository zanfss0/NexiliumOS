#!/usr/bin/env bash
# Gera output/NexiliumOS.iso. Uso: sudo bash scripts/build.sh
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

ROOTFS="/opt/nexilium-rootfs"
ISO_ROOT="/opt/nexilium-iso"
STAGING="$ROOTFS/tmp/nexiliumos-build"
OUTPUT="$PWD/output"
ISO_NAME="NexiliumOS.iso"
MIRROR="http://deb.debian.org/debian"
KEYRING="/usr/share/keyrings/debian-archive-keyring.gpg"

if [ "$(id -u)" -ne 0 ]; then
    echo "ERRO: rode como root: sudo bash scripts/build.sh" >&2
    exit 1
fi

echo "==> Checando dependências do host..."
REQUIRED_HOST_BINS=(debootstrap mksquashfs grub-mkrescue xorriso mformat)
MISSING=()
for bin in "${REQUIRED_HOST_BINS[@]}"; do
    command -v "$bin" >/dev/null 2>&1 || MISSING+=("$bin")
done
# Sem o chaveiro, o debootstrap baixaria o sistema sem verificar assinaturas.
[ -f "$KEYRING" ] || MISSING+=("debian-archive-keyring")
if [ "${#MISSING[@]}" -gt 0 ]; then
    echo "ERRO: faltam ferramentas no host: ${MISSING[*]}" >&2
    echo "Instale com: sudo apt-get install debootstrap debian-archive-keyring squashfs-tools grub-pc-bin grub-efi-amd64-bin grub-common xorriso mtools" >&2
    exit 1
fi

# Garante que os mounts virtuais sejam desfeitos mesmo se o script falhar no meio
cleanup_mounts() {
    local mnt
    for mnt in dev/pts dev sys proc; do
        if mountpoint -q "$ROOTFS/$mnt" 2>/dev/null; then
            umount "$ROOTFS/$mnt" 2>/dev/null || umount -l "$ROOTFS/$mnt" || true
        fi
    done
}
trap cleanup_mounts EXIT

echo "==> Limpando execução anterior..."
cleanup_mounts
# Apagar o rootfs com /dev ou /proc do host ainda montados seria destrutivo.
if grep -q " $ROOTFS/" /proc/mounts; then
    echo "ERRO: ainda há mounts em $ROOTFS; desmonte antes de continuar." >&2
    exit 1
fi
rm -rf --one-file-system "${ROOTFS:?}" "${ISO_ROOT:?}"
mkdir -p "$OUTPUT" "$ISO_ROOT/live" "$ISO_ROOT/boot/grub"
rm -f "${OUTPUT:?}/${ISO_NAME:?}" "${OUTPUT:?}/${ISO_NAME:?}.sha256"

echo "==> Bootstrap Debian Sid..."
debootstrap --arch=amd64 --keyring="$KEYRING" sid "$ROOTFS" "$MIRROR"

echo "==> Copiando configs..."
# O sources.list precisa valer já no primeiro apt-get update; o resto do
# config/rootfs só é aplicado pelo chroot-setup.sh, depois do apt.
cp config/rootfs/etc/apt/sources.list "$ROOTFS/etc/apt/sources.list"
mkdir -p "$STAGING"
cp -r config/packages.list config/os-release config/rootfs config/calamares "$STAGING/"
install -m 755 scripts/chroot-setup.sh "$STAGING/chroot-setup.sh"
install -D -m 644 assets/sla.png "$ROOTFS/usr/share/backgrounds/nexiliumos/sla.png"

echo "==> Montando filesystems virtuais..."
mount --bind /proc    "$ROOTFS/proc"
mount --bind /sys     "$ROOTFS/sys"
mount --bind /dev     "$ROOTFS/dev"
mount --bind /dev/pts "$ROOTFS/dev/pts"

echo "==> Rodando setup no chroot..."
chroot "$ROOTFS" /tmp/nexiliumos-build/chroot-setup.sh

echo "==> Desmontando..."
cleanup_mounts

# Pega a versão mais recente do kernel/initrd, caso existam múltiplas
KERNEL_FILE="$(find "$ROOTFS/boot" -maxdepth 1 -name 'vmlinuz-*' | sort -V | tail -n1)"
INITRD_FILE="$(find "$ROOTFS/boot" -maxdepth 1 -name 'initrd.img-*' | sort -V | tail -n1)"
if [ -z "$KERNEL_FILE" ] || [ -z "$INITRD_FILE" ]; then
    echo "ERRO: kernel ou initrd não encontrados em $ROOTFS/boot" >&2
    exit 1
fi
cp "$KERNEL_FILE" "$ISO_ROOT/boot/vmlinuz"
cp "$INITRD_FILE" "$ISO_ROOT/boot/initrd.img"
cp config/grub-live.cfg "$ISO_ROOT/boot/grub/grub.cfg"

echo "==> Gerando squashfs..."
mksquashfs "$ROOTFS" "$ISO_ROOT/live/filesystem.squashfs" -comp xz -noappend -no-progress

echo "==> Gerando ISO bootável..."
grub-mkrescue -o "$OUTPUT/$ISO_NAME" "$ISO_ROOT" -- -volid "NEXILIUMOS"
(cd "$OUTPUT" && sha256sum "$ISO_NAME" > "$ISO_NAME.sha256")

echo "==> ISO gerado:"
ls -lh "$OUTPUT/$ISO_NAME"
cat "$OUTPUT/$ISO_NAME.sha256"
echo "==> Build concluído!"
