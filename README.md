# dotfiles

Config de Hyprland (Legion Pro 7, solo NVIDIA) gestionada con [GNU Stow](https://www.gnu.org/software/stow/).

## Qué incluye

| Carpeta   | Qué configura                                  |
|-----------|-------------------------------------------------|
| `git`     | `~/.gitconfig` (sin datos personales, ver abajo) |
| `kitty`   | Terminal, tema Tokyo Night                       |
| `hypr`    | `hyprland.lua`, `hyprlock`, `hypridle` (generado por `scripts/idle-lock.sh`), `hyprpaper` |
| `waybar`  | Barra superior, una por monitor con [hyprbar](https://github.com/daniel-baf/hyprbar): `full` en horizontal, `compact` en vertical (`SUPER + SHIFT + B` o click derecho en el logo para elegir); módulos en `modules.jsonc`, qué lleva cada barra en `layouts.json` — ver `docs/waybar.md`. Incluye el micrófono de [hyprmic](https://github.com/daniel-baf/hyprmic) (click procesado on/off, click derecho preset, click medio mute, scroll ganancia; `SUPER + F9/F10/F11` procesado/preset/escucharte) |
| `theme`   | Paleta compartida oscura/clara (Tokyo Night / Tokyo Night Day) que importan waybar, swaync, wlogout y walker |
| `walker`  | Launcher (`SUPER + R`)                           |
| `swaync`  | Notificaciones                                   |
| `wlogout` | Menú de apagado/logout (`SUPER + M`)             |
| `sddm`    | Tema de la pantalla de login (`tokyo-night`), no va con Stow: `install.sh` lo copia a `/usr/share/sddm/themes/` |
| `legion`  | Térmica de la Legion Pro 5 16ARX8 (TLP + driver de fans + curva custom + APST del NVMe), no va con Stow: `install.sh` pregunta y corre `legion/install-legion-thermal.sh` — diagnóstico completo en `docs/legion/thermal.md` |
| `nvidia`  | Curva de ventiladores de la GPU NVIDIA de escritorio con [LACT](https://github.com/ilya-zlobintsev/LACT) (`nvidia/lact/config.yaml`), no va con Stow: `install.sh` pregunta y corre `nvidia/install-lact.sh`, que la copia a `/etc/lact/`; `nvidia/install-lact.sh --save` trae al repo lo que cambies en la GUI — detalles en `docs/nvidia/fan-curve.md` |
| `wallpapers` | Wallpaper por defecto (`wallpaper.jpg`), no va con Stow: `install.sh` lo copia a `~/Pictures/wallpapers/` solo si no tenés uno |
| `claude`  | Skills de Claude Code (`~/.claude/skills/`), p.ej. `caveman` (modo de respuestas comprimido) |
| `caveman` | El mismo modo "caveman", pero para Codex CLI (`~/.codex/AGENTS.md`), OpenCode (`~/.config/opencode/AGENTS.md`) y Antigravity CLI (`~/.gemini/GEMINI.md`) -- gateado para que solo se active si lo pedís en la conversación, ya que esas herramientas no tienen sistema de skills bajo demanda como Claude Code |

## Uso en una PC nueva

```bash
git clone <url-de-este-repo> ~/dotfiles
cd ~/dotfiles
./install.sh
```

`install.sh` instala los paquetes que faltan (repos oficiales + AUR vía `paru`),
aplica los symlinks con Stow, y pide interactivamente tu nombre/email de git
y genera una key SSH nueva (`~/.ssh/id_ed25519_personal`) — nada de eso queda
guardado en este repo.

Después de correrlo: **cerrá sesión y volvé a entrar a Hyprland** (el cambio de
`hyprland.conf` a `hyprland.lua` no se aplica con `hyprctl reload`).

## Tema: oscuro, claro y vidrio

Botón en la punta derecha de waybar (dentro del engranaje de ajustes rápidos)
pasa por tres modos: oscuro (Tokyo Night) → claro (Tokyo Night Day) → vidrio
(translúcido con blur, `theme/glass.css`) → oscuro. Se aplica a waybar,
swaync, wlogout, walker, los bordes de ventana de Hyprland y kitty (esto
último solo a ventanas nuevas; en vidrio kitty usa el tema oscuro). Directo a
un modo: `~/.config/hypr/scripts/toggle-theme.sh dark|light|glass`.

El modo vive en `~/.local/state/rice/theme` (de la máquina, fuera del repo;
lo leen `theme-mode.sh` y sus usuarios) y `gsettings
org.gnome.desktop.interface color-scheme` se mantiene en sincronía para las
apps (`prefer-light` en claro, `prefer-dark` en oscuro y vidrio). Todo lo
demás lo reaplica `~/.config/hypr/scripts/apply-theme.sh` (idempotente,
también corre solo en cada arranque de Hyprland para que los bordes de
ventana no vuelvan a oscuro en cada relogin).

El vidrio es el blur de Hyprland detrás de esas capas (`hl.layer_rule`
"rice-glass-blur" en `hyprland.lua`) con un fondo al 38 % y sombra en el
texto (`text_shadow_color`, transparente en los otros dos modos). Para más o
menos vidrio, cambiá el alfa de `window_bg_color` en `glass.css`.

GTK 4.24 trae un protocolo (`ext-background-effect`) con el que la app le
dice a Hyprland qué zona desenfocar; si la app lo activa, Hyprland ignora el
blur de la regla de capa. walker lo pide él mismo con `backdrop-filter` en
su tema. swaync nunca pide zona, así que arranca con
`GDK_WAYLAND_DISABLE=ext_background_effect_manager_v1` (en `hyprland.lua` y
en el drop-in `swaync/.config/systemd/user/swaync.service.d/glass-blur.conf`
para cuando lo levanta D-Bus) y le aplica la regla. Waybar es GTK 3 y no
tiene el problema.

De paso, ese mismo script arregla que Chrome (y cualquier app GTK) detecte
mal `prefers-color-scheme` en modo "system": sin `~/.config/gtk-{3,4}.0/settings.ini`
(que no existe por defecto en Hyprland, sin xsettings daemon), GTK nunca se
enteraba del modo oscuro aunque gsettings estuviera bien. `apply-theme.sh`
genera esos `settings.ini` a mano y los mantiene sincronizados con el toggle.

## Por qué `[user]` no está en `git/.gitconfig`

`git/.gitconfig` incluye `~/.gitconfig.local`, un archivo que vive **fuera**
de este repo y que `install.sh` genera en cada máquina. Así el repo se puede
hacer público (o subir como gist) sin filtrar tu nombre/email real.
