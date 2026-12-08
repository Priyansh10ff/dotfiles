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
-- the same release written the way end-4's Super-release search bind is (the bare ALT_L form
-- does not always fire); both are transparent, so apps still see Alt go up
hl.bind("ALT + ALT_L", hl.dsp.global("quickshell:altTabCommit"), { transparent = true, release = true })
hl.bind("ALT + ALT_R", hl.dsp.global("quickshell:altTabCommit"), { transparent = true, release = true })
-- Alt let go first, Tab still down: the switch happens when Tab comes up (Tab with no Alt only
-- matches once Alt is up; the shell ignores it unless the switcher is open, apps still get Tab)
hl.bind("Tab", hl.dsp.global("quickshell:altTabTabUp"), { transparent = true, release = true })

-- ===================================================================================
-- Mochi keys. Every combo here can be changed in mochi settings (Super+I), which writes
-- ~/.config/mochi/keys.lua; a missing or broken file just means these defaults.
local mochiKeys = {
    allApps = "SUPER + R", settings = "SUPER + I", taskManager = "CTRL + SHIFT + Escape",
    layoutPicker = "SUPER + Z", adminMenu = "SUPER + SHIFT + X", files = "SUPER + E",
    displays = "SUPER + P", dashboard = "SUPER + H", saverPreview = "SUPER + CTRL + M",
    hoodie = "SUPER + SHIFT + H", throw = "SUPER + ALT + T",
}
local mochiSnapOn = true
do
    local ok, user = pcall(dofile, os.getenv("HOME") .. "/.config/mochi/keys.lua")
    if ok and type(user) == "table" then
        if user._snap == false then mochiSnapOn = false end
        for k, v in pairs(user) do
            if mochiKeys[k] and type(v) == "string" then mochiKeys[k] = v end
        end
    end
end
local function mochiBind(name, dispatcher, desc)
    pcall(hl.unbind, mochiKeys[name])
    hl.bind(mochiKeys[name], dispatcher, { description = desc })
end

-- Mochi: top-centre dashboard (N01). Super+W is the browser in end-4, so the dashboard uses Super+H.
mochiBind("dashboard", hl.dsp.global("quickshell:mochiDashboardToggle"), "Mochi: dashboard")
-- Mochi: screensaver preview (Super+Alt+M is end-4's mic mute, so Ctrl instead of Alt)
mochiBind("saverPreview", hl.dsp.global("quickshell:mochiSaverToggle"), "Mochi: screensaver preview")
-- Mochi OS #23: X-ray, hold to show what windows run and where they connect (Super+X is end-4's
-- text editor). The global dispatcher sends press and release, the shell opens/closes on them.
hl.bind("SUPER + ALT + X", hl.dsp.global("quickshell:mochiXray"), { description = "Mochi: X-ray (press; Esc closes)" })
-- Mochi OS #26: hoodie mode, the lab workspace (Super+Shift+H was free)
mochiBind("hoodie", hl.dsp.global("quickshell:mochiHoodie"), "Mochi: hoodie lab workspace")
mochiBind("throw", hl.dsp.global("quickshell:mochiThrow"), "Mochi: throw this app to a friend")

-- ===================================================================================
-- MOCHI-WIN: Windows-style keys. end-4's actions that sat on these keys are moved, never lost:
--   Super+I settings -> Super+Shift+I        Ctrl+Shift+Esc system monitor -> Ctrl+Shift+Alt+Esc
--   Super+Shift+X OCR -> Super+Shift+O       Super+P pin -> Super+Alt+P
--   Super+arrows focus -> Super+Alt+arrows   (Super+1..9 stay end-4's workspaces)
--   (Super+E stays "file manager", now Dolphin at home)
pcall(hl.unbind, "SUPER + I")
hl.bind("SUPER + SHIFT + I", hl.dsp.exec_cmd(settingsApp), { description = "App: end-4 settings" })
pcall(hl.unbind, "CTRL + SHIFT + Escape")
hl.bind("CTRL + SHIFT + ALT + Escape", hl.dsp.exec_cmd(taskManager), { description = "App: system monitor (end-4)" })
pcall(hl.unbind, "SUPER + SHIFT + X")
hl.bind("SUPER + SHIFT + O", hl.dsp.global("quickshell:regionOcr"), { description = "Utilities: Character recognition >> clipboard" })
pcall(hl.unbind, "SUPER + P")
hl.bind("SUPER + ALT + P", hl.dsp.window.pin(), { description = "Window: Pin" })
pcall(hl.unbind, "SUPER + E")

mochiBind("allApps", hl.dsp.global("quickshell:mochiAllApps"), "Mochi: all apps and run")
mochiBind("settings", hl.dsp.global("quickshell:mochiSettings"), "Mochi: settings")
mochiBind("taskManager", hl.dsp.global("quickshell:mochiTaskManager"), "Mochi: task manager")
mochiBind("layoutPicker", hl.dsp.global("quickshell:mochiLayoutPicker"), "Mochi: snap layouts")
mochiBind("adminMenu", hl.dsp.global("quickshell:mochiAdminMenu"), "Mochi: quick admin menu")
mochiBind("files", hl.dsp.exec_cmd("dolphin --new-window \"$HOME\""), "App: files (Dolphin at home)")
mochiBind("displays", hl.dsp.global("quickshell:mochiDisplays"), "Mochi: display picker")

-- Snap. Floating windows: halves, quarters (Left then Up...), maximize, restore, minimize.
-- Tiled windows: move within the layout; Up toggles maximize. Focus moved to Super+Alt+arrows.
local mochiSnapState = {}   -- address -> { at = {x,y}, size = {w,h}, slot = "left"... }
local function v2(t)
    if type(t) ~= "table" then return 0, 0 end
    return t.x or t[1] or 0, t.y or t[2] or 0
end
local function mochiArea(w)
    local m = w.monitor or hl.get_active_monitor()
    local s = m.scale or 1
    local W, H = math.floor(m.width / s), math.floor(m.height / s)
    local g = 12
    return { x = m.x + g, y = m.y + g, w = W - 2 * g, h = H - 2 * g, g = g }
end
local function mochiPlace(w, r)
    local addr = "address:" .. w.address
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(r.w), y = math.floor(r.h), window = addr }))
    hl.dispatch(hl.dsp.window.move({ x = math.floor(r.x), y = math.floor(r.y), window = addr }))
end
local function mochiSlotRect(a, slot)
    local hw, hh, g = (a.w - a.g) / 2, (a.h - a.g) / 2, a.g
    local R = {
        left = { x = a.x, y = a.y, w = hw, h = a.h }, right = { x = a.x + hw + g, y = a.y, w = hw, h = a.h },
        tl = { x = a.x, y = a.y, w = hw, h = hh }, tr = { x = a.x + hw + g, y = a.y, w = hw, h = hh },
        bl = { x = a.x, y = a.y + hh + g, w = hw, h = hh }, br = { x = a.x + hw + g, y = a.y + hh + g, w = hw, h = hh },
    }
    return R[slot]
end
local mochiNext = {
    l = { right = "restore", tr = "tl", br = "bl" },
    r = { left = "restore", tl = "tr", bl = "br" },
    u = { left = "tl", right = "tr", bl = "left", br = "right" },
    d = { left = "bl", right = "br", tl = "left", tr = "right" },
}
function mochi_snap(dir, address)
    local w = address and hl.get_window("address:" .. address) or hl.get_active_window()
    if not w then return end
    local addr = "address:" .. w.address
    if not w.floating then
        if dir == "u" then
            hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = addr }))
        elseif dir == "d" and (w.fullscreen or 0) ~= 0 then
            hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = addr }))
        else
            hl.dispatch(hl.dsp.window.move({ direction = dir, window = addr }))
        end
        return
    end
    local st = mochiSnapState[w.address]
    local cur = st and st.slot or nil
    if (w.fullscreen or 0) ~= 0 then cur = "max" end
    local target
    if cur == "max" then
        if dir == "d" then
            hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = addr }))
            if st then st.slot = st.before end
        end
        return
    end
    target = (cur and mochiNext[dir][cur]) or ({ l = "left", r = "right", u = "max", d = "min" })[dir]
    if cur and dir == "u" and not mochiNext.u[cur] then target = "max" end
    if cur and dir == "d" and not mochiNext.d[cur] then target = "restore" end
    if not st then
        local x, y = v2(w.at)
        local sw, sh = v2(w.size)
        st = { at = { x, y }, size = { sw, sh } }
        mochiSnapState[w.address] = st
    end
    if target == "max" then
        st.before = cur
        st.slot = "max"
        hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = addr }))
    elseif target == "min" then
        mochiSnapState[w.address] = nil
        hl.dispatch(hl.dsp.window.move({ workspace = "special:special", follow = false, window = addr }))
    elseif target == "restore" then
        mochiPlace(w, { x = st.at[1], y = st.at[2], w = st.size[1], h = st.size[2] })
        mochiSnapState[w.address] = nil
    else
        st.slot = target
        mochiPlace(w, mochiSlotRect(mochiArea(w), target))
    end
end
for _, d in ipairs(mochiSnapOn and { { "Left", "l" }, { "Right", "r" }, { "Up", "u" }, { "Down", "d" } } or {}) do
    pcall(hl.unbind, "SUPER + " .. d[1])
    hl.bind("SUPER + " .. d[1], function() mochi_snap(d[2]) end, { description = "Window: Snap " .. d[1] })
    hl.bind("SUPER + ALT + " .. d[1], hl.dsp.focus({ direction = d[2] }), { description = "Window: Focus " .. d[1] })
end

-- Snap layouts (Super+Z picker in the shell calls this): arranges the current workspace's
-- windows, most recently used first, into the slots of a layout. Extra windows stay as they are.
function mochi_layout(name)
    local ws = hl.get_active_workspace()
    if not ws then return end
    local list = {}
    for _, w in ipairs(ws:get_windows() or {}) do
        if w.mapped and not w.hidden and not w.pinned then table.insert(list, w) end
    end
    table.sort(list, function(a, b) return (a.focus_history_id or 99) < (b.focus_history_id or 99) end)
    if #list == 0 then return end
    local a = mochiArea(list[1])
    local g = a.g
    local halfW, halfH, thirdW = (a.w - g) / 2, (a.h - g) / 2, (a.w - 2 * g) / 3
    local bigW = (a.w - g) * 0.6
    local slots = ({
        halves = { { a.x, a.y, halfW, a.h }, { a.x + halfW + g, a.y, halfW, a.h } },
        bigTwo = { { a.x, a.y, bigW, a.h }, { a.x + bigW + g, a.y, a.w - bigW - g, halfH }, { a.x + bigW + g, a.y + halfH + g, a.w - bigW - g, halfH } },
        columns = { { a.x, a.y, thirdW, a.h }, { a.x + thirdW + g, a.y, thirdW, a.h }, { a.x + 2 * (thirdW + g), a.y, thirdW, a.h } },
        quarters = { { a.x, a.y, halfW, halfH }, { a.x + halfW + g, a.y, halfW, halfH }, { a.x, a.y + halfH + g, halfW, halfH }, { a.x + halfW + g, a.y + halfH + g, halfW, halfH } },
    })[name]
    if not slots then return end
    for i, s in ipairs(slots) do
        local w = list[i]
        if not w then break end
        local addr = "address:" .. w.address
        if (w.fullscreen or 0) ~= 0 then hl.dispatch(hl.dsp.window.fullscreen({ action = "unset", window = addr })) end
        if not w.floating then hl.dispatch(hl.dsp.window.float({ action = "enable", window = addr })) end
        mochiSnapState[w.address] = nil
        mochiPlace(w, { x = s[1], y = s[2], w = s[3], h = s[4] })
    end
end
