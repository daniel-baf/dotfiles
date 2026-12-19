# Waybar: una barra por monitor

La barra la arma [hyprbar](https://github.com/daniel-baf/hyprbar), que corre como daemon desde el autostart
de Hyprland (`hyprbar daemon`). Pregunta a Hyprland qué monitores hay, le da a cada uno un layout y relanza
Waybar con la config generada en `~/.local/state/hyprbar/config.jsonc`. Al conectar, desconectar o rotar un
monitor la vuelve a armar sola.

## Archivos

| Archivo                          | Qué tiene                                                              |
|----------------------------------|-------------------------------------------------------------------------|
| `waybar/.config/waybar/modules.jsonc` | La definición de **todos** los módulos (y de los grupos desplegables) |
| `waybar/.config/waybar/layouts.json`  | Qué módulos lleva cada barra (`full`, `compact`) y las opciones comunes |
| `waybar/.config/waybar/style.css`     | Estilos; `window#waybar.hyprbar-compact` apunta solo a la barra compacta |
| `waybar/.config/waybar/config.jsonc`  | Respaldo para `waybar` a secas (una barra `full` en todos los monitores) |

Lo que elegís por monitor queda en `~/.local/state/hyprbar/state.json`, fuera del repo: es de cada máquina.
Se guarda por la descripción del monitor (marca, modelo y serie), así que sigue valiendo si lo cambiás de puerto.

## Layouts

- **full** (horizontal): logo, workspaces, título de ventana · música, fecha y hora · sistema, volumen,
  micrófono, batería, ajustes rápidos, notificaciones, tray.
- **compact** (vertical): sin título de ventana ni música, solo la hora (la fecha en el tooltip), menos aire.

Automático: monitores rotados (`transform` 1/3/5/7) → `compact`, el resto → `full`.

## Elegir a mano

- `SUPER + SHIFT + B`, o click derecho en el logo: menú de walker con cada monitor, el módulo de batería y
  "volver todo a automático".
- Desde la terminal:

  ```sh
  hyprbar list                 # monitor, layout y si es auto o manual
  hyprbar set DP-3 full        # o una parte de la descripción: hyprbar set vg24v full
  hyprbar set DP-3 none        # sin barra en ese monitor
  hyprbar set DP-3 auto        # volver a automático
  hyprbar battery auto|on|off  # batería: auto = solo si la máquina tiene batería
  ```

## Grupos

- **Sistema** (`group/system`): se ve la GPU (temperatura; color de aviso a 75 °C y 85 °C). Al pasar el
  mouse se despliegan CPU y RAM, que también cambian de color al 70/90 % y 80/90 %.
- **Ajustes rápidos** (`group/quick`): el engranaje despliega el bloqueo automático y el tema claro/oscuro.

## Iconos

Son glifos de Nerd Font (`FiraCode Nerd Font`). **No los pegues a mano como carácter**: algunos editores y
pipes descartan ese rango de Unicode y el módulo queda sin icono (así se perdieron los originales). En los
scripts usá escapes (`$'\U000F08AE'` en Bash); en `modules.jsonc`, escribilos con un script:

```sh
python -c "print(chr(0xF0EE0))"   # nf-md-cpu_64_bit; buscá nombres en https://www.nerdfonts.com/cheat-sheet
```
