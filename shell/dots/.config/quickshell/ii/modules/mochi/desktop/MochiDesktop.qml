pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.mochi

// K01 desktop widgets, drawn on the bottom layer (under windows, click-through):
// big clock with "pm" in alert, date + weather, the GitHub card (N04) and the mascot (K10).
// Positions follow the 1440x900 board, scaled to the screen.
Scope {
    id: root
    readonly property bool night: MochiDayNight.isNight // starts the day/night wallpaper switch

    // wttr.in weather code → words
    function weatherWords(code) {
        const c = Number(code);
        const night = DateTime.clock.hours >= 18 || DateTime.clock.hours < 6;
        if (c === 113) return night ? "clear" : "sunny";
        if (c === 116) return "partly cloudy";
        if (c === 119 || c === 122) return "cloudy";
        if ([143, 248, 260].includes(c)) return "foggy";
        if ([200, 386, 389, 392, 395].includes(c)) return "stormy";
        if ([179, 227, 230, 323, 326, 329, 332, 335, 338, 368, 371, 374, 377, 350].includes(c)) return "snowy";
        return "rainy";
    }
    readonly property string weatherText: {
        const t = Weather.data?.temp ?? "";
        if (!t || t === "0°C" && Weather.data?.wCode === 0) return "";
        return `${t.replace("°C", "°").replace("°F", "°")} and ${weatherWords(Weather.data.wCode)}`;
    }

    readonly property string gpuWords: MochiMood.gpuAwake ? "gpu is awake, locked in" : "gpu is napping"
    readonly property var captions: ({
        "sleepy": "gpu is napping",
        "lockedin": "gpu is awake, locked in",
        "happy": "charging, yum",
        "hungry": "battery low, feed me",
        "oh": "oh! something new",
        "oops": "that didn't work",
        "dance": "bopping along",
        "dizzy": "whoa, dizzy",
        "yawn": "*yawn*",
        "nap": MochiMood.gpuAwake ? "napping · gpu is awake" : "napping · gpu too",
        "watch": gpuWords
    })
    readonly property string caption: captions[MochiMood.mood] ?? ""

    Variants {
        model: Quickshell.screens
        Scope {
        id: screenScope
        required property ShellScreen modelData
        readonly property real s: modelData.width / 1440
        PanelWindow {
            id: win
            readonly property ShellScreen modelData: screenScope.modelData
            screen: modelData
            readonly property real s: width / 1440
            WlrLayershell.namespace: "quickshell:mochiDesktop"
            WlrLayershell.layer: WlrLayer.Bottom
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            mask: Region { item: githubCard } // only the GitHub card takes the mouse
            visible: !GlobalStates.screenLocked

            // Clock + date/weather
            Column {
                id: clockCol
                x: 80 * win.s
                y: 64 * win.s
                spacing: 6 * win.s
                Row {
                    Text {
                        id: clockMain
                        text: { const h = DateTime.clock.hours % 12; return `${h === 0 ? 12 : h}:${String(DateTime.clock.minutes).padStart(2, "0")}`; }
                        color: Mochi.ink
                        font.family: Mochi.font; font.pixelSize: 150 * win.s; font.weight: Font.DemiBold
                        font.letterSpacing: -4 * win.s
                        lineHeight: 0.9
                    }
                    Text {
                        anchors.baseline: clockMain.baseline
                        text: DateTime.clock.hours >= 12 ? " pm" : " am"
                        color: Mochi.alert
                        font.family: Mochi.font; font.pixelSize: 44 * win.s; font.weight: Font.DemiBold
                    }
                }
                Text {
                    text: Qt.locale("en_GB").toString(DateTime.clock.date, "dddd, d MMMM").toLowerCase()
                        + (root.weatherText ? ` · ${root.weatherText}` : "")
                    color: Mochi.inkSoft
                    font.family: Mochi.font; font.pixelSize: 22 * win.s; font.weight: Font.Medium
                }
            }

            // GitHub contributions (N04): left edge on the clock's margin, top ~58% down.
            // Kept 40px above the wallpaper's bottom-left mochis (their tops are at 85.4%
            // of the height in both wallpapers) and the taskbar pill (64px + its 22px bottom gap), and
            // never above the clock/date. Card width 760*s ends left of the mascot (1060*s).
            MochiGithubCard {
                id: githubCard
                readonly property real clear: 40
                s: win.s
                x: clockCol.x
                y: Math.max(clockCol.y + clockCol.height + clear,
                    Math.min(win.height * 0.58,
                             win.height * 0.854 - clear - height,
                             win.height - (64 + 22) - clear - height))
            }

        }

        // Mascot in its own small window: its animations redraw only this surface, not the
        // whole desktop layer (clock, GitHub card). Bottom layer, click-through.
        PanelWindow {
            id: mascotWin
            readonly property real s: screenScope.s
            screen: screenScope.modelData
            WlrLayershell.namespace: "quickshell:mochiMascot"
            WlrLayershell.layer: WlrLayer.Bottom
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            anchors { top: true; left: true }
            // A06 wake-up: starts at the bottom centre (where the boot/login mochi sat), hops home
            property real mx: MochiWake.waving ? (screen.width - 300 * s) / 2 : 1060 * s
            property real my: MochiWake.waving ? screen.height - 280 * s : 470 * s
            Behavior on mx { NumberAnimation { duration: 650; easing.type: Easing.InOutQuad } }
            Behavior on my { NumberAnimation { duration: 650; easing.type: Easing.InBack; easing.overshoot: 2.2 } }
            margins { left: mx; top: my }
            implicitWidth: 300 * s
            implicitHeight: 280 * s
            mask: Region {}
            visible: !GlobalStates.screenLocked

            // Mascot: A01 living mochi (K10 moods underneath)
            MochiMascot {
                id: mascotBox
                s: mascotWin.s
                screen: screenScope.modelData
                origin: Qt.point(mascotWin.mx, mascotWin.my)
                width: 300 * mascotWin.s
                height: 240 * mascotWin.s
            }
            Text {
                anchors.horizontalCenter: mascotBox.horizontalCenter
                y: 252 * mascotWin.s
                visible: !(MochiConfig.mochiHideInFullscreen && MochiConfig.fullscreen) && !MochiWake.waving
                    && mascotWin.my === 470 * mascotWin.s
                text: root.caption
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15 * mascotWin.s
            }
        }
        }
    }
}
