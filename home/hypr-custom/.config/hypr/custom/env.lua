
-- Intel only, so the NVIDIA card can sleep (Hyprland held it open and awake before).
-- Plugging a monitor into HDMI (wired to the NVIDIA card)? Put the NVIDIA card back and log in again:
--   hl.env("AQ_DRM_DEVICES", "/dev/dri/intel-igpu:/dev/dri/nvidia-dgpu")
hl.env("AQ_DRM_DEVICES", "/dev/dri/intel-igpu")

-- Mochi: the shell and everything Hyprland starts must find the helpers in ~/.local/bin
-- (mochi-config, mochi-taskmgr, mochi-apps, mochi-files, mochi-style-apps...). Without this,
-- Quickshell started by Hyprland can't run any of them.
do
    local home = os.getenv("HOME") or ""
    local path = os.getenv("PATH") or "/usr/local/bin:/usr/bin"
    if not (":" .. path .. ":"):find(":" .. home .. "/.local/bin:", 1, true) then
        hl.env("PATH", home .. "/.local/bin:" .. path)
    end
end
