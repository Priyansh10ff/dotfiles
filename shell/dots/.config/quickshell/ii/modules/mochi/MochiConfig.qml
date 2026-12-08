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

    // MOCHI-OS batch 1: "life": { enable, birthday ("MM-DD" or "YYYY-MM-DD", empty = unknown) },
    // "sudoCrown", "xray"
    readonly property var life: (raw.life && typeof raw.life === "object") ? raw.life : ({})
    readonly property bool lifeEnable: life.enable !== false
    readonly property string lifeBirthday: typeof life.birthday === "string" ? life.birthday : ""
    readonly property bool sudoCrown: on("sudoCrown")
    readonly property bool xray: on("xray")
    // MOCHI-OS batch 2 (security set)
    readonly property bool trap: on("trap")
    readonly property bool sixthSense: on("sixthSense")
    readonly property bool bubble: on("bubble")
    readonly property bool glassPipe: on("glassPipe")
    readonly property bool radar: on("radar")
    readonly property bool hoodie: on("hoodie")
    readonly property bool tastingRoom: on("tastingRoom")
    readonly property bool dojo: on("dojo")
    // MOCHI-OS batch 3 (link between laptops); the dashboard's "link off" is a runtime switch in mochi-linkd
    readonly property bool link: on("link")
    readonly property bool visits: link && on("visits")
    readonly property bool portal: link && on("portal")
    readonly property bool liveWindow: link && on("liveWindow")
    readonly property bool borrowGpu: link && on("borrowGpu")

    // MOCHI-SAVER: "saver": { enable, startAfterSec, tint, count, clock, weatherExtras }
    readonly property var saver: (raw.saver && typeof raw.saver === "object") ? raw.saver : ({})
    readonly property bool saverEnable: saver.enable !== false
    readonly property int saverStartAfterSec: Math.max(10, parseInt(saver.startAfterSec) || 60)
    readonly property string saverTint: ["light", "medium", "strong", "hide"].includes(saver.tint) ? saver.tint : "medium"
    readonly property var saverCount: saver.count ?? "auto"     // "auto" (8-12 by screen area) or a number
    readonly property bool saverClock: saver.clock !== false
    readonly property string saverClockStyle: saver.clockStyle === "pill" ? "pill" : "cute"   // "cute" clock mochi on the ground, or the old corner pill
    readonly property bool saverWeatherExtras: saver.weatherExtras !== false

    // MOCHI-WIN: dotted lookup ("windowsKeys.superNumber"), missing = def
    function get(path, def) {
        let cur = raw;
        for (const k of path.split(".")) {
            if (cur === null || typeof cur !== "object" || !(k in cur)) return def;
            cur = cur[k];
        }
        return cur;
    }
    // MOCHI-WIN: Windows-style keys and the apps around them
    readonly property bool allApps: get("windowsKeys.allApps", true) !== false
    readonly property bool taskManager: get("windowsKeys.taskManager", true) !== false
    readonly property bool rightClickMenus: get("windowsKeys.menus", true) !== false
    readonly property bool layoutPicker: get("windowsKeys.snap", true) !== false
    readonly property bool fileSearch: get("launcher.fileSearch", true) !== false
    readonly property bool noRecents: get("privacy.noRecents", false) === true

    // MOCHI-OS-4: the four demos are off until switched on; walk-away lock needs a chosen phone
    readonly property bool demoQr: get("demos.qr", false) === true
    readonly property bool demoPhoto: get("demos.photo", false) === true
    readonly property bool demoShouts: get("demos.shouts", false) === true
    readonly property bool demoGlobe: get("demos.globe", false) === true
    readonly property bool walkAway: get("walkAway.enable", true) !== false
    readonly property string walkAwayDevice: typeof get("walkAway.device", "") === "string" ? get("walkAway.device", "") : ""
    readonly property int walkAwayThreshold: Math.max(-100, Math.min(-30, parseInt(get("walkAway.threshold", -75)) || -75))
    readonly property int walkAwayTimeout: Math.max(5, Math.min(120, parseInt(get("walkAway.timeout", 10)) || 10))
    readonly property bool walkAwayAutoUnlock: get("walkAway.autoUnlock", false) === true
    readonly property bool pocket: get("pocket.enable", true) !== false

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
