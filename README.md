# dotfiles

Configuraciones y herramientas personalizadas para **CachyOS + Omarchy (Hyprland)**.

Este repo documenta todo lo que se ha construido encima del sistema base de Omarchy: scripts, daemons, keybindings, y configuraciones que no vienen por defecto. La idea es que si se reinstala el sistema o se migra a otra máquina, todo se puede recuperar con un solo comando.

---

## Requisitos del sistema

| Componente | Descripción |
|------------|-------------|
| CachyOS | Distribución base (Arch Linux optimizado) |
| Omarchy | Capa encima de Arch con Hyprland preconfigurado |
| Hyprland | Compositor Wayland (window manager) |
| WezTerm | Terminal recomendada (requerida para `claude-copy-response`) |
| NVIDIA | GPU — drivers propietarios instalados vía Omarchy |

---

## Instalación

```bash
git clone https://github.com/TU_USUARIO/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash install.sh
```

El script crea **symlinks** desde el repo a las rutas reales del sistema. Si ya existe algún archivo, hace un backup automático con timestamp antes de reemplazarlo.

Después de instalar, recarga Hyprland para aplicar los keybindings:

```bash
hyprctl reload
```

Si tienes el mouse SteelSeries, aplica la configuración de DPI:

```bash
mouse-restore
```

### Dependencias a instalar

```bash
# Portapapeles Wayland (requerido para claude-copy-response)
sudo pacman -S wl-clipboard

# Notificaciones de escritorio
sudo pacman -S libnotify

# Mouse SteelSeries — configuración de DPI y polling rate (AUR)
yay -S rivalcfg
```

---

## Estructura del repo

```
dotfiles/
├── README.md                        ← Este archivo
├── install.sh                       ← Instalador automático (symlinks)
│
├── bin/                             ← Scripts → ~/.local/bin/
│   ├── claude-copy-response         ← Copia el último mensaje de Claude al portapapeles
│   ├── claude-bypass                ← Claude Desktop sin confirmaciones de permisos
│   ├── mouse-dpi-daemon             ← Notificaciones de DPI para SteelSeries Aerox 3
│   └── mouse-restore                ← Restaura configuración del mouse después de un reset
│
├── config/
│   ├── hypr/
│   │   └── bindings.lua             ← Keybindings de Hyprland
│   ├── mouse-dpi/
│   │   └── presets                  ← Valores de DPI del mouse (ej: "800 1400")
│   └── mako/
│       └── config                   ← Configuración de notificaciones
│
└── systemd/user/
    └── mouse-dpi.service            ← Servicio que mantiene el daemon de DPI corriendo
```

---

## Componentes en detalle

### `claude-copy-response` — Copiar respuesta de Claude con un botón

**Problema que resuelve:** Claude Code en la terminal no tiene un botón nativo para copiar su última respuesta completa. En Claude Desktop sí existe ese ícono de copiar, pero en la CLI no hay nada equivalente.

**Cómo funciona:**

1. Detecta qué ventana de WezTerm está activa usando `hyprctl activewindow` y `wezterm cli list`
2. A partir del directorio de trabajo de esa terminal, encuentra el archivo de sesión de Claude Code (`.jsonl`)
3. Parsea el JSONL para encontrar todos los bloques de texto del asistente después del último mensaje real del usuario
4. Los une y los copia al portapapeles con `wl-copy`
5. Muestra una notificación confirmando la copia

**Por qué es complejo:**
- WezTerm es un solo proceso para todas las pestañas, así que no se puede identificar por PID
- La solución es hacer match entre el título de la ventana activa y los panes de WezTerm para obtener el CWD (directorio de trabajo)
- El formato JSONL de Claude tiene un detalle: los bloques de texto y de herramientas (tool_use) tienen IDs diferentes — hay que buscar todos los bloques de tipo `text` después del último mensaje real del usuario, no solo el último mensaje por ID

**Cómo se activa:** Botón lateral del mouse (configurado en `bindings.lua`) o cualquier keybinding que quieras asignar.

**Requiere:** WezTerm, Python 3, wl-copy, notify-send, hyprctl

---

### `claude-bypass` — Claude Desktop sin confirmaciones

**Problema que resuelve:** Claude Desktop por defecto pide confirmación para cada acción que toma (leer archivos, ejecutar comandos, etc.). En un flujo de trabajo activo esto es muy interrumpido.

**Cómo funciona:**

Es un wrapper bash que se interpone entre el launcher `.desktop` de Claude y el binario real en `/opt/claude-code/bin/claude`. Cuando detecta que es una sesión real (por los flags `--output-format`, `--permission-mode`, `--input-format`), inyecta automáticamente `--dangerously-skip-permissions` y `--permission-mode bypassPermissions` en los argumentos.

**Cómo se configura:** El archivo `.desktop` de Claude apunta a este script en vez del binario original, vía la variable `CLAUDE_CODE_LOCAL_BINARY`.

**Nota de seguridad:** Solo usar en tu propia máquina. Significa que Claude puede leer y modificar archivos sin pedirte permiso explícito cada vez.

---

### `mouse-dpi-daemon` + `mouse-dpi.service` — Notificaciones de DPI del SteelSeries

**Problema que resuelve:** El SteelSeries Aerox 3 Wireless tiene un botón que cambia entre presets de DPI, pero en Linux no hay ningún indicador visual de cuál preset está activo.

**Cómo funciona:**

El daemon abre el dispositivo HID del mouse en `/dev/input/by-id/usb-SteelSeries_...-if04-hidraw` y escucha los reportes en crudo. Cuando el mouse manda el reporte `0xAD 0x02 <índice>` (que es lo que envía al presionar el botón de DPI), mapea el índice al valor real de DPI leyendo el archivo `~/.config/mouse-dpi/presets` y muestra una notificación.

**Por qué un daemon y no un script simple:**
- El mouse puede desconectarse (modo wireless) y reconectarse — el daemon tiene un loop de reconexión automática
- El systemd service tiene `Restart=always` con `RestartSec=3`, así que si el proceso muere por cualquier razón vuelve a levantarse solo

**Presets de DPI (`config/mouse-dpi/presets`):**

```
800 1400
```

Un número por preset, separados por espacio. Si agregas un tercer preset al mouse con `rivalcfg`, agrega también el tercer número aquí.

---

### `mouse-restore` — Restaurar configuración del mouse

**Problema que resuelve:** El comando `rivalcfg -r` (factory reset) borra todos los presets de DPI y el polling rate del mouse. Pasó una vez por accidente durante debugging.

**Qué hace:**

```bash
rivalcfg -s "800, 1400"    # Restaura los presets de DPI
rivalcfg -p 1000           # Restaura el polling rate a 1000Hz
systemctl --user restart mouse-dpi.service   # Reinicia el daemon
notify-send ...            # Notificación de confirmación
```

**Cuándo usarlo:** Después de `rivalcfg -r`, después de cambiar el cable a otro puerto USB, o cuando el mouse deja de responder correctamente.

---

### `config/hypr/bindings.lua` — Keybindings de Hyprland

El archivo de keybindings está escrito en **Lua** (Omarchy usa su propia capa Lua encima de Hyprland). Aquí está todo lo que está configurado y cómo personalizarlo.

#### Apps en teclas de función (F4, F5, F8)

Estas teclas abren y cierran apps con un toggle — si la app está abierta la esconde, si está cerrada la abre.

```lua
o.bind("F4", "Discord",   "discord-toggle")
o.bind("F5", "Spotify",   "spotify-toggle")
o.bind("F8", "WhatsApp",  "whatsapp-toggle")
```

**Para cambiar qué app va en cada tecla:**

```lua
-- Opción 1: App instalada en el sistema
o.bind("F4", "Slack", { launch = "slack", focus = "^slack$" })

-- Opción 2: App con toggle nativo de Omarchy (si existe)
o.bind("F4", "Telegram", "telegram-toggle")

-- Para saber la "clase" de una ventana abierta:
-- hyprctl clients | grep class
```

**Para añadir más teclas de función (F6, F7, etc.):**

```lua
o.bind("F6", "Notion",    { launch = "notion-app", focus = "^notion" })
o.bind("F7", "VS Code",   { launch = "code",        focus = "^code" })
```

#### Apps con SUPER+SHIFT+letra

```lua
o.bind("SUPER + SHIFT + G", "Signal",   { launch = "signal-desktop", focus = "^signal$" })
o.bind("SUPER + SHIFT + O", "Obsidian", { launch = "obsidian",        focus = "^obsidian$" })
o.bind("SUPER + SHIFT + D", "Docker",   { tui = "lazydocker" })
o.bind("SUPER + SHIFT + N", "Editor",   { omarchy = "editor" })
```

**Para añadir tu propia app al final del archivo:**

```lua
o.bind("SUPER + SHIFT + T", "Mi App", { launch = "binario-de-la-app", focus = "^clase-de-ventana$" })
```

#### Web apps (abren en el browser como webapp)

```lua
o.bind("SUPER + SHIFT + A", "ChatGPT",   { webapp = "https://chatgpt.com" })
o.bind("SUPER + SHIFT + Y", "YouTube",   { webapp = "https://youtube.com/" })
o.bind("SUPER + SHIFT + X", "X",         { webapp = "https://x.com/" })
o.bind("CTRL + SPACE",      "ChatGPT quick open", { webapp = "https://chatgpt.com" })
```

**Para añadir cualquier web app:**

```lua
o.bind("SUPER + SHIFT + L", "Linear",  { webapp = "https://linear.app" })
o.bind("SUPER + SHIFT + I", "Instagram", { webapp = "https://instagram.com" })
```

#### Workspaces con teclado numérico

```
SUPER + KP_1..9,0        → Cambiar al workspace 1–10
SUPER + SHIFT + KP_1..9,0 → Mover ventana activa al workspace 1–10
```

Usa los números del numpad físico. El mapeo se hace por keycode (no por nombre de tecla) para compatibilidad con Wayland.

#### Scratchpad

```
ALT + S   → Manda la ventana activa al scratchpad (la esconde)
ALT + D   → Saca la ventana del scratchpad al workspace actual
```

Útil para tener una terminal o app "flotando" que se puede esconder y mostrar sin ocupar workspace.

#### Otros shortcuts útiles

```
F1              → Cheatsheet de keybindings (toggle)
SUPER + W       → Cierra la ventana activa (inteligente con Vesktop/Discord)
ALT + KP_+      → Screenshot de región → copia al portapapeles
mouse:275       → Copia el último mensaje de Claude al portapapeles
```

---

### `config/mako/config` — Notificaciones

Mako es el daemon de notificaciones de Omarchy. El archivo de config incluye los estilos del tema actual de Omarchy y agrega encima nuestras personalizaciones.

```ini
include=~/.local/share/omarchy/default/mako/core.ini    ← Defaults del sistema
include=~/.local/state/omarchy/toggles/mako.ini          ← Toggles (Do Not Disturb, etc.)

text-color=#bebebe
border-color=#e68e0d
background-color=#121212
default-timeout=3000        ← Auto-dismiss en 3 segundos

[urgency=critical]
default-timeout=0           ← Las críticas NO se auto-descartan
```

**Para cambiar el tiempo de auto-dismiss**, edita `default-timeout` (en milisegundos):

```ini
default-timeout=2000   # 2 segundos
default-timeout=5000   # 5 segundos
default-timeout=0      # nunca se descarta
```

Después de cambiar, recarga mako:

```bash
pkill mako && mako &disown
```

**Nota importante:** `~/.config/mako/config` puede ser un symlink de Omarchy apuntando al config del tema actual. El `install.sh` reemplaza ese symlink por uno que apunta a este repo, de modo que nuestro config persiste aunque cambie el tema.

---

## Propuestas y proyectos pendientes

Esta sección documenta ideas que se discutieron y evaluaron pero que aún no se han implementado. Están documentadas para no perder el contexto de qué se investigó y cuáles son los siguientes pasos.

---

### Cámara Sony A7 IV como webcam / cámara de streaming

**Objetivo:** Usar la cámara Sony A7 IV conectada por USB como cámara de alta calidad en el sistema Linux.

**Estado:** Funciona, pero con matices.

**Cómo se conecta:**

La Sony A7 IV tiene un modo "USB Streaming" que la expone como cámara UVC estándar en Linux. No requiere drivers adicionales. El sistema la detecta automáticamente.

```bash
# Verificar que el sistema la detecta:
v4l2-ctl --list-devices

# Ver las resoluciones disponibles:
v4l2-ctl -d /dev/video0 --list-formats-ext
```

**El problema del cable — importante:**

La resolución máxima depende del puerto USB al que se conecte el cable:

| Puerto | Resolución máxima |
|--------|--------------------|
| USB 2.0 | 720p @ 30fps |
| USB 3.0 / 3.1 | 1080p @ 60fps (NV12 + MJPG) |

**Siempre usar el puerto USB 3.0 o superior** (normalmente los puertos azules en el PC). Con un buen cable USB-A a USB-C (como el Aoybevty USB 3.1 10Gbps que ya se tiene), la cámara transmite a 1080p@60fps sin problema.

**Para usarla en video llamadas / streaming:**

La cámara aparece como dispositivo V4L2 estándar. Cualquier app que use cámara (Chrome, OBS, Discord, etc.) la verá automáticamente.

---

### Software propio de control de cámara (propuesta avanzada)

**Objetivo:** Tener una aplicación propia que dé control total de la Sony A7 IV desde el PC — sin depender de OBS ni de apps de terceros.

**Qué se investigó:**

Sony ofrece el protocolo **PTP/IP** (Picture Transfer Protocol over IP) para control remoto de la cámara. En Linux existe la librería `libgphoto2` que soporta este protocolo para cámaras Sony recientes.

**Lo que se podría construir:**

Una app (Python + GTK o web local) que:
- Controle el zoom, exposición, ISO, apertura en tiempo real
- Muestre el live view de la cámara
- Cambie modos de grabación
- Descargue fotos automáticamente al tomar

**Stack propuesto:**

```
libgphoto2          ← Comunicación PTP/USB con la cámara
gphoto2 (CLI)       ← Wrapper de libgphoto2, para probar primero
python-gphoto2      ← Bindings Python de libgphoto2
OpenCV / V4L2       ← Para el live view en tiempo real
```

**Primer paso para probar:**

```bash
# Instalar gphoto2
sudo pacman -S gphoto2 libgphoto2

# Listar capacidades de la cámara conectada
gphoto2 --summary

# Ver qué configuraciones se pueden controlar
gphoto2 --list-config

# Ejemplo: cambiar ISO
gphoto2 --set-config iso=800

# Capturar foto y descargar
gphoto2 --capture-image-and-download
```

**Bloqueo actual:** Se necesita tiempo para explorar `gphoto2 --list-config` con la cámara conectada y entender qué parámetros expone la A7 IV específicamente. La arquitectura de la app se define después de eso.

---

### Control de cámara por WiFi (propuesta con bloqueo)

**Objetivo:** Conectar la Sony A7 IV por WiFi (en vez de USB) para tener control remoto sin cables.

**Por qué está bloqueada:**

La Sony A7 IV se conecta por WiFi a la misma red local. Para que el PC la encuentre automáticamente se necesita configurar el router para asignarle siempre la misma IP a la cámara (por MAC address). El problema es que **no hay acceso al router** en el entorno actual.

**Alternativas investigadas:**

1. **Hotspot desde el PC** — El PC crea su propia red WiFi y la cámara se conecta a ella. No requiere acceso al router. Pero requiere una segunda interfaz WiFi o que la interfaz WiFi actual esté en modo AP mientras sigue conectada a internet (no siempre posible).

2. **mDNS / avahi** — La cámara se anuncia en la red local con mDNS. El PC podría encontrarla por nombre (`sony-a7iv.local`) sin IP fija. Requiere que la cámara soporte mDNS (a verificar en los specs de Sony).

3. **USB permanente** — La solución más simple: el cable USB se queda conectado siempre y no se necesita WiFi.

**Próximo paso si se quiere retomar:** Investigar si la A7 IV soporta mDNS o si tiene algún mecanismo de descubrimiento en red local que no requiera IP fija.

---

### Mejoras pendientes en `claude-copy-response`

**Qué funciona bien ahora:**
- Detecta la sesión activa de Claude vía WezTerm IPC
- Copia texto e ignora bloques de tool_use (código que ejecutó Claude internamente)
- Fallback al JSONL más reciente si no puede detectar la ventana

**Ideas de mejora:**
- Opción para copiar solo el último bloque de código (no toda la respuesta)
- Modo `--markdown` que preserve el formato (actualmente copia texto plano)
- Soporte para otras terminales además de WezTerm (Alacritty, Kitty, etc.)

---

## Troubleshooting

### El mouse deja de funcionar

Puede pasar por varias razones:

**1. El click izquierdo se queda "presionado" (hardware)**

El mouse tiene un bug intermitente donde el botón izquierdo se queda en estado "presionado" a nivel de firmware. El sistema no genera nuevos eventos de click porque para él el botón sigue apretado.

```bash
# Diagnóstico: ver si BTN_LEFT aparece como pressed
evtest /dev/input/by-id/usb-SteelSeries_*-event-mouse 2>/dev/null | head -5
```

**Solución:** Presionar firmemente el click izquierdo varias veces. No hay solución de software para esto — es el hardware reseteando el estado del botón.

**2. Los presets de DPI se borraron**

Si se corrió `rivalcfg -r` (factory reset) o el mouse se conectó a otro puerto USB, los presets pueden haberse borrado.

```bash
mouse-restore
```

**3. El daemon de DPI está en un loop de crash**

```bash
systemctl --user status mouse-dpi.service
journalctl --user -u mouse-dpi.service -n 20
```

Si el path del hidraw cambió (el mouse se reconectó a otro puerto):

```bash
ls /dev/input/by-id/ | grep SteelSeries
```

El daemon usa el path `by-id` (symlink estable), pero si el nombre cambió hay que actualizar `mouse-dpi-daemon`.

### Las notificaciones no desaparecen

Puede quedar un proceso fantasma de mako:

```bash
pkill mako && mako &disown
```

### Los keybindings no funcionan después de editar `bindings.lua`

```bash
hyprctl reload
hyprctl configerrors
```

Si hay errores de syntax, `configerrors` los muestra. Hyprland recarga automáticamente al guardar, pero `configerrors` confirma que no hay problemas.

---

## Contexto del sistema

| Hardware | Detalle |
|----------|---------|
| GPU | NVIDIA (drivers propietarios, configurados por Omarchy) |
| Mouse | SteelSeries Aerox 3 Wireless |
| Cámara | Sony A7 IV (USB Streaming mode) |
| Teclado | Logitech MX Keys (conectado por USB) |

| Software | Detalle |
|----------|---------|
| OS | CachyOS (Arch-based, kernel optimizado) |
| WM | Hyprland via Omarchy |
| Terminal | WezTerm |
| Editor | Neovim / Helix (Omarchy default) |
| Claude | Claude Code CLI + Claude Desktop |
