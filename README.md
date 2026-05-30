# dotfiles

Configuraciones personalizadas para CachyOS + Omarchy (Hyprland).

## Instalación

```bash
git clone https://github.com/TU_USUARIO/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash install.sh
```

El script crea symlinks desde el repo a las rutas correctas del sistema.
Si ya existe algún archivo, lo renombra como `.bak.TIMESTAMP` antes de reemplazarlo.

### Dependencias

```bash
# Portapapeles Wayland
sudo pacman -S wl-clipboard

# Notificaciones
sudo pacman -S libnotify

# Mouse SteelSeries (AUR)
yay -S rivalcfg
```

---

## Qué incluye

### Scripts (`bin/`)

| Script | Ruta final | Qué hace |
|--------|-----------|----------|
| `claude-copy-response` | `~/.local/bin/` | Copia el último mensaje de Claude Code al portapapeles. Detecta automáticamente qué sesión está activa via WezTerm IPC. |
| `claude-bypass` | `~/.local/bin/` | Wrapper para Claude Desktop que fuerza `bypassPermissions` automáticamente en cada sesión. |
| `mouse-dpi-daemon` | `~/.local/bin/` | Lee el HID del SteelSeries Aerox 3 Wireless y muestra una notificación con el DPI activo al presionar el botón de DPI del mouse. |
| `mouse-restore` | `~/.local/bin/` | Restaura los presets de DPI y polling rate del mouse. Correr después de `rivalcfg -r` o cambio de puerto USB. |

### Configuraciones (`config/`)

| Archivo | Ruta final | Qué hace |
|---------|-----------|----------|
| `hypr/bindings.lua` | `~/.config/hypr/` | Keybindings de Hyprland: apps, workspaces, scratchpad, shortcuts de mouse. |
| `mouse-dpi/presets` | `~/.config/mouse-dpi/` | Presets de DPI del mouse: `800 1400` (un valor por espacio). |
| `mako/config` | `~/.config/mako/` | Notificaciones con auto-dismiss a los 3 segundos (críticas se quedan). |

### Servicios (`systemd/user/`)

| Servicio | Qué hace |
|----------|----------|
| `mouse-dpi.service` | Mantiene `mouse-dpi-daemon` corriendo. Se reinicia automáticamente si se cae o el mouse se reconecta. |

---

## Keybindings (`config/hypr/bindings.lua`)

### Apps con teclas de función

Estos shortcuts abren/cierran apps con una sola tecla. Edita el archivo para cambiar qué app va en cada tecla.

```lua
-- F4 → Discord (toggle abre/cierra)
o.bind("F4", "Discord", "discord-toggle")

-- F5 → Spotify (toggle abre/cierra)
o.bind("F5", "Spotify", "spotify-toggle")

-- F8 → WhatsApp (toggle esconde/muestra)
o.bind("F8", "WhatsApp", "whatsapp-toggle")
```

**Para cambiar una app**, reemplaza el nombre y el comando. Ejemplos:

```lua
-- Slack en F4
o.bind("F4", "Slack", { launch = "slack", focus = "^slack$" })

-- Telegram en F6
o.bind("F6", "Telegram", { launch = "telegram-desktop", focus = "^telegram" })

-- VS Code en F7
o.bind("F7", "VS Code", { launch = "code", focus = "^code" })
```

### Apps con SUPER+SHIFT

```lua
o.bind("SUPER + SHIFT + G", "Signal",    { launch = "signal-desktop", focus = "^signal$" })
o.bind("SUPER + SHIFT + O", "Obsidian",  { launch = "obsidian",        focus = "^obsidian$" })
o.bind("SUPER + SHIFT + W", "Typora",    { launch = "typora --enable-wayland-ime" })
o.bind("SUPER + SHIFT + D", "Docker",    { tui = "lazydocker" })
```

**Para añadir tu propia app**, agrega una línea al final de la sección de apps:

```lua
o.bind("SUPER + SHIFT + T", "Mi App", { launch = "nombre-del-binario", focus = "^clase-de-ventana$" })
```

> La "clase de ventana" la obtienes con `hyprctl clients | grep class`.

### Web apps (abren en el browser)

```lua
o.bind("SUPER + SHIFT + A", "ChatGPT",  { webapp = "https://chatgpt.com" })
o.bind("SUPER + SHIFT + Y", "YouTube",  { webapp = "https://youtube.com/" })
o.bind("SUPER + SHIFT + X", "X",        { webapp = "https://x.com/" })
-- etc.
```

**Para añadir cualquier web app**:

```lua
o.bind("SUPER + SHIFT + L", "Linear", { webapp = "https://linear.app" })
```

### Workspaces con teclado numérico

Los números del numpad (1–9 y 0) cambian de workspace directamente con `SUPER + KP_número`.
Con `SUPER + SHIFT + KP_número` mueves la ventana activa a ese workspace.

### Mouse lateral

```lua
-- Botón lateral del mouse (botón 275): copia el último mensaje de Claude
o.bind("mouse:275", "Copiar última respuesta de Claude", { launch = "claude-copy-response" })
```

### Screenshot

```lua
-- ALT + + del numpad: captura región y copia al portapapeles
o.bind("ALT + KP_Add", "Screenshot region", "omarchy-capture-screenshot region copy")
```

---

## Mouse SteelSeries Aerox 3 Wireless

Los presets de DPI están en `config/mouse-dpi/presets` como una lista de números separados por espacio:

```
800 1400
```

Para cambiar los presets, edita ese archivo y aplica con:

```bash
rivalcfg -s "800, 1400"   # ajusta los valores
rivalcfg -p 1000          # polling rate 1000Hz
systemctl --user restart mouse-dpi.service
```

O simplemente corre `mouse-restore` después de cualquier cambio.

**Si el mouse deja de funcionar correctamente** (tras `rivalcfg -r` o cambio de puerto USB):

```bash
mouse-restore
```

---

## Notificaciones (Mako)

Las notificaciones se auto-descartan a los **3 segundos**. Las de urgencia crítica no tienen timeout.

Para cambiar el tiempo (en milisegundos), edita `config/mako/config`:

```ini
default-timeout=3000   # 3 segundos
```

Después recarga mako:

```bash
pkill mako && mako &disown
```

---

## Claude Code

### Copiar última respuesta

El botón lateral del mouse (o cualquier keybinding que configures) ejecuta `claude-copy-response`, que:

1. Detecta qué terminal WezTerm está activa
2. Encuentra la sesión de Claude Code correspondiente
3. Extrae el último mensaje completo del asistente
4. Lo copia al portapapeles con `wl-copy`
5. Muestra una notificación confirmando

Requiere WezTerm como terminal para la detección automática de sesión.

### Claude Desktop sin confirmaciones

`claude-bypass` es un wrapper que fuerza `bypassPermissions` en Claude Desktop automáticamente,
para no tener que confirmar cada acción. Se configura apuntando `CLAUDE_CODE_LOCAL_BINARY` a él
en el archivo `.desktop` de Claude.
