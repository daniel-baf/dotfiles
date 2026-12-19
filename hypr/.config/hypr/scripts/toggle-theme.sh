#!/bin/bash
# ~/.config/hypr/scripts/toggle-theme.sh — click en el módulo custom/theme-toggle de waybar
# Pasa al siguiente modo (oscuro -> claro -> vidrio -> oscuro) y delega el
# resto en apply-theme.sh. Con un argumento (dark|light|glass) va directo a ese.
set -e
dir="$(dirname "$0")"
# shellcheck source=theme-mode.sh
. "$dir/theme-mode.sh"

case "${1-}" in
    dark|light|glass) next="$1" ;;
    "") next="$(theme_next_mode "$(theme_mode)")" ;;
    *) echo "uso: $(basename "$0") [dark|light|glass]" >&2; exit 2 ;;
esac
set_theme_mode "$next"
"$dir/apply-theme.sh"
