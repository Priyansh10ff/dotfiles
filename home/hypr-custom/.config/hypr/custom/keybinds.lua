hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- Alt+F4 closes the window (replaces end-4's "wrong keybind" popup)
hl.unbind("ALT + F4")
hl.bind("ALT + F4", hl.dsp.window.close(), { description = "Window: Close (Windows style)" })

-- Win+D: jump to an empty desktop, like "show desktop"
hl.unbind("SUPER + D")
hl.bind("SUPER + D", hl.dsp.focus({ workspace = "empty" }), { description = "Show desktop" })

-- Mochi Alt+Tab switcher (K05). end-4 binds nothing on Alt+Tab.
-- Hold Alt, Tab / Shift+Tab to move, release Alt to switch (transparent release bind,
-- so apps still see Alt). Q closes the selected window while the switcher is open.
hl.bind("ALT + Tab", hl.dsp.global("quickshell:altTabNext"), { description = "Window: Switch (Alt+Tab)" })
hl.bind("ALT + SHIFT + Tab", hl.dsp.global("quickshell:altTabPrev"), { description = "Window: Switch back" })
hl.bind("ALT_L", hl.dsp.global("quickshell:altTabCommit"), { ignore_mods = true, transparent = true, release = true })
hl.bind("ALT_R", hl.dsp.global("quickshell:altTabCommit"), { ignore_mods = true, transparent = true, release = true })

-- Mochi: top-centre dashboard (N01). Super+W is the browser in end-4, so the dashboard uses Super+H.
hl.bind("SUPER + H", hl.dsp.global("quickshell:mochiDashboardToggle"), { description = "Mochi: dashboard" })
-- Mochi: screensaver preview (Super+Alt+M is end-4's mic mute, so Ctrl instead of Alt)
hl.bind("SUPER + CTRL + M", hl.dsp.global("quickshell:mochiSaverToggle"), { description = "Mochi: screensaver preview" })
-- Mochi OS #23: X-ray, hold to show what windows run and where they connect (Super+X is end-4's
-- text editor). The global dispatcher sends press and release, the shell opens/closes on them.
hl.bind("SUPER + ALT + X", hl.dsp.global("quickshell:mochiXray"), { description = "Mochi: X-ray (hold)" })
-- Mochi OS #26: hoodie mode, the lab workspace (Super+Shift+H was free)
hl.bind("SUPER + SHIFT + H", hl.dsp.global("quickshell:mochiHoodie"), { description = "Mochi: hoodie lab workspace" })
hl.bind("SUPER + ALT + T", hl.dsp.global("quickshell:mochiThrow"), { description = "Mochi: throw this app to a friend" })
