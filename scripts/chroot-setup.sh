#!/usr/bin/env bash
# Runs INSIDE the chroot, called by build.sh. Files expected in STAGING:
#   packages.list, os-release, rootfs/ (copied over /), calamares/
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

STAGING=/tmp/nexiliumos-build

echo "nexiliumos" > /etc/hostname
cat > /etc/hosts << 'HOSTS'
127.0.0.1   localhost
127.0.1.1   nexiliumos

::1         localhost ip6-localhost ip6-loopback
ff02::1     ip6-allnodes
ff02::2     ip6-allrouters
HOSTS

apt-get update

echo "==> Loading the package list..."
# shellcheck source=config/packages.list
source "$STAGING/packages.list"

for pkg in "${FIRMWARE[@]}"; do
    if [ -n "$(apt-cache madison "$pkg")" ]; then
        PACKAGES+=("$pkg")
    else
        echo "WARNING: firmware '$pkg' is not in the repository; skipped." >&2
    fi
done

echo "==> Installing all NexiliumOS packages (${#PACKAGES[@]} packages)..."
# The trailing "-" keeps these out: extra weights and rare scripts that Plasma's
# fonts-noto recommendation would add (over 600 MB installed).
apt-get install -y "${PACKAGES[@]}" \
    fonts-noto- fonts-noto-extra- fonts-noto-ui-extra- fonts-noto-cjk-extra-

echo "==> Applying NexiliumOS files..."
# After apt, so no package overwrites or conflicts with our files.
find "$STAGING/rootfs" -type f -printf '%P\0' | while IFS= read -r -d '' file; do
    mode=644
    if [ -x "$STAGING/rootfs/$file" ]; then
        mode=755
    fi
    install -D -m "$mode" "$STAGING/rootfs/$file" "/$file"
done

echo "==> Applying our Calamares config..."
# May come in as a Recommends of calamares; it conflicts with our files in /etc/calamares.
if dpkg-query -W calamares-settings-debian >/dev/null 2>&1; then
    apt-get purge -y calamares-settings-debian
fi
rm -rf /etc/calamares
cp -rT "$STAGING/calamares" /etc/calamares

echo "==> System identity..."
# The divert keeps base-files updates from bringing the Debian identity back
# (/etc/os-release is a link to this file).
dpkg-divert --quiet --local --rename --add /usr/lib/os-release
install -m 644 "$STAGING/os-release" /usr/lib/os-release
ln -sf ../usr/lib/os-release /etc/os-release
# Text above the console login; agetty replaces \S, \n and \l.
printf '%s\n\n' '\S{PRETTY_NAME} \n \l' > /etc/issue

echo "==> Default wallpaper..."
install -D -m 644 /usr/share/backgrounds/nexiliumos/sla.png \
    /usr/share/wallpapers/NexiliumOS/contents/images/1920x1080.png
# Initial background for Xfce4, MATE and Cinnamon; outranks Debian's priority (70).
update-alternatives --install /usr/share/images/desktop-base/desktop-background \
    desktop-background /usr/share/backgrounds/nexiliumos/sla.png 100

echo "==> Default user avatar..."
# /etc/skel/.face.icon is a link to this file.
dpkg-divert --quiet --local --rename --divert /usr/share/desktop-base/skel-face \
    --add /etc/skel/.face
install -m 644 "$STAGING/calamares/branding/nexiliumos/logo.png" /etc/skel/.face

echo "==> Boot splash..."
install -m 644 "$STAGING/calamares/branding/nexiliumos/logo.png" \
    /usr/share/plymouth/themes/nexiliumos/logo.png
plymouth-set-default-theme nexiliumos

echo "==> Generating locales (without them KDE/SDDM may crash when the session starts)..."
for locale in en_US.UTF-8 pt_BR.UTF-8; do
    sed -i "s/^# *\(${locale} UTF-8\)/\1/" /etc/locale.gen
    if ! grep -q "^${locale} UTF-8" /etc/locale.gen; then
        echo "${locale} UTF-8" >> /etc/locale.gen
    fi
done
locale-gen
update-locale LANG=en_US.UTF-8 LANGUAGE=en_US:en

echo "==> Creating the installer shortcut (menu and desktop)..."
LAUNCHER=/usr/share/applications/calamares.desktop
sed -i \
    -e 's/^Name=.*/Name=Install NexiliumOS/' \
    -e '/^Name\[.*\]=/d' \
    -e 's#^Exec=.*#Exec=/usr/local/bin/nexiliumos-installer#' \
    "$LAUNCHER"
install -D -m 755 "$LAUNCHER" /etc/skel/Desktop/calamares.desktop

echo "==> Creating the liveuser account (Calamares removes it from the installed system)..."
groupadd -r -f nopasswdlogin  # -r: leaves GID 1000 for the user
useradd -m -s /bin/bash -G sudo,audio,video,plugdev,nopasswdlogin liveuser
echo "liveuser:live" | chpasswd
# In the live session the screen doesn't lock or turn off and the PC doesn't
# suspend: that would ask for a password or interrupt a running installation.
cat > /home/liveuser/.config/kscreenlockerrc << 'LOCK'
[Daemon]
Autolock=false
LockOnResume=false
Timeout=0
LOCK
cat > /home/liveuser/.config/powerdevilrc << 'POWER'
[AC][Display]
TurnOffDisplayWhenIdle=false

[AC][SuspendAndShutdown]
AutoSuspendAction=0

[Battery][Display]
TurnOffDisplayWhenIdle=false

[Battery][SuspendAndShutdown]
AutoSuspendAction=0
POWER
chown -R liveuser:liveuser /home/liveuser/.config

echo "==> Enabling passwordless login for the nopasswdlogin group..."
# Debian doesn't support this group natively. The ^auth in the grep is needed:
# the sddm file already ships this same rule, but commented out.
NOPASSWD_RULE='pam_succeed_if.so user ingroup nopasswdlogin'
if ! grep -q "^auth.*${NOPASSWD_RULE}" /etc/pam.d/sddm; then
    sed -i "0,/^@include common-auth/s//auth\tsufficient\t${NOPASSWD_RULE}\n&/" /etc/pam.d/sddm
fi

echo "==> Enabling boot services..."
# sddm.service refuses to start if this file points to another DM.
echo /usr/bin/sddm > /etc/X11/default-display-manager
systemctl enable --force sddm.service
systemctl enable NetworkManager accounts-daemon
systemctl set-default graphical.target

# live-config would overwrite our SDDM config on every boot; the state file makes
# it treat that part as already configured.
mkdir -p /var/lib/live/config
touch /var/lib/live/config/sddm

echo "==> Saving a permanent copy of the package list in the system..."
install -D -m 644 "$STAGING/packages.list" /etc/nexiliumos/packages.list

echo "==> Cleaning up..."
apt-get autoremove -y
apt-get clean
rm -rf /var/lib/apt/lists/*
# Package changelogs take space and are available online ("apt changelog").
find /usr/share/doc -type f -iname 'changelog*' -delete
rm -rf /tmp/nexiliumos-build

echo "==> Regenerating the initramfs (makes sure the live-boot hooks get into the initrd)..."
# The GPU drivers and their firmware make up most of the live initrd. They are left
# out of it because the system loads them from the squashfs right after booting.
# The hook goes away afterwards: the installed system gets a regular initrd.
LIVE_HOOK=/etc/initramfs-tools/hooks/zz-nexiliumos-live
cat > "$LIVE_HOOK" << 'HOOK'
#!/bin/sh
[ "$1" = prereqs ] && exit 0
sed -i -E '/^(amdgpu|i915|kvmgt|nouveau|radeon|xe)$/d' "$__MODULES_TO_ADD"
HOOK
chmod 755 "$LIVE_HOOK"
COMPRESSLEVEL=19 update-initramfs -u -k all
rm -f "$LIVE_HOOK"

# Empty on purpose: systemd generates a new machine-id on every ISO boot. If the
# file didn't exist, dbus and logind would fail and the graphical session would crash.
: > /etc/machine-id
mkdir -p /var/lib/dbus
ln -sf /etc/machine-id /var/lib/dbus/machine-id
