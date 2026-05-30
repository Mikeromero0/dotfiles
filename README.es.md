<div align="center">

<img src="assets/banner.svg" alt="dotfiles vista previa" width="100%">

<br>

[![Licencia](https://img.shields.io/badge/licencia-MIT-blue?style=flat-square)](LICENSE)
[![Plataforma](https://img.shields.io/badge/plataforma-CachyOS%20%7C%20Arch-1793d1?style=flat-square&logo=archlinux&logoColor=white)](https://cachyos.org)
[![WM](https://img.shields.io/badge/WM-Hyprland-00b0d8?style=flat-square)](https://hyprland.org)
[![Python](https://img.shields.io/badge/python-3.10%2B-3776ab?style=flat-square&logo=python&logoColor=white)](https://python.org)
[![Shell](https://img.shields.io/badge/shell-bash-4eaa25?style=flat-square&logo=gnubash&logoColor=white)](https://gnu.org/software/bash)

*También disponible en [English](README.md)*

</div>

---

Configuración personal del sistema para **CachyOS + [Omarchy](https://omarchy.org/)** (Hyprland sobre Wayland).

Este repositorio contiene los scripts, daemons, keybindings y archivos de configuración construidos encima del sistema base de Omarchy. Todo resuelve un problema concreto — nada está aquí porque se veía interesante. El objetivo es que una instalación limpia se sienta como en casa en menos de cinco minutos.

---

## Contenido

| Componente | Qué hace |
|-----------|----------|
| [`claude-copy-response`](#claude-copy-response) | Copia el último mensaje de Claude Code al portapapeles con un solo botón |
| [`claude-bypass`](#claude-bypass) | Elimina las confirmaciones de permisos en Claude Desktop |
| [`mouse-dpi-daemon`](#mouse-dpi-daemon) | Muestra una notificación cuando se presiona el botón de DPI del mouse SteelSeries |
| [`mouse-restore`](#mouse-restore) | Restaura presets de DPI y polling rate después de cualquier reset del hardware |
| [`bindings.lua`](#keybindings) | Keybindings de Hyprland — apps, workspaces, scratchpad, accesos directos del mouse |
| [`mako/config`](#notificaciones) | Estilo de notificaciones con auto-dismiss |

---

## Vista previa

<div align="center">

<img src="assets/notifications.svg" alt="Vista previa de notificaciones" width="780">

*Izquierda: notificación de cambio de DPI — Derecha: respuesta de Claude copiada al portapapeles*

</div>

---

## Requisitos

- [CachyOS](https://cachyos.org/) con [Omarchy](https://omarchy.org/) instalado
- [WezTerm](https://wezfurlong.org/wezterm/) — requerido por `claude-copy-response` para detectar la sesión activa
- Python 3.10+
- `wl-clipboard` — utilidad de portapapeles para Wayland
- `libnotify` — soporte de notificaciones de escritorio (`notify-send`)
- `rivalcfg` *(opcional)* — solo necesario si usas un mouse SteelSeries

```bash
# Requeridos
sudo pacman -S wl-clipboard libnotify

# Opcional — herramientas para mouse SteelSeries (AUR)
yay -S rivalcfg
```

---

## Inicio rápido

```bash
git clone https://github.com/Mikeromero0/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash install.sh
```

El instalador crea **symlinks** desde este repo a las rutas correctas del sistema. Los archivos existentes se respaldan con un timestamp antes de ser reemplazados — nada se sobreescribe en silencio.

```bash
# Ver qué cambiaría sin tocar nada
bash install.sh --dry-run
```

Después de instalar:

```bash
hyprctl reload                    # aplicar keybindings de Hyprland
mouse-restore                     # restaurar config del mouse (solo SteelSeries)
pkill mako && mako &disown        # recargar el daemon de notificaciones
```

---

## Cómo funciona el instalador

`install.sh` usa symlinks en lugar de copiar archivos. Esto significa:

- Editar cualquier archivo en `~/dotfiles/` tiene efecto inmediato — sin necesidad de volver a correr el instalador
- `git pull` para actualizar el sistema a la última versión
- `git diff` para revisar qué cambió entre actualizaciones

---

## Componentes

### `claude-copy-response`

**El problema:** Claude Code corre en la terminal y no tiene un botón nativo para copiar su última respuesta. Claude Desktop sí tiene ese ícono de copiar — la CLI no.

**La solución:** Un script Python disparado por el botón lateral del mouse (o cualquier keybinding) que localiza la sesión activa de Claude, extrae la última respuesta del asistente y la copia al portapapeles de Wayland.

<div align="center">
<img src="assets/flow-claude-copy.svg" alt="Flujo de claude-copy-response" width="760">
</div>

**Por qué no es trivial:**

WezTerm corre como un único proceso para todas las pestañas — no se puede identificar cuál está enfocada por PID. El script usa el IPC de WezTerm (`wezterm cli list`) para hacer match entre el título de la ventana activa en Hyprland y los panes abiertos, recuperando el directorio de trabajo de la pestaña enfocada.

El transcript `.jsonl` de Claude tiene una particularidad: los bloques de tipo `text` y los de `tool_use` (llamadas internas a herramientas) tienen IDs de mensaje diferentes. Buscar "el último mensaje del asistente por ID" siempre cae en una invocación de herramienta — nunca en texto legible. La solución correcta es encontrar el último mensaje *real* del usuario (que no sea un `tool_result`) y recolectar todos los bloques `text` que vengan después.

**Fallback:** Si el IPC de WezTerm falla, el script cae al `.jsonl` modificado más recientemente entre todas las sesiones de Claude.

**Dependencias:** Python 3, `wl-copy`, `notify-send`, `hyprctl`, `wezterm`

---

### `claude-bypass`

**El problema:** Claude Desktop pide confirmación antes de cada lectura de archivo, escritura o comando de shell. En un flujo de trabajo activo esto interrumpe constantemente.

**La solución:** Un wrapper Bash delgado que se interpone entre el launcher `.desktop` de Claude y el binario real. Intercepta las llamadas de inicio de sesión e inyecta `--dangerously-skip-permissions --permission-mode bypassPermissions` automáticamente, sin tocar llamadas que no son de sesión como `claude --version`.

**Configuración:** Apunta `CLAUDE_CODE_LOCAL_BINARY` en el archivo `.desktop` de Claude Desktop a este wrapper en lugar del binario real en `/opt/claude-code/bin/claude`.

> **Nota:** Esto desactiva todas las confirmaciones de permisos. Úsalo solo en una máquina donde confíes completamente en las acciones del agente.

---

### `mouse-dpi-daemon`

**El problema:** El SteelSeries Aerox 3 Wireless tiene un botón hardware que cicla entre presets de DPI, pero Linux no provee ningún indicador visual de cuál preset está activo.

**La solución:** Un daemon Python que lee eventos HID crudos del mouse y dispara una notificación de escritorio cuando se presiona el botón de DPI.

El mouse envía un reporte HID vendor `0xAD 0x02 <índice_preset>` en su interfaz `if04` cada vez que el botón de DPI cicla. El daemon abre el dispositivo por su symlink estable `by-id` (que sobrevive reconexiones USB) y mapea el índice a un valor legible desde `~/.config/mouse-dpi/presets`.

**Por qué un daemon y no un script de una sola ejecución:**

El mouse se desconecta y reconecta solo — modo sleep inalámbrico, reconexión USB, cambio de puerto. Un script de una sola ejecución muere al desconectarse. El daemon envuelve las lecturas en un loop de reintento externo y simplemente espera a que el path del dispositivo reaparezca. El servicio systemd agrega una segunda capa: `Restart=always` con backoff de 3 segundos significa que el proceso siempre vuelve, incluso ante crashes inesperados.

**Archivo de presets** (`config/mouse-dpi/presets`):

```
800 1400
```

Valores separados por espacio, uno por slot de preset del hardware. Actualiza este archivo cada vez que cambies los presets con `rivalcfg`.

---

### `mouse-restore`

**El problema:** `rivalcfg -r` ejecuta un reset completo del firmware que borra todos los presets de DPI y resetea el polling rate a su valor por defecto. Es fácil dispararlo accidentalmente durante debugging.

**La solución:** Un único script que re-aplica la configuración completa del mouse en el orden correcto.

```bash
rivalcfg -s "800, 1400"                      # restaurar presets de DPI
rivalcfg -p 1000                             # restaurar polling rate a 1000 Hz
systemctl --user restart mouse-dpi.service   # reiniciar el daemon de notificaciones
```

Córrelo después de: `rivalcfg -r`, un cambio de puerto USB, o cuando las notificaciones de DPI dejen de aparecer.

---

### Keybindings

`config/hypr/bindings.lua` está escrito en Lua usando la capa de bindings de Omarchy encima de Hyprland. Organizado en secciones — launchers de apps, web apps, navegación de workspaces y shortcuts de utilidad.

#### Toggle de apps en teclas de función

```lua
o.bind("F4", "Discord",  "discord-toggle")   -- abre si está cerrado, esconde si está abierto
o.bind("F5", "Spotify",  "spotify-toggle")
o.bind("F8", "WhatsApp", "whatsapp-toggle")
```

Para cambiar una app, reemplaza el nombre del toggle o usa un par `launch` + `focus`:

```lua
o.bind("F4", "Slack", { launch = "slack", focus = "^slack$" })

-- Encontrar la clase de ventana de cualquier app corriendo:
-- hyprctl clients | grep class
```

#### Launchers con `SUPER + SHIFT`

```lua
o.bind("SUPER + SHIFT + G", "Signal",   { launch = "signal-desktop", focus = "^signal$" })
o.bind("SUPER + SHIFT + O", "Obsidian", { launch = "obsidian",        focus = "^obsidian$" })
o.bind("SUPER + SHIFT + D", "Docker",   { tui = "lazydocker" })
```

Para agregar la tuya:

```lua
o.bind("SUPER + SHIFT + T", "Nombre App", { launch = "binario", focus = "^clase-ventana$" })
```

#### Web apps

Cualquier URL abierta como webapp obtiene una ventana de browser enfocada:

```lua
o.bind("SUPER + SHIFT + A", "ChatGPT", { webapp = "https://chatgpt.com" })
o.bind("SUPER + SHIFT + Y", "YouTube", { webapp = "https://youtube.com/" })
```

Para agregar más:

```lua
o.bind("SUPER + SHIFT + L", "Linear", { webapp = "https://linear.app" })
```

#### Cambio de workspace con teclado numérico

```
SUPER + KP_1..9,0          → Cambiar al workspace 1–10
SUPER + SHIFT + KP_1..9,0  → Mover ventana enfocada al workspace 1–10
```

Se usan keycodes en lugar de nombres de tecla para compatibilidad confiable con Wayland.

#### Scratchpad

```
ALT + S   → Manda la ventana enfocada al scratchpad (la esconde globalmente)
ALT + D   → Saca la ventana del scratchpad al workspace actual
```

#### Shortcuts de utilidad

```
F1          → Toggle cheatsheet de keybindings
SUPER + W   → Cerrar ventana (maneja Discord/Vesktop por separado)
ALT + KP_+  → Screenshot de región seleccionada → portapapeles
mouse:275   → Copiar último mensaje de Claude Code → portapapeles
```

---

### Notificaciones

Mako es el daemon de notificaciones de Omarchy. El config agrega dos cambios sobre los estilos base:

```ini
default-timeout=3000    # auto-dismiss después de 3 segundos

[urgency=critical]
default-timeout=0       # las alertas críticas no se auto-descartan
```

Aplicar después de editar:

```bash
pkill mako && mako &disown
```

> **Nota:** Omarchy enlaza `~/.config/mako/config` al archivo del tema actual. El instalador reemplaza ese symlink por uno que apunta a este repo, así el timeout persiste aunque cambies de tema.

---

## Personalización

### Cambiar la app de una tecla de función

Abre `config/hypr/bindings.lua`, cambia el nombre/binario de la app, guarda. Hyprland recarga automáticamente. Verifica con `hyprctl configerrors`.

### Cambiar los presets de DPI

```bash
# 1. Aplicar al hardware
rivalcfg -s "800, 1400, 3200"

# 2. Actualizar el archivo de presets
echo "800 1400 3200" > config/mouse-dpi/presets

# 3. Reiniciar el daemon
systemctl --user restart mouse-dpi.service
```

### Adaptar el daemon a otro mouse

El daemon escucha un path HID específico y un patrón de bytes. Para encontrar los valores correctos de otro mouse:

```bash
# Listar dispositivos HID disponibles
ls /dev/input/by-id/ | grep -i tu-mouse

# Capturar output HID crudo mientras presionas el botón de DPI
sudo cat /dev/input/by-id/TU-DEVICE-hidraw | xxd | head -20
```

Actualiza `HIDRAW` y el chequeo de bytes `0xAD 0x02` en `bin/mouse-dpi-daemon`.

---

## Troubleshooting

### El click izquierdo deja de responder (SteelSeries Aerox 3)

Este mouse tiene un problema intermitente de hardware donde `BTN_LEFT` se queda en estado "presionado" a nivel de firmware. El OS deja de generar nuevos eventos de click porque cree que el botón sigue apretado.

```bash
# Confirmar el estado bloqueado
evtest /dev/input/by-id/usb-SteelSeries_*-event-mouse
```

**Solución:** Presionar el botón izquierdo firmemente varias veces. Esto resetea el contacto mecánicamente. No existe solución por software.

### Las notificaciones de DPI dejaron de aparecer

El mouse probablemente fue reseteado. Correr:

```bash
mouse-restore
```

Si no funciona:

```bash
systemctl --user status mouse-dpi.service
journalctl --user -u mouse-dpi.service -n 30
```

### Las notificaciones no se auto-descartan

Un proceso fantasma de mako está bloqueando el nuevo config:

```bash
pkill mako && mako &disown
```

### Los keybindings no están activos después de editar `bindings.lua`

```bash
hyprctl reload && hyprctl configerrors
```

### `claude-copy-response` copia la sesión equivocada

El modo debug imprime qué pane fue detectado y qué `.jsonl` fue seleccionado:

```bash
claude-copy-response --debug
```

---

## Roadmap

### `claude-copy-response`
- Soporte multi-terminal — extender la detección de sesión más allá de WezTerm a Kitty, Alacritty, Ghostty
- Flag `--markdown` — preservar bloques de código y headers al pegar en contextos rich-text
- Flag `--code` — extraer solo el último bloque de código de la respuesta

### Daemon del mouse
- Auto-detectar el modelo de SteelSeries conectado en lugar de requerir un path hardcodeado
- Soporte para múltiples dispositivos conectados simultáneamente

---

## Sistema

| | |
|---|---|
| OS | CachyOS (Arch Linux, kernel con scheduler BORE) |
| Window Manager | Hyprland vía Omarchy |
| GPU | NVIDIA (drivers propietarios) |
| Terminal | WezTerm |
| Mouse | SteelSeries Aerox 3 Wireless |

---

## Licencia

MIT — úsalo, forkéalo, adáptalo libremente.
