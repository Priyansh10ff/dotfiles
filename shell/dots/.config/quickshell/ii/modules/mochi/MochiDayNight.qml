pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common

// Day/night Mochi wallpaper: day from sunrise to sunset, night otherwise.
// Sunrise/sunset come from end-4's Weather service (wttr.in astronomy); until it has
// them (or if weather is off) the fixed times 06:30 / 18:30 are used.
// Only switches while the current wallpaper is one of the Mochi wallpapers, so a
// wallpaper picked in end-4's picker is left alone. Colours don't change: matugen
// stays off (appearance.wallpaperTheming.enableAppsAndShell = false).
Singleton {
    id: root

    readonly property string dir: `${Quickshell.env("HOME")}/.local/share/mochi`
    // The desktop uses copies without the static bottom-right mochi, because the live
    // mascot sits there (scripts/make-mochi-desktop-wallpaper.py).
    readonly property string dayWallpaper: `${dir}/wallpaper-desktop.png`
    readonly property string nightWallpaper: `${dir}/wallpaper-night-desktop.png`
    readonly property var mochiNames: ["wallpaper.png", "wallpaper-desktop.png",
        "wallpaper-night.png", "wallpaper-night-desktop.png"]

    readonly property int fallbackSunrise: 6 * 60 + 30
    readonly property int fallbackSunset: 18 * 60 + 30

    property bool isNight: false
    property int sunrise: fallbackSunrise // minutes after midnight
    property int sunset: fallbackSunset

    // "07:02 AM" -> 422; anything unreadable -> -1
    function parseTime(t) {
        const m = String(t ?? "").trim().match(/^(\d{1,2}):(\d{2})\s*([AaPp][Mm])?$/);
        if (!m) return -1;
        let h = parseInt(m[1]);
        const min = parseInt(m[2]);
        if (m[3]) {
            const pm = m[3].toLowerCase() === "pm";
            if (h === 12) h = pm ? 12 : 0;
            else if (pm) h += 12;
        }
        if (h > 23 || min > 59) return -1;
        return h * 60 + min;
    }

    function isMochiWallpaper(path) {
        const p = String(path ?? "");
        const name = p.split("/").pop();
        return p.includes("/mochi/") && root.mochiNames.includes(name);
    }

    function check() {
        const rise = parseTime(Weather.data?.sunrise);
        const set = parseTime(Weather.data?.sunset);
        const valid = rise >= 0 && set > rise;
        root.sunrise = valid ? rise : root.fallbackSunrise;
        root.sunset = valid ? set : root.fallbackSunset;

        const now = new Date();
        const minutes = now.getHours() * 60 + now.getMinutes();
        root.isNight = minutes < root.sunrise || minutes >= root.sunset;

        const current = Config.options.background.wallpaperPath;
        if (!root.isMochiWallpaper(current)) return; // someone picked another wallpaper
        const target = root.isNight ? root.nightWallpaper : root.dayWallpaper;
        if (current !== target) {
            console.log(`[MochiDayNight] ${root.isNight ? "night" : "day"} -> ${target}`);
            Config.options.background.wallpaperPath = target;
        }
    }

    Timer {
        interval: 60 * 1000
        running: Config.ready
        repeat: true
        triggeredOnStart: true
        onTriggered: root.check()
    }
    Connections {
        target: Weather
        function onDataChanged() { root.check(); }
    }

    IpcHandler {
        target: "mochiDayNight"
        function check(): void { root.check() }
        function status(): string {
            const f = m => `${Math.floor(m / 60)}:${String(m % 60).padStart(2, "0")}`;
            return `${root.isNight ? "night" : "day"} · sunrise ${f(root.sunrise)} · sunset ${f(root.sunset)} · ${Config.options.background.wallpaperPath}`;
        }
    }
}
