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

-- A05 squishy windows: bouncy curves, everything 0.3s or shorter (speed is in 100ms units).
-- Switch: "squishyWindows" in ~/.config/mochi/config.json (false = end-4's animations).
-- Jelly wobble while dragging needs a plugin that doesn't exist for this Hyprland: left out.
local function mochi_enabled(key)
    local f = io.open(os.getenv("HOME") .. "/.config/mochi/config.json", "r")
    if not f then return true end
    local s = f:read("*a")
    f:close()
    return not s:match('"' .. key .. '"%s*:%s*false')
end

if mochi_enabled("squishyWindows") then
    -- overshoot: goes ~6% past the end, then settles (pops in a little too big)
    hl.curve("mochiPop", { type = "bezier", points = {{0.34, 1.56}, {0.64, 1.0}} })
    -- one small bounce against the edge
    hl.curve("mochiBounce", { type = "bezier", points = {{0.25, 1.2}, {0.5, 1.0}} })
    -- squish away: accelerates out
    hl.curve("mochiSquish", { type = "bezier", points = {{0.5, 0.0}, {0.75, 0.0}} })

    hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.5, bezier = "mochiPop", style = "popin 80%" })
    hl.animation({ leaf = "fadeIn", enabled = true, speed = 2, bezier = "mochiBounce" })
    hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "mochiSquish", style = "gnomed" })
    hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.5, bezier = "mochiSquish" })
    hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.5, bezier = "mochiBounce", style = "slide" })
    hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "mochiBounce", style = "slide" })
    hl.animation({ leaf = "layersIn", enabled = true, speed = 2.5, bezier = "mochiPop", style = "popin 85%" })
    hl.animation({ leaf = "layersOut", enabled = true, speed = 1.8, bezier = "mochiSquish", style = "popin 90%" })
end
