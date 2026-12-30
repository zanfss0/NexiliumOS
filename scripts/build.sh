#!/usr/bin/env bash
# Builds output/NexiliumOS.iso. Usage: sudo bash scripts/build.sh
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
    echo "ERROR: run as root: sudo bash scripts/build.sh" >&2
    exit 1
fi

echo "==> Checking host dependencies..."
REQUIRED_HOST_BINS=(debootstrap mksquashfs grub-mkrescue xorriso mformat)
MISSING=()
for bin in "${REQUIRED_HOST_BINS[@]}"; do
    command -v "$bin" >/dev/null 2>&1 || MISSING+=("$bin")
done
# Without the keyring, debootstrap would download the system without verifying signatures.
[ -f "$KEYRING" ] || MISSING+=("debian-archive-keyring")
if [ "${#MISSING[@]}" -gt 0 ]; then
    echo "ERROR: missing host tools: ${MISSING[*]}" >&2
    echo "Install them with: sudo apt-get install debootstrap debian-archive-keyring squashfs-tools grub-pc-bin grub-efi-amd64-bin grub-common xorriso mtools" >&2
    exit 1
fi

# Makes sure the virtual mounts are undone even if the script fails halfway
cleanup_mounts() {
    local mnt
    for mnt in dev/pts dev sys proc; do
        if mountpoint -q "$ROOTFS/$mnt" 2>/dev/null; then
            umount "$ROOTFS/$mnt" 2>/dev/null || umount -l "$ROOTFS/$mnt" || true
        fi
    done
}
trap cleanup_mounts EXIT

echo "==> Cleaning up the previous run..."
cleanup_mounts
# Deleting the rootfs with the host's /dev or /proc still mounted would be destructive.
if grep -q " $ROOTFS/" /proc/mounts; then
    echo "ERROR: there are still mounts under $ROOTFS; unmount them before continuing." >&2
    exit 1
fi
rm -rf --one-file-system "${ROOTFS:?}" "${ISO_ROOT:?}"
mkdir -p "$OUTPUT" "$ISO_ROOT/live" "$ISO_ROOT/boot/grub"
rm -f "${OUTPUT:?}/${ISO_NAME:?}" "${OUTPUT:?}/${ISO_NAME:?}.sha256"

echo "==> Bootstrapping Debian Sid..."
debootstrap --arch=amd64 --keyring="$KEYRING" sid "$ROOTFS" "$MIRROR"

echo "==> Copying configs..."
# sources.list must be in place for the first apt-get update; the rest of
# config/rootfs is only applied by chroot-setup.sh, after apt.
cp config/rootfs/etc/apt/sources.list "$ROOTFS/etc/apt/sources.list"
mkdir -p "$STAGING"
cp -r config/packages.list config/os-release config/rootfs config/calamares "$STAGING/"
install -m 755 scripts/chroot-setup.sh "$STAGING/chroot-setup.sh"
install -D -m 644 assets/sla.png "$ROOTFS/usr/share/backgrounds/nexiliumos/sla.png"

echo "==> Mounting virtual filesystems..."
mount --bind /proc    "$ROOTFS/proc"
mount --bind /sys     "$ROOTFS/sys"
mount --bind /dev     "$ROOTFS/dev"
mount --bind /dev/pts "$ROOTFS/dev/pts"

echo "==> Running setup in the chroot..."
chroot "$ROOTFS" /tmp/nexiliumos-build/chroot-setup.sh

echo "==> Unmounting..."
cleanup_mounts

# Picks the newest kernel/initrd in case there are several
KERNEL_FILE="$(find "$ROOTFS/boot" -maxdepth 1 -name 'vmlinuz-*' | sort -V | tail -n1)"
INITRD_FILE="$(find "$ROOTFS/boot" -maxdepth 1 -name 'initrd.img-*' | sort -V | tail -n1)"
if [ -z "$KERNEL_FILE" ] || [ -z "$INITRD_FILE" ]; then
    echo "ERROR: kernel or initrd not found in $ROOTFS/boot" >&2
    exit 1
fi
cp "$KERNEL_FILE" "$ISO_ROOT/boot/vmlinuz"
cp "$INITRD_FILE" "$ISO_ROOT/boot/initrd.img"
cp config/grub-live.cfg "$ISO_ROOT/boot/grub/grub.cfg"

echo "==> Creating the squashfs..."
# The initrd is already in the ISO's /boot and the installer creates a new one, so
# the squashfs doesn't carry a second copy.
mksquashfs "$ROOTFS" "$ISO_ROOT/live/filesystem.squashfs" -comp xz -b 1M -Xbcj x86 \
    -noappend -no-progress -wildcards -e 'boot/initrd.img-*'

echo "==> Creating the bootable ISO..."
grub-mkrescue -o "$OUTPUT/$ISO_NAME" "$ISO_ROOT" -- -volid "NEXILIUMOS"
(cd "$OUTPUT" && sha256sum "$ISO_NAME" > "$ISO_NAME.sha256")

echo "==> ISO created:"
ls -lh "$OUTPUT/$ISO_NAME"
cat "$OUTPUT/$ISO_NAME.sha256"
echo "==> Build finished!"
