-- Mochi: hard drop shadow on tiled windows too (end-4's hyprland/rules.lua turns it off)
hl.window_rule({match = {float = 0 }, no_shadow = false})

-- Mochi: unfocused windows get a dough title bar (K11 inactive state).
-- Wrapped in pcall so an unsupported key can never break the rest of the config.
pcall(function()
    hl.window_rule({ match = { focus = 0 }, ["hyprbars:bar_color"] = "rgb(f7e9de)", ["hyprbars:title_color"] = "rgb(8a6f66)" })
end)

-- Mochi: the screensaver layer fades itself (no popin, no blur; not under "quickshell:.*")
hl.layer_rule({ match = { namespace = "mochi-saver" }, no_anim = true })
