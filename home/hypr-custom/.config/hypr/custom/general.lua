-- Screen scale 1.25 (2560x1600 -> 2048x1280 logical). custom/general.lua loads after
-- end-4's hyprland/general.lua, so this rule replaces its scale = 1 for every output.
-- Nothing in mochi-apply or deploy-shell writes monitor settings; hyprctl reload re-reads this.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.25 })
-- X11 apps render at 1x instead of being upscaled (blurry); end-4 sets it too, kept here on purpose.
hl.config({ xwayland = { force_zero_scaling = true } })

-- Title bars (hyprbars), Mochi style (docs/mochi-kit K11):
-- paper bar inside the ink border, Fredoka title on the left,
-- plain circles (left to right: minimize butter, maximize mint, close peach), icons show on hover.
if hl.plugin and hl.plugin.hyprbars then
    hl.config({ plugin = { hyprbars = {
        bar_height = 44,
        bar_color = "rgb(fffaf5)",
        col = { text = "rgb(4a3530)" },
        bar_text_font = "Fredoka",
        bar_text_size = 11,
        bar_text_align = "left",
        bar_padding = 16,
        bar_button_padding = 8,
        bar_part_of_window = true,
        bar_precedence_over_border = true,
        icon_on_hover = true,
        inactive_button_color = "rgb(e5d2c4)",
        on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
    } } })
    -- Buttons are added right to left
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(ffb3a7)", fg_color = "rgb(4a3530)", size = 22, icon = "✕",
        action = [[hyprctl dispatch 'hl.dsp.window.close()']] })
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(cfe8d4)", fg_color = "rgb(4a3530)", size = 22, icon = "□",
        action = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']] })
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(ffe8a3)", fg_color = "rgb(4a3530)", size = 22, icon = "—",
        action = [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:special", follow = false })']] })
end
require("custom.mochi")
