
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
