-- Application bindings.
o.bind("SUPER + RETURN", "Terminal", { omarchy = "terminal" })
o.bind("SUPER + ALT + RETURN", "Tmux", { omarchy = "terminal-tmux" })
o.bind("SUPER + SHIFT + RETURN", "Browser", { omarchy = "browser" })
o.bind("SUPER + SHIFT + F", "File manager", { omarchy = "nautilus" })
o.bind("SUPER + ALT + SHIFT + F", "File manager (cwd)", { omarchy = "nautilus-cwd" })
o.bind("SUPER + SHIFT + B", "Browser", { omarchy = "browser" })
o.bind("SUPER + SHIFT + ALT + B", "Browser (private)", { omarchy = "browser --private" })
o.bind("SUPER + SHIFT + M", "Music", { omarchy = "or-focus spotify" })
o.bind("SUPER + SHIFT + ALT + M", "Music TUI", { tui = "cliamp", focus = true })
o.bind("SUPER + SHIFT + N", "Editor", { omarchy = "editor" })
o.bind("SUPER + SHIFT + D", "Docker", { tui = "lazydocker" })
o.bind("SUPER + SHIFT + G", "Signal", { launch = "signal-desktop", focus = "^signal$" })
o.bind("SUPER + SHIFT + O", "Obsidian", { launch = "obsidian", focus = "^obsidian$" })
o.bind("SUPER + SHIFT + W", "Typora", { launch = "typora --enable-wayland-ime" })
o.bind("SUPER + SHIFT + SLASH", "Passwords", { launch = "1password" })

-- Web app bindings.
o.bind("SUPER + SHIFT + A", "ChatGPT", { webapp = "https://chatgpt.com" })
o.bind("CTRL + SPACE", "ChatGPT (quick open)", { webapp = "https://chatgpt.com" })
o.bind("SUPER + SHIFT + ALT + A", "Grok", { webapp = "https://grok.com" })
o.bind("SUPER + SHIFT + C", "Calendar", { webapp = "https://app.hey.com/calendar/weeks/" })
o.bind("SUPER + SHIFT + E", "Email", { webapp = "https://app.hey.com" })
o.bind("SUPER + SHIFT + Y", "YouTube", { webapp = "https://youtube.com/" })
o.bind("SUPER + SHIFT + ALT + G", "WhatsApp", { webapp = "https://web.whatsapp.com/", focus = true })
o.bind("SUPER + SHIFT + CTRL + G", "Google Messages", { webapp = "https://messages.google.com/web/conversations", focus = true })
o.bind("SUPER + SHIFT + P", "Google Photos", { webapp = "https://photos.google.com/", focus = true })
o.bind("SUPER + SHIFT + S", "Google Maps", { webapp = "https://maps.google.com/", focus = true })
o.bind("SUPER + SHIFT + X", "X", { webapp = "https://x.com/" })
o.bind("SUPER + SHIFT + ALT + X", "X Post", { webapp = "https://x.com/compose/post" })

-- Numpad workspace switching usando keycodes (X11 = evdev+8)
-- KP_1=87 KP_2=88 KP_3=89 KP_4=83 KP_5=84 KP_6=85 KP_7=79 KP_8=80 KP_9=81 KP_0=90
local kp_codes = { 87, 88, 89, 83, 84, 85, 79, 80, 81, 90 }
for i, code in ipairs(kp_codes) do
  local ws = tostring(i)
  local key = "code:" .. tostring(code)
  o.bind("SUPER + " .. key, "Switch to workspace " .. ws, hl.dsp.focus({ workspace = ws }))
  o.bind("SUPER + SHIFT + " .. key, "Move window to workspace " .. ws, hl.dsp.window.move({ workspace = ws }))
end

-- Scratchpad: ALT+S manda al scratchpad, ALT+D la saca al workspace actual
o.bind("ALT + S", "Send to scratchpad", hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }))
o.bind("ALT + D", "Pull from scratchpad", hl.dsp.window.move({ workspace = "e+0" }))

-- Cheatsheet: F1 la lanza si no existe y luego abre/cierra
o.bind("F1", "Cheatsheet", { launch = "cheatsheet-toggle" })

-- Discord: F4 toggle (abre y cierra)
o.bind("F4", "Discord", "discord-toggle")

-- Spotify: F5 toggle (abre y cierra)
o.bind("F5", "Spotify", "spotify-toggle")

-- WhatsApp: F8 toggle (abre y esconde)
o.bind("F8", "WhatsApp", "whatsapp-toggle")

-- Super+W inteligente: mata Vesktop si está activo, cierra normal si no
hl.unbind("SUPER + W")
o.bind("SUPER + W", "Close window", "smart-close")

-- Screenshot: seleccionar región y copiar al portapapeles
o.bind("ALT + KP_Add", "Screenshot region", "omarchy-capture-screenshot region copy")

-- Botón lateral del mouse (side button 275): copia el último mensaje de Claude
o.bind("mouse:275", "Copiar última respuesta de Claude", { launch = "claude-copy-response" })

-- Add extra bindings below.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Overwrite existing bindings with hl.unbind() first if needed.
-- hl.unbind("SUPER + SPACE")
-- o.bind("SUPER + SPACE", "Omarchy menu", "omarchy-menu")

-- Logitech MX Keys examples:
-- o.bind("SUPER + SHIFT + S", nil, "omarchy-capture-screenshot")
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { omarchy = "walker -m symbols" })
