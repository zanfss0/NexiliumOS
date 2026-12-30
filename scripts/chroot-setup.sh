#!/usr/bin/env bash
# Roda DENTRO do chroot, chamado pelo build.sh. Arquivos esperados em STAGING:
#   packages.list, os-release, rootfs/ (copiado sobre /), calamares/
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

echo "==> Carregando lista de pacotes..."
# shellcheck source=config/packages.list
source "$STAGING/packages.list"

for pkg in "${FIRMWARE[@]}"; do
    if [ -n "$(apt-cache madison "$pkg")" ]; then
        PACKAGES+=("$pkg")
    else
        echo "AVISO: firmware '$pkg' não existe no repositório; ignorado." >&2
    fi
done

echo "==> Instalando todos os pacotes do NexiliumOS (${#PACKAGES[@]} pacotes)..."
apt-get install -y "${PACKAGES[@]}"

echo "==> Aplicando arquivos do NexiliumOS..."
# Depois do apt, para nenhum pacote sobrescrever ou estranhar os nossos arquivos.
find "$STAGING/rootfs" -type f -printf '%P\0' | while IFS= read -r -d '' file; do
    mode=644
    if [ -x "$STAGING/rootfs/$file" ]; then
        mode=755
    fi
    install -D -m "$mode" "$STAGING/rootfs/$file" "/$file"
done

echo "==> Aplicando nossa config do Calamares..."
# Pode vir como Recommends do calamares; briga com nossos arquivos em /etc/calamares.
if dpkg-query -W calamares-settings-debian >/dev/null 2>&1; then
    apt-get purge -y calamares-settings-debian
fi
rm -rf /etc/calamares
cp -rT "$STAGING/calamares" /etc/calamares

echo "==> Identidade do sistema..."
# O divert faz as atualizações do base-files não trazerem de volta a
# identidade do Debian (/etc/os-release é um link para este arquivo).
dpkg-divert --quiet --local --rename --add /usr/lib/os-release
install -m 644 "$STAGING/os-release" /usr/lib/os-release
ln -sf ../usr/lib/os-release /etc/os-release
# Texto acima do login em modo texto; o agetty troca \S, \n e \l.
printf '%s\n\n' '\S{PRETTY_NAME} \n \l' > /etc/issue

echo "==> Papel de parede padrão..."
install -D -m 644 /usr/share/backgrounds/nexiliumos/sla.png \
    /usr/share/wallpapers/NexiliumOS/contents/images/1920x1080.png
# Fundo inicial do Xfce4, MATE e Cinnamon; ganha do Debian pela prioridade (70).
update-alternatives --install /usr/share/images/desktop-base/desktop-background \
    desktop-background /usr/share/backgrounds/nexiliumos/sla.png 100

echo "==> Avatar padrão dos usuários..."
# O /etc/skel/.face.icon é um link para este arquivo.
dpkg-divert --quiet --local --rename --divert /usr/share/desktop-base/skel-face \
    --add /etc/skel/.face
install -m 644 "$STAGING/calamares/branding/nexiliumos/logo.png" /etc/skel/.face

echo "==> Tela de boot..."
install -m 644 "$STAGING/calamares/branding/nexiliumos/logo.png" \
    /usr/share/plymouth/themes/nexiliumos/logo.png
plymouth-set-default-theme nexiliumos

echo "==> Gerando locales (sem isso o KDE/SDDM podem crashar ao subir a sessão)..."
for locale in en_US.UTF-8 pt_BR.UTF-8; do
    sed -i "s/^# *\(${locale} UTF-8\)/\1/" /etc/locale.gen
    if ! grep -q "^${locale} UTF-8" /etc/locale.gen; then
        echo "${locale} UTF-8" >> /etc/locale.gen
    fi
done
locale-gen
update-locale LANG=en_US.UTF-8 LANGUAGE=en_US:en

echo "==> Criando atalho do instalador (menu e área de trabalho)..."
LAUNCHER=/usr/share/applications/calamares.desktop
sed -i \
    -e 's/^Name=.*/Name=Install NexiliumOS/' \
    -e '/^Name\[.*\]=/d' \
    -e 's#^Exec=.*#Exec=/usr/local/bin/nexiliumos-installer#' \
    "$LAUNCHER"
install -D -m 755 "$LAUNCHER" /etc/skel/Desktop/calamares.desktop

echo "==> Criando usuário liveuser (removido do sistema instalado pelo Calamares)..."
groupadd -r -f nopasswdlogin  # -r: deixa o GID 1000 para o usuário
useradd -m -s /bin/bash -G sudo,audio,video,plugdev,nopasswdlogin liveuser
echo "liveuser:live" | chpasswd
# No live, a tela não bloqueia nem apaga e o PC não suspende: isso pediria senha
# ou interromperia uma instalação em andamento.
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

echo "==> Habilitando login sem senha para o grupo nopasswdlogin..."
# O Debian não reconhece esse grupo nativamente. O ^auth no grep é necessário:
# o arquivo do sddm já traz essa mesma regra, só que comentada.
NOPASSWD_RULE='pam_succeed_if.so user ingroup nopasswdlogin'
if ! grep -q "^auth.*${NOPASSWD_RULE}" /etc/pam.d/sddm; then
    sed -i "0,/^@include common-auth/s//auth\tsufficient\t${NOPASSWD_RULE}\n&/" /etc/pam.d/sddm
fi

echo "==> Habilitando serviços de boot..."
# O sddm.service se recusa a iniciar se este arquivo apontar para outro DM.
echo /usr/bin/sddm > /etc/X11/default-display-manager
systemctl enable --force sddm.service
systemctl enable NetworkManager accounts-daemon
systemctl set-default graphical.target

# O live-config sobrescreveria a nossa config do SDDM a cada boot; o arquivo de
# estado faz ele considerar essa parte já configurada.
mkdir -p /var/lib/live/config
touch /var/lib/live/config/sddm

echo "==> Guardando cópia permanente da lista de pacotes no sistema..."
install -D -m 644 "$STAGING/packages.list" /etc/nexiliumos/packages.list

echo "==> Limpando..."
apt-get autoremove -y
apt-get clean
rm -rf /var/lib/apt/lists/*
rm -rf /tmp/nexiliumos-build

echo "==> Regenerando initramfs (garante que os hooks do live-boot entrem no initrd)..."
update-initramfs -u -k all

# Vazio de propósito: o systemd gera um machine-id novo a cada boot da ISO. Se
# o arquivo não existisse, dbus e logind falhariam e a sessão gráfica cairia.
: > /etc/machine-id
mkdir -p /var/lib/dbus
ln -sf /etc/machine-id /var/lib/dbus/machine-id
