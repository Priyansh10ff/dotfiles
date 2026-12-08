-- Mochi: hard drop shadow on tiled windows too (end-4's hyprland/rules.lua turns it off)
hl.window_rule({match = {float = 0 }, no_shadow = false})

-- Mochi: unfocused windows get a dough title bar (K11 inactive state).
-- Wrapped in pcall so an unsupported key can never break the rest of the config.
pcall(function()
    hl.window_rule({ match = { focus = 0 }, ["hyprbars:bar_color"] = "rgb(f7e9de)", ["hyprbars:title_color"] = "rgb(8a6f66)" })
end)

-- Mochi: the screensaver layer fades itself (no popin, no blur; not under "quickshell:.*")
hl.layer_rule({ match = { namespace = "mochi-saver" }, no_anim = true })

-- Mochi OS #8 sudo crown: windows running something as root get the tag "mochi-sudo"
-- (set and cleared by ~/.local/bin/mochi-crown). Gold border and gold title bar for them only.
hl.window_rule({ match = { tag = "mochi-sudo" }, border_color = "rgb(f2c14e)" })
pcall(function()
    hl.window_rule({ match = { tag = "mochi-sudo" }, ["hyprbars:bar_color"] = "rgb(f2c14e)", ["hyprbars:title_color"] = "rgb(4a3530)" })
end)

-- Mochi OS #23 X-ray overlay: appears/disappears with the key, no slide-in, no blur
hl.layer_rule({ match = { namespace = "mochi-xray" }, no_anim = true })

-- Mochi OS #28 bubble: windows of apps running in a bubble (tagged by ~/.local/bin/mochi-bubble)
hl.window_rule({ match = { tag = "mochi-bubble" }, border_color = "rgb(6fa8dc)" })
-- Mochi OS-3 #22: a live window from a friend (tagged by mochi-linkd), peach like the board
hl.window_rule({ match = { tag = "mochi-live" }, border_color = "rgb(ffb3a7)" })
-- Mochi OS: the centred panel and the guard cards appear/disappear without the slide
hl.layer_rule({ match = { namespace = "quickshell:mochiOs" }, no_anim = true })
