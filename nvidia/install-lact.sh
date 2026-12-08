#!/bin/bash
# ~/dotfiles/nvidia/install-lact.sh
#
# Curva de ventiladores de la GPU NVIDIA con LACT (Linux GPU Configuration
# Tool). LACT habla con el driver por NVML desde un daemon root (lactd), así
# que funciona en Wayland sin Xwayland, sin Coolbits y sin sudoers. Detalles:
# docs/nvidia/fan-curve.md. Todo idempotente: se puede correr las veces que sea.
#
# Uso:
#   nvidia/install-lact.sh          # instala LACT y aplica nvidia/lact/config.yaml
#   nvidia/install-lact.sh --save   # copia la config actual (/etc/lact/config.yaml,
#                                   # la que edita la GUI) al repo
#
# Qué hace (sin --save):
#   1. Verifica que haya una GPU NVIDIA con el driver propietario (nvidia-smi).
#   2. En laptops se omite: el fan del dGPU lo maneja el EC (LACT_FORCE=1 para
#      intentarlo igual).
#   3. Instala lact (repos oficiales) y habilita lactd.
#   4. Borra la curva vieja (nvidia-fan-curve.sh + regla de sudoers), que
#      pelearía con LACT por el fan.
#   5. Copia nvidia/lact/config.yaml a /etc/lact/config.yaml. La config está
#      indexada por el ID PCI de la GPU: si esta PC tiene otra, reescribe el ID
#      para que la curva aplique igual. Si ya había una config distinta, queda
#      un backup al lado.
#   6. Reinicia lactd y muestra el estado del fan.

set -u

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_CONFIG="$DOTFILES_DIR/nvidia/lact/config.yaml"
SYSTEM_CONFIG=/etc/lact/config.yaml
OLD_SCRIPT=/usr/local/sbin/nvidia-fan-curve.sh
OLD_SUDOERS=/etc/sudoers.d/nvidia-fan-curve

step() { printf '==> %s\n' "$1"; }
warn() { printf '    %s\n' "$1"; }

# ---------------------------------------------------------------------------
# --save: sistema -> repo
# ---------------------------------------------------------------------------
if [ "${1:-}" = "--save" ]; then
    if [ ! -r "$SYSTEM_CONFIG" ]; then
        warn "No existe $SYSTEM_CONFIG: abrí LACT, configurá la curva y volvé a correr esto."
        exit 1
    fi
    install -Dm644 "$SYSTEM_CONFIG" "$REPO_CONFIG"
    step "Guardado en $REPO_CONFIG"
    git -C "$DOTFILES_DIR" --no-pager diff --stat -- "$REPO_CONFIG"
    exit 0
fi

if [ $# -gt 0 ]; then
    warn "Opción desconocida: $1 (usá --save o nada)"
    exit 1
fi

# ---------------------------------------------------------------------------
# 1. GPU NVIDIA
# ---------------------------------------------------------------------------
if ! command -v nvidia-smi >/dev/null 2>&1 || ! nvidia-smi -L 2>/dev/null | grep -q '^GPU'; then
    warn "No detecté una GPU NVIDIA con el driver propietario (nvidia-smi)."
    warn "Instalá el driver y volvé a correr esto."
    exit 0
fi
step "GPU detectada: $(nvidia-smi -L | head -1)"

# ---------------------------------------------------------------------------
# 2. Laptops: el fan es del EC (chassis_type 8/9/10/14 = portátil)
# ---------------------------------------------------------------------------
chassis="$(cat /sys/class/dmi/id/chassis_type 2>/dev/null || echo 0)"
case "$chassis" in
    8 | 9 | 10 | 14)
        if [ "${LACT_FORCE:-0}" != "1" ]; then
            warn "Chasis portátil (chassis_type=$chassis): el fan lo maneja el EC, no el driver."
            warn "Se omite LACT. Para intentarlo igual: LACT_FORCE=1 $0"
            exit 0
        fi
        ;;
esac

# ---------------------------------------------------------------------------
# 3. LACT + daemon
# ---------------------------------------------------------------------------
if ! pacman -Q lact >/dev/null 2>&1; then
    step "Instalando lact..."
    if ! sudo pacman -S --needed --noconfirm lact; then
        warn "No se pudo instalar lact. Instalalo a mano: sudo pacman -S lact"
        exit 1
    fi
fi
step "Habilitando lactd..."
if ! sudo systemctl enable --now lactd; then
    warn "No se pudo habilitar lactd. Revisá: journalctl -u lactd -b"
    exit 1
fi

# ---------------------------------------------------------------------------
# 4. Curva vieja (nvidia-settings + sudoers)
# ---------------------------------------------------------------------------
if [ -e "$OLD_SCRIPT" ] || sudo test -e "$OLD_SUDOERS"; then
    step "Quitando la curva vieja ($OLD_SCRIPT + $OLD_SUDOERS)..."
    sudo pkill -f '[n]vidia-fan-curve.sh' || true
    sudo rm -f "$OLD_SCRIPT" "$OLD_SUDOERS"
fi

# ---------------------------------------------------------------------------
# 5. Config
# ---------------------------------------------------------------------------
# lactd tarda un poco en listar las GPUs después de arrancar.
gpu_id=""
for _ in $(seq 1 20); do
    gpu_id="$(lact cli list 2>/dev/null | sed -n 's/^[0-9]*: \(10DE:[^ ]*\) .*/\1/p' | head -1)"
    [ -n "$gpu_id" ] && break
    sleep 0.5
done
if [ -z "$gpu_id" ]; then
    warn "lactd no lista ninguna GPU NVIDIA. Revisá: journalctl -u lactd -b"
    exit 1
fi

if [ ! -s "$REPO_CONFIG" ]; then
    warn "Falta o está vacío $REPO_CONFIG: no toco $SYSTEM_CONFIG."
    exit 1
fi

# La clave de la GPU en el YAML es la única línea "  10DE:...:" con 2 espacios.
repo_id="$(sed -n 's/^  \(10DE:.*\):$/\1/p' "$REPO_CONFIG" | head -1)"
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
content="$(cat "$REPO_CONFIG")"
if [ -n "$repo_id" ] && [ "$repo_id" != "$gpu_id" ]; then
    warn "La curva del repo es de otra GPU ($repo_id); la aplico a esta ($gpu_id)."
    warn "Revisala en la GUI de LACT: estaba pensada para una GTX 1070."
    content="${content//"$repo_id"/"$gpu_id"}"
fi
printf '%s\n' "$content" > "$tmp"

if [ -f "$SYSTEM_CONFIG" ] && ! cmp -s "$tmp" "$SYSTEM_CONFIG"; then
    backup="$SYSTEM_CONFIG.bak-$(date +%Y%m%d-%H%M%S)"
    step "Había otra config: backup en $backup"
    sudo cp -p "$SYSTEM_CONFIG" "$backup"
fi
step "Instalando $SYSTEM_CONFIG..."
if ! sudo install -Dm644 -o root -g root "$tmp" "$SYSTEM_CONFIG" || ! sudo systemctl restart lactd; then
    warn "No se pudo instalar la config o reiniciar lactd. Revisá: journalctl -u lactd -b"
    exit 1
fi

# ---------------------------------------------------------------------------
# 6. Estado
# ---------------------------------------------------------------------------
sleep 2
lact cli -g "$gpu_id" stats 2>/dev/null | grep -E 'Temperatures|Fan' | sed 's/^/    /'
step "Listo. La curva la aplica lactd en cada arranque (no depende de Hyprland)."
echo "    Editar la curva:  lact   (GUI -> Thermals)"
echo "    Guardarla al repo: $0 --save"
echo "    Detalles:          $DOTFILES_DIR/docs/nvidia/fan-curve.md"
