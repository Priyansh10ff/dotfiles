pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower
import qs

// MOCHI-ALIVE switches (~/.config/mochi/config.json, stow package home/mochi) and the
// shared pause rule. A missing file or key means "on". Edits apply live.
Singleton {
    id: root

    property var raw: ({})
    function on(key) { return raw[key] !== false; }

    readonly property bool squishyWindows: on("squishyWindows") // read by Hyprland (custom/mochi.lua)
    readonly property bool flavours: on("flavours")
    readonly property bool livingMochi: on("livingMochi")
    readonly property bool mochiWatchCursor: livingMochi && on("mochiWatchCursor")
    readonly property bool mochiDance: livingMochi && on("mochiDance")
    readonly property bool mochiDizzy: livingMochi && on("mochiDizzy")
    readonly property bool mochiNaps: livingMochi && on("mochiNaps")
    readonly property bool mochiHideInFullscreen: livingMochi && on("mochiHideInFullscreen")
    readonly property bool bongo: on("bongo")
    readonly property bool island: on("island")
    readonly property bool liveWallpaper: on("liveWallpaper")
    readonly property bool cameraScreenshot: on("cameraScreenshot")
    readonly property bool lockGuard: on("lockGuard")
    readonly property bool wakeUp: on("wakeUp")

    FileView {
        id: file
        path: `${Quickshell.env("HOME")}/.config/mochi/config.json`
        watchChanges: true
        printErrors: false
        onFileChanged: if (file.loaded) reload() // not during the first load
        onLoaded: {
            try { root.raw = JSON.parse(text()) ?? {}; }
            catch (e) { console.warn("[MochiConfig] bad config.json, everything stays on"); root.raw = {}; }
        }
        onLoadFailed: root.raw = {}
    }

    // Pause rule: animations stop in fullscreen, while locked and on power-saver.
    // (The lock screen itself ignores `locked`.)
    readonly property HyprlandMonitor focusedMonitor: Hyprland.focusedMonitor
    readonly property bool fullscreen: {
        const ws = focusedMonitor?.activeWorkspace;
        if (!ws) return false;
        return ws.toplevels.values.some(t => t.wayland?.fullscreen);
    }
    readonly property bool locked: GlobalStates.screenLocked
    readonly property bool powerSaver: PowerProfiles.profile === PowerProfile.PowerSaver
    readonly property bool paused: fullscreen || locked || powerSaver
}
