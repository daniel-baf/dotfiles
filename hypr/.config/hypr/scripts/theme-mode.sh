#!/bin/bash
# ~/.config/hypr/scripts/theme-mode.sh — gestionado desde ~/dotfiles (Stow)
# Se carga con "source" desde toggle-theme.sh, apply-theme.sh y
# waybar/scripts/theme-status.sh.
#
# Modos: dark (Tokyo Night), light (Tokyo Night Day) y glass (vidrio:
# translúcido con blur). gsettings color-scheme solo distingue claro/oscuro,
# así que el modo del rice vive en ~/.local/state/rice/theme (de la máquina,
# fuera del repo); gsettings se mantiene en sincronía para las apps GTK y
# Chrome: prefer-light en light, prefer-dark en dark y glass. Sin archivo
# (primera vez o instalación nueva) se deduce de gsettings, como antes.

THEME_STATE="${XDG_STATE_HOME:-$HOME/.local/state}/rice/theme"
THEME_MODES="dark light glass"   # orden del ciclo del botón de waybar

theme_mode() {
    local m
    m="$(cat "$THEME_STATE" 2>/dev/null)"
    case "$m" in
        dark|light|glass) echo "$m"; return 0 ;;
    esac
    if [ "$(timeout 3 gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null | tr -d "'")" = "prefer-light" ]; then
        echo light
    else
        echo dark
    fi
}

# theme_next_mode <modo>: el siguiente del ciclo (dark -> light -> glass -> dark)
theme_next_mode() {
    case "$1" in
        dark) echo light ;;
        light) echo glass ;;
        *) echo dark ;;
    esac
}

set_theme_mode() {
    local scheme=prefer-dark
    [ "$1" = light ] && scheme=prefer-light
    mkdir -p "$(dirname "$THEME_STATE")"
    echo "$1" >"$THEME_STATE"
    gsettings set org.gnome.desktop.interface color-scheme "$scheme" 2>/dev/null || true
}

theme_label() {
    case "$1" in
        light) echo claro ;;
        glass) echo vidrio ;;
        *) echo oscuro ;;
    esac
}
