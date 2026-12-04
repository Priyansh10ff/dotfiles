
if hl.plugin and hl.plugin.hyprbars then
    hl.config({ plugin = { hyprbars = {
        bar_height = 28,
        bar_text_size = 11,
        on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']],
    } } })
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(e81123)", fg_color = "rgb(ffffff)", size = 16, icon = "✕",
        action = [[hyprctl dispatch 'hl.dsp.window.close()']] })
    hl.plugin.hyprbars.add_button({ bg_color = "rgba(ffffff22)", fg_color = "rgb(ffffff)", size = 16, icon = "□",
        action = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']] })
    hl.plugin.hyprbars.add_button({ bg_color = "rgba(ffffff22)", fg_color = "rgb(ffffff)", size = 16, icon = "—",
        action = [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:special", follow = false })']] })
end
require("custom.mochi")
