#!/bin/bash
# Estado del módulo custom/theme-toggle de Waybar: oscuro / claro / vidrio.
# El modo lo da ~/.config/hypr/scripts/theme-mode.sh (lo cambia toggle-theme.sh).
#
# Íconos con \U (nf-fa-moon-o, nf-fa-sun-o, nf-md-blur): escritos como el
# glyph literal se pierden en algunos editores/pipes.
# shellcheck source=/dev/null
. "$HOME/.config/hypr/scripts/theme-mode.sh"

case "$(theme_mode)" in
    light) icon=$'\uf185' tip="Tema: claro (click para pasar a vidrio)" ;;
    glass) icon=$'\U000F00B5' tip="Tema: vidrio (click para pasar a oscuro)" ;;
    *) icon=$'\uf186' tip="Tema: oscuro (click para pasar a claro)" ;;
esac
printf '{"text":"%s","tooltip":"%s","class":"%s"}\n' "$icon" "$tip" "$(theme_mode)"
