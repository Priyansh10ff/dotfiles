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

    readonly property var captions: ({
        "sleepy": "gpu is napping",
        "lockedin": "gpu is awake, locked in",
        "happy": "charging, yum",
        "hungry": "battery low, feed me",
        "oh": "oh! something new",
        "oops": "that didn't work"
    })

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property ShellScreen modelData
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

            // Mascot (K10 moods) with a soft floor shadow, breathing gently
            Item {
                id: mascotBox
                x: 1060 * win.s
                y: 470 * win.s
                width: 300 * win.s
                height: 240 * win.s
                Rectangle { // floor shadow, as on the board (ink at 10%)
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.89
                    width: parent.width * 0.8
                    height: parent.height * 0.1
                    radius: height / 2
                    color: Qt.rgba(74 / 255, 53 / 255, 48 / 255, 0.10)
                }
                MochiSvg {
                    id: mascot
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.08
                    width: parent.width * 0.92
                    height: width * 150 / 190
                    svg: MochiArt.moods[MochiMood.mood]
                    transformOrigin: Item.Bottom
                    // calm breathing; a tiny hop when the mood changes
                    SequentialAnimation on scale {
                        loops: Animation.Infinite
                        running: win.visible
                        NumberAnimation { from: 1.0; to: 1.025; duration: 1800; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1.025; to: 1.0; duration: 1800; easing.type: Easing.InOutSine }
                    }
                    Behavior on svg {
                        SequentialAnimation {
                            NumberAnimation { target: mascot; property: "anchors.bottomMargin"; to: mascotBox.height * 0.14; duration: 120; easing.type: Easing.OutQuad }
                            PropertyAction {}
                            NumberAnimation { target: mascot; property: "anchors.bottomMargin"; to: mascotBox.height * 0.08; duration: 180; easing.type: Easing.OutBounce }
                        }
                    }
                }
            }
            Text {
                anchors.horizontalCenter: mascotBox.horizontalCenter
                y: 722 * win.s
                text: root.captions[MochiMood.mood] ?? ""
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15 * win.s
            }
        }
    }
}
