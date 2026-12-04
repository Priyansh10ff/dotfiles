-- Mochi look: thick ink borders, round corners, hard drop shadow, no blur
hl.config({
    general = {
        gaps_in = 8,
        gaps_out = 16,
        border_size = 3,
        col = {
            active_border = "rgb(4a3530)",
            inactive_border = "rgb(c9b2a6)",
        },
    },
    decoration = {
        rounding = 22,
        rounding_power = 2,
        blur = {
            enabled = false,
        },
        shadow = {
            enabled = true,
            sharp = true,
            range = 1,
            offset = {0, 8},
            render_power = 1,
            color = "rgba(4a3530ff)",
            color_inactive = "rgba(c9b2a6ff)",
        },
        dim_inactive = false,
    },
    misc = {
        background_color = "rgb(f7e9de)",
    },
})
