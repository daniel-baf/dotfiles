# Curva de ventiladores de la GPU NVIDIA en Hyprland (Wayland) — LACT

> Punto de partida: *"`nvidia-settings` no me deja cambiar la velocidad del
> fan (`Failed to Enable GPU Fan Settings!`), y `sudo nvidia-settings` falla
> con `Authorization required` / `The control display is undefined`."*

Solo para la PC de escritorio (GTX 1070). En la Legion el fan del dGPU lo
maneja el EC: ver `legion/` y `docs/legion/thermal.md`.

## Por qué no `nvidia-settings`

| Intento | Error | Causa |
|---------|-------|-------|
| `nvidia-settings` (usuario) | `Failed to Enable GPU Fan Settings!` | El control de fan va por NV-CONTROL, una extensión de **X11**. En Wayland solo existe el Xwayland de Hyprland, y además `GPUFanControlState` es una escritura privilegiada (root + Coolbits). |
| `sudo nvidia-settings` | `Authorization required, but no authorization protocol specified` + `The control display is undefined` | `sudo` no hereda `DISPLAY`/`XAUTHORITY`: root no puede abrir el display de la sesión. |

Antes este repo lo resolvía con un script root (`nvidia-fan-curve.sh`) +
regla de sudoers + autostart en Hyprland apuntando al Xwayland. Era frágil
(número de display, cookies de X) y se reemplazó por LACT.

## Cómo funciona LACT

[LACT](https://github.com/ilya-zlobintsev/LACT) (paquete `lact`, repos
oficiales) tiene dos partes:

- **`lactd`**: servicio systemd que corre como root desde el arranque. Habla
  con el driver por **NVML** (la misma librería que `nvidia-smi`), no por X,
  así que funciona igual en Wayland, en X11 o sin sesión gráfica. Cada
  `interval_ms` lee la temperatura y ajusta el fan según la curva.
- **`lact`**: la GUI (y `lact cli`). No toca el hardware: le pide los cambios
  a `lactd` por un socket. Pueden usarla los usuarios del grupo `wheel`
  (`admin_group` en la config), sin contraseña.

Toda la configuración vive en `/etc/lact/config.yaml`; `lactd` la escribe
cuando cambiás algo en la GUI y la vuelve a aplicar en cada arranque. Al
parar el servicio, el fan vuelve al control automático del firmware.

## En este repo

| Archivo | Qué es |
|---------|--------|
| `nvidia/lact/config.yaml` | Copia versionada de `/etc/lact/config.yaml` |
| `nvidia/install-lact.sh` | Instalador idempotente (lo ofrece `install.sh`) |

`nvidia/install-lact.sh`:

1. Verifica GPU NVIDIA con driver propietario; en laptops se omite
   (`chassis_type` 8/9/10/14, forzar con `LACT_FORCE=1`).
2. Instala `lact` y habilita `lactd`.
3. Borra la curva vieja (`/usr/local/sbin/nvidia-fan-curve.sh` y
   `/etc/sudoers.d/nvidia-fan-curve`) si sigue instalada, para que no pelee
   con LACT por el fan.
4. Copia `nvidia/lact/config.yaml` a `/etc/lact/config.yaml`. La config está
   indexada por el ID PCI de la GPU (`10DE:1B81-1458:3772-0000:01:00.0` =
   GTX 1070 Gigabyte); si la PC tiene otra GPU, reescribe el ID para que la
   curva aplique igual. Si ya había otra config, deja un
   `config.yaml.bak-<fecha>` al lado.
5. Reinicia `lactd` y muestra temperatura y fan.

## Curva

Interpolada linealmente entre puntos (`mode: curve`, `temperature_key: edge`):

| Temp GPU | Fan |
|----------|-----|
| 40 °C | 30 % |
| 50 °C | 35 % |
| 60 °C | 50 % |
| 70 °C | 75 % |
| 80 °C | 100 % |

`spindown_delay_ms: 5000` espera 5 s antes de bajar el fan y
`change_threshold: 2` ignora cambios de menos de 2 °C, para que no oscile.

## Uso

```bash
lact                               # GUI: elegir la GPU -> Thermals
lact cli stats                     # temperatura, fan y modo actual
nvidia/install-lact.sh --save      # traer al repo la curva editada en la GUI
nvidia/install-lact.sh             # aplicar la curva del repo al sistema
```

Después de `--save`, commiteá `nvidia/lact/config.yaml`.

## Verificación

```bash
systemctl status lactd
lact cli stats | grep -E 'Temperatures|Fan'     # "Fan Control Mode: Curve"
nvidia-smi --query-gpu=temperature.gpu,fan.speed --format=csv
```

## Troubleshooting

- **`lactd no lista ninguna GPU NVIDIA`**: el daemon no levantó o no carga
  NVML. `journalctl -u lactd -b`.
- **La GUI no conecta con el daemon**: tu usuario tiene que estar en `wheel`
  (o cambiar `daemon.admin_group`), y `lactd` tiene que estar activo.
- **El fan no sigue la curva**: revisá que `fan_control_enabled: true` esté
  bajo el ID correcto (`lact cli list`).

## Reversión

```bash
sudo systemctl disable --now lactd   # el fan vuelve al firmware
sudo pacman -Rns lact                # opcional
```
