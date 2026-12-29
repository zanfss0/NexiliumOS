#!/usr/bin/env bash
# NexiliumOS - aplica o wallpaper padrão no ambiente desktop detectado.
# Roda uma vez no primeiro login; a entrada de autostart se remove
# sozinha no final pra não sobrescrever wallpaper trocado pelo usuário
# depois.
set -uo pipefail

WALLPAPER="/usr/share/backgrounds/nexiliumos/sla.png"
DE="${XDG_CURRENT_DESKTOP:-${DESKTOP_SESSION:-}}"
DE_LOWER="$(echo "$DE" | tr '[:upper:]' '[:lower:]')"

case "$DE_LOWER" in
    *kde*|*plasma*)
        command -v plasma-apply-wallpaperimage >/dev/null 2>&1 && \
            plasma-apply-wallpaperimage "$WALLPAPER"
        ;;
    *cinnamon*)
        command -v gsettings >/dev/null 2>&1 && \
            gsettings set org.cinnamon.desktop.background picture-uri "file://$WALLPAPER"
        ;;
    *mate*)
        command -v gsettings >/dev/null 2>&1 && \
            gsettings set org.mate.background picture-filename "$WALLPAPER"
        ;;
    *xfce*)
        if command -v xfconf-query >/dev/null 2>&1; then
            for prop in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep last-image); do
                xfconf-query -c xfce4-desktop -p "$prop" -s "$WALLPAPER"
            done
        fi
        ;;
    *lxqt*)
        command -v pcmanfm-qt >/dev/null 2>&1 && \
            pcmanfm-qt --set-wallpaper="$WALLPAPER" 2>/dev/null
        ;;
    *lxde*)
        command -v pcmanfm >/dev/null 2>&1 && \
            pcmanfm --set-wallpaper="$WALLPAPER" 2>/dev/null
        ;;
    *gnome*|*budgie*|*unity*|*)
        # Fallback pro schema do GNOME: cobre GNOME e Budgie (que usa o
        # mesmo backend gsettings), e serve de default genérico caso
        # XDG_CURRENT_DESKTOP não seja reconhecido acima.
        command -v gsettings >/dev/null 2>&1 && {
            gsettings set org.gnome.desktop.background picture-uri "file://$WALLPAPER"
            gsettings set org.gnome.desktop.background picture-uri-dark "file://$WALLPAPER" 2>/dev/null || true
        }
        ;;
esac

rm -f "$HOME/.config/autostart/nexiliumos-wallpaper.desktop"
