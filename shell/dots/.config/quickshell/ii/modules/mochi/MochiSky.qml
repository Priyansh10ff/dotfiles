pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.mochi

// A04: which live wallpaper scene to show. Condition from end-4's Weather (wttr.in WWO
// codes, or the same codes from ~/.local/bin/mochi-weather when wttr.in is down),
// day/night from MochiDayNight.
Singleton {
    id: root
    readonly property string code: String(Weather.data?.wCode ?? "113")
    readonly property int windKmh: parseInt(Weather.data?.wind) || 0   // "12 km/h" / "8 mph"
    readonly property bool night: MochiDayNight.isNight

    readonly property var thunderCodes: [200, 386, 389, 392, 395]
    readonly property var rainCodes: [176, 182, 185, 263, 266, 281, 284, 293, 296, 299, 302, 305, 308,
        311, 314, 317, 320, 353, 356, 359, 362, 365]
    // cloudy / fog / snow (no snow scene: it gets the quiet cloudy one)
    readonly property var cloudCodes: [116, 119, 122, 143, 248, 260, 179, 227, 230, 323, 326, 329, 332,
        335, 338, 350, 368, 371, 374, 377]

    readonly property string condition: {
        const c = parseInt(code);
        if (thunderCodes.includes(c)) return "thunder";
        if (rainCodes.includes(c)) return "rain";
        if (cloudCodes.includes(c)) return "cloudy";
        return windKmh >= 30 ? "cloudy" : "clear"; // windy -> drifting clouds
    }

    IpcHandler {
        target: "mochiSky"
        function status(): string {
            return `${root.condition} · ${root.night ? "night" : "day"} · code ${root.code} · wind ${root.windKmh}`;
        }
    }
}
