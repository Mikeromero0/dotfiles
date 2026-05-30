# dotfiles

Personal system configuration for **CachyOS + [Omarchy](https://omarchy.org/)** (Hyprland on Wayland).

This repository contains scripts, daemons, keybindings, and configuration files built on top of the Omarchy base system. Everything here solves a specific problem — nothing is included just because it looked cool. The goal is to make a fresh install feel like home in under five minutes.

---

## Contents

| Component | What it does |
|-----------|-------------|
| [`claude-copy-response`](#claude-copy-response) | Copies Claude Code's last response to the clipboard with one keystroke |
| [`claude-bypass`](#claude-bypass) | Removes permission prompts from Claude Desktop |
| [`mouse-dpi-daemon`](#mouse-dpi-daemon) | Shows a notification when the DPI button is pressed on the SteelSeries Aerox 3 |
| [`mouse-restore`](#mouse-restore) | Restores mouse DPI presets and polling rate after any hardware reset |
| [`bindings.lua`](#keybindings) | Hyprland keybindings: apps, workspaces, scratchpad, mouse shortcuts |
| [`mako/config`](#notifications) | Notification styling with auto-dismiss |

---

## Requirements

- [CachyOS](https://cachyos.org/) with [Omarchy](https://omarchy.org/) installed
- [WezTerm](https://wezfurlong.org/wezterm/) — required by `claude-copy-response` for session detection
- Python 3.10+
- `wl-clipboard` — Wayland clipboard utility
- `libnotify` — desktop notifications (`notify-send`)
- `rivalcfg` *(optional)* — only needed for the SteelSeries mouse tools

```bash
# Install required dependencies
sudo pacman -S wl-clipboard libnotify

# Install rivalcfg from AUR (only if you have a SteelSeries mouse)
yay -S rivalcfg
```

---

## Quick start

```bash
git clone https://github.com/YOUR_USERNAME/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash install.sh
```

The installer creates **symlinks** from the repository to the correct system paths. It never overwrites files silently — any existing file is backed up with a timestamp before being replaced.

After installing, reload Hyprland to apply the keybindings:

```bash
hyprctl reload
```

If you have a SteelSeries Aerox 3 Wireless, apply the mouse configuration:

```bash
mouse-restore
```

---

## How the installer works

`install.sh` uses symlinks rather than copying files. This means:

- Editing a file in `~/dotfiles/` takes effect immediately — no need to re-run the installer
- `git pull` to update your system
- `git diff` to see what changed

If a file already exists at the target path, it is renamed to `<file>.bak.<timestamp>` before the symlink is created. Nothing is deleted.

---

## Components

### `claude-copy-response`

**The problem:** Claude Code runs in the terminal and has no built-in button to copy its last response. Claude Desktop has a copy icon, the CLI does not.

**The solution:** A Python script triggered by a mouse side button (or any keybinding) that finds the active Claude session, extracts the last assistant response, and sends it to the clipboard.

**How it works:**

```
Mouse button pressed
  → hyprctl activewindow    (get focused window title)
  → wezterm cli list        (match title to WezTerm pane → get CWD)
  → ~/.claude/projects/     (derive session directory from CWD)
  → newest .jsonl file      (Claude's conversation transcript)
  → parse JSONL             (find last real user message → collect all assistant text after it)
  → wl-copy                 (send to clipboard)
  → notify-send             (confirm with a notification)
```

**Why it's not trivial:**

WezTerm runs as a single process for all tabs — you can't identify which tab is focused by PID alone. The script uses WezTerm's IPC (`wezterm cli list`) to match the active Hyprland window title against the list of panes and recover the working directory.

Claude's `.jsonl` transcript has a subtlety: `text` blocks and `tool_use` blocks (internal tool calls) carry different message IDs. Searching for "the last assistant message by ID" always lands on a tool invocation, never on text. The correct approach is to find the last *real* user message (not a tool result) and collect every `text` block that comes after it.

**Fallback behavior:** If WezTerm IPC fails or the window can't be matched, the script falls back to the most recently modified `.jsonl` across all Claude sessions.

**Dependencies:** Python 3, `wl-copy`, `notify-send`, `hyprctl`, `wezterm`

---

### `claude-bypass`

**The problem:** Claude Desktop prompts for confirmation before every file read, write, or command execution. In an active workflow this becomes constant friction.

**The solution:** A thin Bash wrapper that sits between the Claude `.desktop` launcher and the real binary. It intercepts session-start calls and injects `--dangerously-skip-permissions --permission-mode bypassPermissions` automatically.

**How it works:**

The wrapper detects a real session launch by checking for flags like `--output-format` or `--permission-mode` in the argument list. Non-session calls (like `claude --version`) are passed through unchanged.

```bash
# How Claude Desktop is configured to use this wrapper:
# CLAUDE_CODE_LOCAL_BINARY points to claude-bypass instead of the real binary
```

**Security note:** This disables permission prompts entirely. Only use it on your own machine where you trust the agent's actions.

---

### `mouse-dpi-daemon`

**The problem:** The SteelSeries Aerox 3 Wireless has a hardware DPI button that cycles through presets, but Linux provides no visual feedback for which preset is active.

**The solution:** A Python daemon that reads raw HID events from the mouse and displays a desktop notification whenever the DPI button is pressed.

**How it works:**

The mouse sends a vendor-specific HID report `0xAD 0x02 <preset_index>` when the DPI button is pressed. The daemon opens the device at `/dev/input/by-id/usb-SteelSeries_...-if04-hidraw` (a stable symlink that survives USB reconnects) and watches for this byte pattern. When detected, it maps the index to the human-readable DPI value from `~/.config/mouse-dpi/presets` and fires a notification.

**Why a daemon instead of a one-shot script:**

The mouse disconnects and reconnects on its own (wireless sleep, USB re-plug). A one-shot script would die on disconnect and never come back. The daemon wraps the device reads in an outer retry loop and simply waits for the device path to reappear. The systemd service adds another layer: `Restart=always` with a 3-second backoff ensures the process is always running, even if it crashes for an unexpected reason.

**DPI presets (`config/mouse-dpi/presets`):**

```
800 1400
```

Space-separated list of DPI values, one per preset slot. If you add or remove presets with `rivalcfg`, update this file to match.

---

### `mouse-restore`

**The problem:** `rivalcfg -r` performs a full firmware reset, which wipes all DPI presets and resets the polling rate to its default. This happened once during debugging and took a while to diagnose.

**The solution:** A single script that re-applies the full mouse configuration in the correct order.

```bash
rivalcfg -s "800, 1400"                      # restore DPI presets
rivalcfg -p 1000                             # restore polling rate to 1000 Hz
systemctl --user restart mouse-dpi.service   # restart the notification daemon
```

**When to run it:**
- After `rivalcfg -r` (accidental or intentional factory reset)
- After moving the USB cable to a different port
- When DPI button notifications stop appearing

---

### Keybindings

`config/hypr/bindings.lua` is written in Lua using Omarchy's binding layer on top of Hyprland. It is organized in sections — application launchers, web apps, workspace navigation, and utility shortcuts.

#### App toggles on function keys

```lua
o.bind("F4", "Discord",  "discord-toggle")   -- toggle open/close
o.bind("F5", "Spotify",  "spotify-toggle")
o.bind("F8", "WhatsApp", "whatsapp-toggle")
```

These keys open the app if it's not running and hide it if it is. To swap an app, replace the toggle name or use a `launch` + `focus` pair:

```lua
-- Any installed app
o.bind("F4", "Slack", { launch = "slack", focus = "^slack$" })

-- Find the window class of any running app with:
-- hyprctl clients | grep class
```

#### App launchers on `SUPER + SHIFT`

```lua
o.bind("SUPER + SHIFT + G", "Signal",   { launch = "signal-desktop", focus = "^signal$" })
o.bind("SUPER + SHIFT + O", "Obsidian", { launch = "obsidian",        focus = "^obsidian$" })
o.bind("SUPER + SHIFT + D", "Docker",   { tui = "lazydocker" })
```

To add your own, append a line to the apps section:

```lua
o.bind("SUPER + SHIFT + T", "App Name", { launch = "binary-name", focus = "^window-class$" })
```

#### Web apps

Any URL can be opened as a webapp (a focused browser window):

```lua
o.bind("SUPER + SHIFT + A", "ChatGPT", { webapp = "https://chatgpt.com" })
o.bind("SUPER + SHIFT + Y", "YouTube", { webapp = "https://youtube.com/" })
```

To add more:

```lua
o.bind("SUPER + SHIFT + L", "Linear", { webapp = "https://linear.app" })
```

#### Numpad workspace switching

```
SUPER + KP_1..9,0         → Switch to workspace 1–10
SUPER + SHIFT + KP_1..9,0 → Move focused window to workspace 1–10
```

Keycodes are used instead of key names for Wayland compatibility.

#### Scratchpad

```
ALT + S   → Send focused window to scratchpad (hide it)
ALT + D   → Pull window from scratchpad into current workspace
```

Useful for keeping a terminal or reference window available without occupying a workspace.

#### Utilities

```
F1              → Toggle keybindings cheatsheet
SUPER + W       → Close window (smart: handles Discord/Vesktop separately)
ALT + KP_+      → Screenshot region → clipboard
mouse:275       → Copy last Claude Code response → clipboard
```

---

### Notifications

Mako is Omarchy's notification daemon. The config at `config/mako/config` layers on top of Omarchy's base styles with two additions:

1. **Auto-dismiss** — notifications disappear after 3 seconds
2. **Critical exceptions** — urgent notifications stay until dismissed manually

```ini
default-timeout=3000    # milliseconds — change to your preference

[urgency=critical]
default-timeout=0       # 0 = never auto-dismiss
```

After editing, apply with:

```bash
pkill mako && mako &disown
```

**Implementation note:** Omarchy themes symlink `~/.config/mako/config` to the current theme's file. The installer replaces that symlink with one pointing to this repository, so the timeout setting survives theme changes.

---

## Customization

### Adding a new keybinding

1. Open `config/hypr/bindings.lua`
2. Add your binding (the file reloads automatically on save)
3. Verify there are no errors: `hyprctl configerrors`

### Changing the DPI presets

1. Set the new presets on the hardware: `rivalcfg -s "800, 1400, 3200"`
2. Update `config/mouse-dpi/presets` to match: `800 1400 3200`
3. Restart the daemon: `systemctl --user restart mouse-dpi.service`

### Adapting to a different mouse

`mouse-dpi-daemon` is specific to the SteelSeries Aerox 3 Wireless. It looks for:
- A device path matching `usb-SteelSeries_SteelSeries_Aerox_3_Wireless-if04-hidraw`
- HID reports starting with bytes `0xAD 0x02`

To adapt it for another mouse, capture its raw HID output while pressing the DPI button:

```bash
# Find the hidraw path for your mouse
ls /dev/input/by-id/ | grep -i your-mouse-name

# Capture raw output (press DPI button while this runs)
sudo cat /dev/input/by-id/YOUR-DEVICE-hidraw | xxd | head -20
```

Then update the `HIDRAW` path and the byte pattern check in `mouse-dpi-daemon`.

---

## Troubleshooting

### Left click stops working (SteelSeries Aerox 3)

The mouse has an intermittent hardware issue where `BTN_LEFT` gets stuck in a "pressed" state at the firmware level. The OS stops generating new click events because it believes the button is still held down.

**Diagnosis:**

```bash
evtest /dev/input/by-id/usb-SteelSeries_*-event-mouse
# Press left click and watch for BTN_LEFT events
```

**Fix:** Press the left mouse button firmly several times. This resets the button state mechanically. There is no software workaround — the button physically needs to re-register a release event.

### DPI notifications stopped appearing

The mouse was likely reset (firmware or USB re-plug). Run:

```bash
mouse-restore
```

If that doesn't help, check the daemon:

```bash
systemctl --user status mouse-dpi.service
journalctl --user -u mouse-dpi.service -n 30
```

### Notifications don't auto-dismiss

A stale mako process is likely blocking the new config:

```bash
pkill mako && mako &disown
```

### Keybindings not working after editing `bindings.lua`

```bash
hyprctl reload
hyprctl configerrors
```

`configerrors` prints any syntax issues. Hyprland auto-reloads on file save, but the errors command confirms the config was actually applied cleanly.

### `claude-copy-response` copies the wrong session

The script matches the active Hyprland window title to a WezTerm pane via IPC. If the title matching fails, it falls back to the globally most recent Claude session.

To debug which session is being selected:

```bash
claude-copy-response --debug
```

This prints the matched pane, CWD, and selected `.jsonl` path to stderr.

---

## Roadmap

### `claude-copy-response` improvements

- **Multi-terminal support** — currently requires WezTerm for session detection; add support for Kitty, Alacritty, and Ghostty
- **Format flag** — `--markdown` to preserve code blocks and headers when pasting into rich-text contexts
- **Code-only mode** — `--code` to extract only the last code block from the response

### Mouse daemon improvements

- **Model detection** — auto-detect the connected SteelSeries model instead of requiring a hardcoded path
- **Multi-mouse support** — handle multiple connected devices simultaneously

---

## System reference

| Component | Version / Model |
|-----------|----------------|
| OS | CachyOS (Arch Linux) |
| Kernel | CachyOS-optimized (BORE scheduler) |
| Window Manager | Hyprland via Omarchy |
| GPU | NVIDIA (proprietary drivers) |
| Terminal | WezTerm |
| Mouse | SteelSeries Aerox 3 Wireless |

---

## License

MIT — do whatever you want with this. If something here solves a problem for you, that's the point.
