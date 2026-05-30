#!/usr/bin/env bash
#
# install.sh — symlink dotfiles into place
#
# Creates symlinks from this repository to the correct system paths.
# Existing files are backed up before being replaced — nothing is silently overwritten.
#
# Usage:
#   bash install.sh          # install everything
#   bash install.sh --dry-run # preview what would happen without making changes

set -euo pipefail

# ── Options ──────────────────────────────────────────────────────────────────

DRY_RUN=false
for arg in "$@"; do
    [[ "$arg" == "--dry-run" ]] && DRY_RUN=true
done

# ── Helpers ───────────────────────────────────────────────────────────────────

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

BOLD='\033[1m'
DIM='\033[2m'
GREEN='\033[32m'
YELLOW='\033[33m'
CYAN='\033[36m'
RESET='\033[0m'

step()  { echo -e "\n${BOLD}${CYAN}▸ $*${RESET}"; }
ok()    { echo -e "  ${GREEN}✓${RESET}  $*"; }
warn()  { echo -e "  ${YELLOW}!${RESET}  $*"; }
dim()   { echo -e "  ${DIM}$*${RESET}"; }

symlink() {
    local src="$REPO/$1"
    local dst="${2/#\~/$HOME}"

    if [[ ! -f "$src" && ! -d "$src" ]]; then
        warn "Source not found, skipping: $src"
        return
    fi

    if $DRY_RUN; then
        dim "[dry-run] $dst → $src"
        return
    fi

    mkdir -p "$(dirname "$dst")"

    # Back up existing non-symlink files
    if [[ -e "$dst" && ! -L "$dst" ]]; then
        local backup="$dst.bak.$(date +%s)"
        mv "$dst" "$backup"
        warn "Backed up: $(basename "$dst") → $(basename "$backup")"
    fi

    ln -sf "$src" "$dst"
    ok "$dst"
}

check_dependency() {
    local cmd="$1"
    local pkg="${2:-$1}"
    if ! command -v "$cmd" &>/dev/null; then
        warn "Missing: ${BOLD}$cmd${RESET} — install with: ${DIM}sudo pacman -S $pkg${RESET}"
        return 1
    fi
    return 0
}

# ── Pre-flight checks ─────────────────────────────────────────────────────────

step "Checking dependencies"

missing=0
check_dependency "wl-copy"    "wl-clipboard" || ((missing++)) || true
check_dependency "notify-send" "libnotify"   || ((missing++)) || true
check_dependency "python3"    "python"        || ((missing++)) || true
check_dependency "hyprctl"    "hyprland"      || ((missing++)) || true

if [[ $missing -gt 0 ]]; then
    echo ""
    warn "$missing required dependencies are missing. Install them before continuing."
    warn "See the README for the full list."
    echo ""
    read -rp "  Continue anyway? [y/N] " confirm
    [[ "$confirm" =~ ^[Yy]$ ]] || exit 1
fi

# ── Scripts ───────────────────────────────────────────────────────────────────

step "Installing scripts"

symlink bin/claude-copy-response  ~/.local/bin/claude-copy-response
symlink bin/claude-bypass         ~/.local/bin/claude-bypass
symlink bin/mouse-dpi-daemon      ~/.local/bin/mouse-dpi-daemon
symlink bin/mouse-restore         ~/.local/bin/mouse-restore

if ! $DRY_RUN; then
    chmod +x "$REPO"/bin/*
    dim "Marked all scripts as executable"
fi

# ── Hyprland keybindings ──────────────────────────────────────────────────────

step "Installing Hyprland keybindings"

symlink config/hypr/bindings.lua  ~/.config/hypr/bindings.lua

# ── Mouse DPI presets ─────────────────────────────────────────────────────────

step "Installing mouse DPI presets"

symlink config/mouse-dpi/presets  ~/.config/mouse-dpi/presets

# ── Mako notifications ────────────────────────────────────────────────────────

step "Installing notification config"

# ~/.config/mako/config may be an Omarchy-managed symlink pointing to the current
# theme. We replace it with a symlink to our own config so the settings persist
# across theme changes.
symlink config/mako/config  ~/.config/mako/config

# ── Systemd service ───────────────────────────────────────────────────────────

step "Installing systemd service"

symlink systemd/user/mouse-dpi.service  ~/.config/systemd/user/mouse-dpi.service

if ! $DRY_RUN; then
    systemctl --user daemon-reload
    systemctl --user enable --now mouse-dpi.service
    ok "mouse-dpi.service enabled and started"
fi

# ── Done ──────────────────────────────────────────────────────────────────────

echo ""
echo -e "${BOLD}${GREEN}Done.${RESET}"
echo ""

if $DRY_RUN; then
    echo -e "  ${DIM}This was a dry run. No files were changed.${RESET}"
    echo -e "  ${DIM}Run without --dry-run to apply.${RESET}"
    echo ""
    exit 0
fi

echo "  Next steps:"
echo ""
echo -e "  ${DIM}1. Reload Hyprland to apply keybindings:${RESET}"
echo -e "     hyprctl reload"
echo ""
echo -e "  ${DIM}2. If you have a SteelSeries mouse, restore its configuration:${RESET}"
echo -e "     mouse-restore"
echo ""
echo -e "  ${DIM}3. Verify the notification daemon reloaded:${RESET}"
echo -e "     pkill mako && mako &disown"
echo ""
