#!/usr/bin/env bash
# Instala los dotfiles creando symlinks a las rutas correctas.
# Los archivos originales se reemplazan por symlinks que apuntan a este repo,
# así cualquier cambio en el repo se refleja de inmediato.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BOLD="\033[1m"
GREEN="\033[32m"
YELLOW="\033[33m"
RESET="\033[0m"

info()  { echo -e "${BOLD}${GREEN}[+]${RESET} $*"; }
warn()  { echo -e "${BOLD}${YELLOW}[!]${RESET} $*"; }

symlink() {
    local src="$REPO/$1"
    local dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [[ -e "$dst" && ! -L "$dst" ]]; then
        warn "Backup: $dst → $dst.bak.$(date +%s)"
        mv "$dst" "$dst.bak.$(date +%s)"
    fi
    ln -sf "$src" "$dst"
    info "Linked: $dst"
}

# ── Scripts ──────────────────────────────────────────────────────────────────
symlink bin/claude-copy-response    ~/.local/bin/claude-copy-response
symlink bin/claude-bypass           ~/.local/bin/claude-bypass
symlink bin/mouse-dpi-daemon        ~/.local/bin/mouse-dpi-daemon
symlink bin/mouse-restore           ~/.local/bin/mouse-restore

chmod +x "$REPO"/bin/*

# ── Hyprland keybindings ──────────────────────────────────────────────────────
symlink config/hypr/bindings.lua    ~/.config/hypr/bindings.lua

# ── Mouse DPI presets ─────────────────────────────────────────────────────────
symlink config/mouse-dpi/presets    ~/.config/mouse-dpi/presets

# ── Mako notifications ────────────────────────────────────────────────────────
# Nota: ~/.config/mako/config puede ser un symlink de Omarchy.
# Lo reemplazamos apuntando directamente a nuestro config.
symlink config/mako/config          ~/.config/mako/config

# ── Systemd service ───────────────────────────────────────────────────────────
symlink systemd/user/mouse-dpi.service ~/.config/systemd/user/mouse-dpi.service
systemctl --user daemon-reload
systemctl --user enable --now mouse-dpi.service
info "Servicio mouse-dpi habilitado"

echo ""
info "Instalación completa."
echo ""
echo "  Dependencias necesarias:"
echo "    - rivalcfg        (configurar el mouse SteelSeries)"
echo "    - wl-copy         (pacman -S wl-clipboard)"
echo "    - libnotify       (notify-send)"
echo "    - wezterm         (terminal recomendado)"
echo "    - python3         (para claude-copy-response y mouse-dpi-daemon)"
echo ""
echo "  Después de instalar, recarga Hyprland:"
echo "    hyprctl reload"
echo ""
echo "  Si tienes el mouse SteelSeries, restaura la configuración:"
echo "    mouse-restore"
