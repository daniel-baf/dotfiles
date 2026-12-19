-- ~/.config/hypr/hyprland.lua — gestionado desde ~/dotfiles (Stow)
-- Legion Pro 7 Gen 8, solo NVIDIA (RTX 4060), Hyprland 0.56+
-- Ver docs/hyprland/instalacion.md (paso 9 y siguientes) para el porqué de cada bloque.

------------------------------
---- VARIABLES DE ENTORNO ----
------------------------------

-- Obligatorias para que Wayland use bien la GPU NVIDIA (sin iGPU, no hay PRIME offload)
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("GBM_BACKEND", "nvidia-drm")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("WLR_NO_HARDWARE_CURSORS", "1")
hl.env("NVD_BACKEND", "direct")

-- Cursor
hl.env("XCURSOR_THEME", "breeze-dark")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "breeze-dark")
hl.env("HYPRCURSOR_SIZE", "24")

-- Qt siguiendo el theme oscuro del sistema (sin Kvantum, sin GTK_THEME forzado)
hl.env("QT_QPA_PLATFORMTHEME", "gtk2")

-- Apps Electron (VSCode, Cursor, ...) en Wayland nativo, global: sin esto
-- corren por XWayland, que no soporta el scale 1.25 fraccional del eDP y se
-- ven borrosas (renderizan a 1x y Hyprland estira el buffer). Es el mismo fix
-- que chrome-flags.conf / spotify-launcher.conf, pero de una sola línea para
-- todo Electron (la variable es oficial desde Electron 28; "auto" cae a X11
-- si no hay Wayland). Las apps Chromium/CEF puras NO leen esta variable y
-- siguen necesitando su archivo de flags aparte.
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Steam (y cualquier app sin soporte Wayland) corre por XWayland, que no
-- entiende el scale 1.25 fraccional del eDP: Hyprland reescala su buffer
-- por software y sale borroso. force_zero_scaling hace que XWayland les
-- diga a esas apps que la pantalla es 1x (nítido, sin reescalado), a costa
-- de que se vean físicamente chicas si la app no compensa por su cuenta --
-- por eso Steam se lanza con STEAM_FORCE_DESKTOPUI_SCALING=1.25 (ver
-- bash/.bashrc y steam/.local/share/applications/steam.desktop) para que
-- compense el tamaño. Probado en vivo con hyprctl eval antes de fijarlo acá:
-- ni STEAM_FORCE_DESKTOPUI_SCALING solo ni xwayland.use_nearest_neighbor
-- solo arreglaban el blur, hacía falta esta combinación.
hl.config({
    xwayland = {
        force_zero_scaling = true,
    },
})

------------------
---- MONITOR -----
------------------

-- El layout de monitores NO se define acá: lo escribe nwg-displays (SUPER+P)
-- en ~/.config/hypr/monitors.lua (archivo local de cada máquina, fuera del
-- repo) y este require lo carga. Al pulsar Apply, nwg-displays reescribe ese
-- archivo y Hyprland lo recarga solo. Sin el require, Apply escribe un
-- archivo que nadie lee y no pasa nada (ni posiciones ni mirror).
-- Fallback genérico (clon fresco sin monitors.lua todavía): todas las
-- salidas con su modo preferido. El primer Apply de nwg-displays genera el
-- archivo real de la máquina.
-- Nota del panel del Legion (eDP-1, 2560x1600): en la GUI usar scale 1.25,
-- no 1.2 -- 2560/1.2 = 2133.33 px lógicos (no enteros) -> Hyprland lo
-- rechaza y aplica 1.25 (2048x1280, entero) solo, avisando en cada arranque.
if not pcall(require, "monitors") then
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
end

---------------------
---- MY PROGRAMS ----
---------------------

local mainMod     = "SUPER"
local terminal    = "kitty"
local fileManager = "nautilus"
local fileManagerCli = "ranger"
local menu        = "walker"

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    -- hyprbar: una barra de Waybar por monitor (full en horizontal, compact en
    -- vertical, elegible con SUPER+SHIFT+B) y la rearma al conectar/rotar monitores;
    -- sin hyprbar instalado (o si falla al arrancar) queda waybar a secas
    hl.exec_cmd("pkill waybar; hyprbar daemon || waybar")
end)
hl.on("hyprland.start", function()
    -- hyprscreen: brillo y luz azul con horarios (Waybar custom/hyprscreen, app: hyprscreen-gui)
    hl.exec_cmd("hyprscreen daemon")
end)
hl.on("hyprland.start", function()
    -- hyprmic: EasyEffects en modo servicio con el preset del micro (Waybar custom/hyprmic)
    hl.exec_cmd("hyprmic start")
end)
hl.on("hyprland.start", function()
    -- hypridle con el tiempo de bloqueo elegido en Waybar (custom/idle)
    hl.exec_cmd("~/.config/hypr/scripts/idle-lock.sh apply")
end)
hl.on("hyprland.start", function()
    -- El paquete de hyprpaper instalado no aplica el wallpaper si se declara
    -- en hyprpaper.conf (bug: "preload" por IPC falla y las directivas del
    -- config se leen antes de que el output esté listo). Por eso se lanza
    -- hyprpaper solo con IPC activado y se manda "wallpaper" por hyprctl
    -- con reintentos hasta que el socket IPC responde. Ver hyprpaper.conf.
    hl.exec_cmd([[
        pkill hyprpaper
        hyprpaper -c ~/.config/hypr/hyprpaper.conf &
        for i in $(seq 1 20); do
            hyprctl hyprpaper wallpaper ",$HOME/Pictures/wallpapers/wallpaper.jpg" >/dev/null 2>&1 && break
            sleep 0.3
        done
    ]])
end)
hl.on("hyprland.start", function()
    -- GTK 4.24 le dice a Hyprland que swaync maneja su propio blur
    -- (ext-background-effect) y nunca lo pide, así que Hyprland ignora el blur
    -- de la regla "rice-glass-blur". Sin ese protocolo, la regla vuelve a
    -- aplicar. Mismo arreglo para cuando lo levanta systemd (D-Bus):
    -- swaync/.config/systemd/user/swaync.service.d/glass-blur.conf
    hl.exec_cmd("GDK_WAYLAND_DISABLE=ext_background_effect_manager_v1 swaync")
end)
hl.on("hyprland.start", function()
    -- walker (SUPER+R) necesita elephant corriendo de fondo como backend de datos
    -- (paquetes AUR: elephant-bin, elephant-desktopapplications-bin, elephant-calc-bin,
    --  elephant-runner-bin, elephant-files-bin — instalados por install.sh)
    -- ~/.config/elephant/elephant.toml (paquete stow "elephant") desactiva el
    -- auto_detect_launch_prefix: sin eso, elephant envuelve cada app con
    -- "systemd-run --user", que sin UWSM no hereda WAYLAND_DISPLAY/XDG_RUNTIME_DIR/
    -- PATH -- las apps abrían pero sin audio (les pasaba a Spotify, Discord, etc.)
    --
    -- Corre como servicio de systemd --user (unit en
    -- ~/.config/systemd/user/elephant.service, paquete stow "elephant") en
    -- vez de proceso suelto: si se cae (pasó varias veces) se reinicia solo
    -- (Restart=on-failure) y queda log real en
    -- "journalctl --user -u elephant.service" para diagnosticar la próxima.
    --
    -- El historial de portapapeles que se ve en Walker (":") lo guarda
    -- elephant en su propio archivo (~/.cache/elephant/clipboard.gob) --
    -- NO usa cliphist pese a lo que decía este comentario antes -- así que
    -- para que no persista de una sesión a otra hay que borrar ESE archivo
    -- (con el servicio parado, para no pisarlo mientras escribe) antes de
    -- levantarlo de nuevo.
    --
    -- Antes de levantarlo se exportan las variables de hl.env al entorno de
    -- systemd --user / D-Bus: elephant hereda ESE entorno (no el de Hyprland)
    -- y se lo pasa a todo lo que se abre desde Walker. Hyprland solo exporta
    -- WAYLAND_DISPLAY/XDG_CURRENT_DESKTOP/etc. por su cuenta; sin
    -- XDG_SESSION_TYPE=wayland, Chrome y Firefox (libwebrtc) no usan el
    -- portal/PipeWire para compartir pantalla y caen a captura X11 por
    -- XWayland -> en Meet se comparte una pantalla negra. Lo mismo con
    -- ELECTRON_OZONE_PLATFORM_HINT (Electron por XWayland, borroso) y las
    -- variables de NVIDIA/cursor.
    hl.exec_cmd("dbus-update-activation-environment --systemd XDG_SESSION_TYPE LIBVA_DRIVER_NAME GBM_BACKEND __GLX_VENDOR_LIBRARY_NAME WLR_NO_HARDWARE_CURSORS NVD_BACKEND XCURSOR_THEME XCURSOR_SIZE HYPRCURSOR_THEME HYPRCURSOR_SIZE QT_QPA_PLATFORMTHEME ELECTRON_OZONE_PLATFORM_HINT; systemctl --user daemon-reload; systemctl --user stop elephant.service; rm -f ~/.cache/elephant/clipboard.gob; systemctl --user start elephant.service")
end)
hl.on("hyprland.start", function()
    -- servicio de walker: precarga la ventana para que SUPER+R la muestre al instante
    hl.exec_cmd("pkill -f 'walker --gapplication-service'; walker --gapplication-service")
end)
hl.on("hyprland.start", function()
    -- ícono de red en la bandeja (tray de waybar) para conectarse a redes WiFi nuevas
    hl.exec_cmd("pkill nm-applet; nm-applet --indicator")
end)
hl.on("hyprland.start", function()
    -- ícono de bluetooth en la bandeja (tray de waybar), único indicador
    -- (sin módulo duplicado en waybar): click muestra dispositivos/acciones,
    -- igual que nm-applet para wifi
    hl.exec_cmd("pkill blueman-applet; blueman-applet")
end)
hl.on("hyprland.start", function()
    -- Agente de polkit: el diálogo de contraseña cuando una app GUI necesita
    -- permisos (montar discos, gparted, ...). En Hyprland no lo lanza nadie
    -- solo -- sin esto, esas apps fallan en silencio.
    hl.exec_cmd("pkill -f polkit-kde-authentication-agent-1; /usr/lib/polkit-kde-authentication-agent-1")
end)
hl.on("hyprland.start", function()
    -- Bordes/sombra oscuros o claros según gsettings color-scheme: no
    -- persisten solos entre sesiones (se aplican con hyprctl keyword, no
    -- viven en este archivo), así que hay que reaplicarlos al arrancar.
    -- Reaplica también waybar/swaync/walker con la paleta correcta, así
    -- después de un relogin no hace falta tocar el toggle a mano si ya
    -- estaba en modo claro. Ver ~/dotfiles/hypr/.config/hypr/scripts/.
    hl.exec_cmd("sleep 1; ~/.config/hypr/scripts/apply-theme.sh")
end)

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = 12,
        border_size = 2,
        col = {
            active_border   = { colors = {"rgba(7aa2f7ee)", "rgba(bb9af7ee)"}, angle = 45 },
            inactive_border = "rgba(292e42aa)",
        },
        resize_on_border = true,
        layout = "dwindle",
    },

    decoration = {
        rounding = 10,
        active_opacity   = 1.0,
        inactive_opacity = 0.95,

        shadow = {
            enabled = true,
            range = 4,
            render_power = 3,
            color = 0xee1a1b26,
        },

        -- Blur real detrás de ventanas con opacidad < 1 (kitty, walker, swaync...)
        blur = {
            enabled  = true,
            size     = 6,
            passes   = 3,
            vibrancy = 0.17,
        },
    },

    animations = {
        enabled = true,
    },
})

hl.config({
    dwindle = {
        preserve_split = true,
    },
})

-- Layout de teclado por defecto: "latam" (ES) o "us" (EN) según lo elegido
-- en install.sh, guardado en ~/.config/hypr/.kb_layout (fuera del repo, no
-- gestionado por Stow). SUPER+Espacio alterna entre los dos igual.
local function read_first_line(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local line = f:read("l")
    f:close()
    return line
end
local kbLayout = read_first_line(os.getenv("HOME") .. "/.config/hypr/.kb_layout") or "latam,us"

hl.config({
    input = {
        kb_layout = kbLayout,
        kb_options = "grp:win_space_toggle",
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = true,
        },
    },
})

-- Gesto de 4 dedos en el touchpad para cambiar de workspace
hl.gesture({
    fingers = 4,
    direction = "horizontal",
    action = "workspace",
})

---------------------
---- KEYBINDINGS ----
---------------------

-- Apps
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("wlogout"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock"))
-- Bloqueo automático: activar/desactivar y elegir minutos (también en Waybar)
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.exec_cmd("~/.config/hypr/scripts/idle-lock.sh toggle"))
hl.bind(mainMod .. " + CTRL + L",  hl.dsp.exec_cmd("~/.config/hypr/scripts/idle-lock.sh menu"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd(terminal .. " " .. fileManagerCli))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(terminal .. " btop"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd("hyprbar menu"))  -- qué barra va en cada monitor

-- Focus
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "d" }))

-- Mover ventana (intercambia de lugar con la vecina en esa dirección)
hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.window.move({ direction = "l" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "r" }))
hl.bind(mainMod .. " + SHIFT + up",    hl.dsp.window.move({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "d" }))

-- Mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Workspaces 1-9 y 0 -> 10
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. tostring(i),         hl.dsp.focus({ workspace = tostring(i) }))
    hl.bind(mainMod .. " + SHIFT + " .. tostring(i), hl.dsp.window.move({ workspace = tostring(i) }))
end
hl.bind(mainMod .. " + 0",         hl.dsp.focus({ workspace = "10" }))
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = "10" }))

-- Scroll del mouse cambia de workspace
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e+1" }))

-- Workspace especial (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Pantallas: SUPER+P abre la GUI (nwg-displays) para acomodar/duplicar/
-- extender a mano; SUPER+SHIFT+P alterna directo entre extender y duplicar.
hl.bind(mainMod .. " + P",         hl.dsp.exec_cmd("nwg-displays"))
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd("~/.config/hypr/scripts/toggle-display-mode.sh"))

-- Screenshots (hyprshot)
hl.bind("Print",                hl.dsp.exec_cmd("hyprshot -m output -o ~/Pictures/Screenshots"))
hl.bind(mainMod .. " + Print",   hl.dsp.exec_cmd("hyprshot -m region --clipboard-only"))

-- Multimedia / brillo (funcionan también sobre hyprlock con locked = true)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl s 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 5%-"), { locked = true, repeating = true })

-- Micrófono (hyprmic): SUPER+F9 procesado on/off (para comparar con el micro
-- en crudo), SUPER+F10 siguiente preset, SUPER+F11 escucharte (con auriculares)
hl.bind(mainMod .. " + F9",  hl.dsp.exec_cmd("hyprmic toggle"))
hl.bind(mainMod .. " + F10", hl.dsp.exec_cmd("hyprmic preset next"))
hl.bind(mainMod .. " + F11", hl.dsp.exec_cmd("hyprmic monitor"))
hl.bind("XF86AudioMicMute",  hl.dsp.exec_cmd("hyprmic mute"), { locked = true })

-- Player (playerctl)
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
hl.bind("XF86AudioStop", hl.dsp.exec_cmd("playerctl stop"),       { locked = true })

--------------------------------
---- WINDOWS Y WORKSPACES -----
--------------------------------

-- Blur detrás de las capas del rice (waybar -- sus capas se llaman
-- hyprbar-full/hyprbar-compact con hyprbar --, swaync, walker y wlogout): es
-- lo que hace "vidrio" al modo glass (theme/glass.css, fondo al 38 %). En
-- oscuro/claro los fondos son casi opacos y casi no se nota. ignore_alpha:
-- no desenfoca los huecos transparentes entre las islas de waybar.
hl.layer_rule({
    name  = "rice-glass-blur",
    match = { namespace = "^(waybar|hyprbar-.*|swaync-control-center|swaync-notification-window|walker|logout_dialog)$" },
    blur  = true,
    ignore_alpha = 0.2,
})

-- Ignora eventos de "maximize" de apps (recomendado por el ejemplo oficial de Hyprland)
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})
