hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- Alt+F4 closes the window (replaces end-4's "wrong keybind" popup)
hl.unbind("ALT + F4")
hl.bind("ALT + F4", hl.dsp.window.close(), { description = "Window: Close (Windows style)" })

-- Win+D: jump to an empty desktop, like "show desktop"
hl.unbind("SUPER + D")
hl.bind("SUPER + D", hl.dsp.focus({ workspace = "empty" }), { description = "Show desktop" })
