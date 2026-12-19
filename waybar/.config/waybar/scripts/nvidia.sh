#!/bin/bash
# GPU NVIDIA para el módulo custom/nvidia de Waybar (cabeza del grupo
# "sistema"): icono + temperatura en la barra; uso y VRAM en el tooltip.
# Clase warning >= 75 °C, critical >= 85 °C (colores en style.css).
# Icono con \U (nf-md-expansion_card): como carácter literal se pierde.
icon=$'\U000F08AE'
IFS=', ' read -r temp util mem_used mem_total <<< "$(nvidia-smi \
    --query-gpu=temperature.gpu,utilization.gpu,memory.used,memory.total \
    --format=csv,noheader,nounits 2>/dev/null)"

if [ -z "$temp" ]; then
    printf '{"text":"%s ?","tooltip":"nvidia-smi no responde","class":"offline"}\n' "$icon"
    exit 0
fi

class=normal
[ "$temp" -ge 75 ] && class=warning
[ "$temp" -ge 85 ] && class=critical
printf '{"text":"%s %s°","tooltip":"NVIDIA RTX 4060\\nTemperatura: %s °C\\nUso: %s %%\\nVRAM: %s / %s MiB","class":"%s"}\n' \
    "$icon" "$temp" "$temp" "$util" "$mem_used" "$mem_total" "$class"
