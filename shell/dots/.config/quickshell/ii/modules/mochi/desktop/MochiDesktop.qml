pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.mochi
import qs.modules.mochi.crown
import qs.modules.mochi.taste
import qs.modules.mochi.link
import qs.modules.mochi.menu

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
    readonly property string caption: MochiCrown.active ? "admin power is on" : (captions[MochiMood.mood] ?? "")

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
            // only the GitHub card takes the mouse; with right-click menus on, the whole desktop does
            // (right-click = the desktop menu, MOCHI-WIN #7; left clicks still do nothing here)
            mask: MochiConfig.rightClickMenus ? wholeMask : cardMask
            property Region cardMask: Region { item: githubCard }
            property Region wholeMask: Region { item: desktopClicks }
            visible: !GlobalStates.screenLocked
            MouseArea {
                id: desktopClicks
                anchors.fill: parent
                z: -1
                acceptedButtons: Qt.RightButton
                onClicked: MochiWinKeys.desktopMenu()
            }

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
            readonly property real headroom: 70 * s     // OS-1: hats and growth above the head
            Behavior on mx { NumberAnimation { duration: 650; easing.type: Easing.InOutQuad } }
            Behavior on my { NumberAnimation { duration: 650; easing.type: Easing.InBack; easing.overshoot: 2.2 } }
            margins { left: mx; top: my - headroom }
            implicitWidth: 300 * s
            implicitHeight: 280 * s + headroom
            // OS-2 #31: only the mascot's body takes input, as a drop target for the tasting room
            property Region dropMask: Region { item: dropZone }
            property Region noMask: Region {}
            mask: MochiConfig.tastingRoom ? dropMask : noMask
            visible: !GlobalStates.screenLocked

            // Mascot: A01 living mochi (K10 moods underneath)
            MochiMascot {
                id: mascotBox
                // OS-3 #3: while your mochi is out visiting it walks off to the right; the
                // dashed "out visiting" outline is drawn by link/MochiLinkLayer.qml
                readonly property bool away: MochiConfig.visits && !!MochiLink.visitOut
                transform: Translate { x: mascotBox.away ? 360 * mascotWin.s : 0
                    Behavior on x { NumberAnimation { duration: 1400; easing.type: Easing.InOutQuad } } }
                opacity: away ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 1400; easing.type: Easing.InQuad } }
                s: mascotWin.s
                screen: screenScope.modelData
                origin: Qt.point(mascotWin.mx, mascotWin.my)
                y: mascotWin.headroom
                width: 300 * mascotWin.s
                height: 240 * mascotWin.s
            }
            Item {
                id: dropZone
                x: mascotBox.x + mascotBox.width * 0.18; y: mascotBox.y + mascotBox.height * 0.3
                width: mascotBox.width * 0.64; height: mascotBox.height * 0.62
                DropArea {
                    id: tasteDrop
                    anchors.fill: parent
                    enabled: MochiConfig.tastingRoom
                    keys: ["text/uri-list"]
                    onDropped: drop => {
                        if (drop.hasUrls && drop.urls.length) { MochiTaste.taste(drop.urls[0].toString()); drop.accept(); }
                    }
                }
            }
            // unlock hello: a speech bubble in the headroom above the head
            Rectangle {
                id: helloBubble
                readonly property bool on: MochiWake.greeting !== "" && !mascotBox.away
                anchors.horizontalCenter: mascotBox.horizontalCenter
                y: 6 * mascotWin.s
                width: Math.min(helloText.implicitWidth + 32 * mascotWin.s, mascotWin.width - 8)
                height: 42 * mascotWin.s
                radius: height / 2
                color: Mochi.paper
                border.width: 3; border.color: Mochi.ink
                scale: on ? 1 : 0
                transformOrigin: Item.Bottom
                Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2 } }
                Rectangle { // shadow
                    z: -1; anchors.fill: parent; anchors.topMargin: 4 * mascotWin.s; anchors.bottomMargin: -4 * mascotWin.s
                    radius: parent.radius; color: Mochi.ink
                }
                Text {
                    id: helloText
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - 24 * mascotWin.s)
                    elide: Text.ElideRight
                    text: MochiWake.greeting || " "
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17 * mascotWin.s; font.weight: Font.DemiBold
                }
            }
            Text {
                visible: tasteDrop.containsDrag
                anchors { horizontalCenter: mascotBox.horizontalCenter; bottom: dropZone.top; bottomMargin: 6 }
                text: "let me taste it"
                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15 * mascotWin.s; font.weight: Font.DemiBold
            }
            Text {
                anchors.horizontalCenter: mascotBox.horizontalCenter
                y: mascotWin.headroom + 252 * mascotWin.s
                visible: !(MochiConfig.mochiHideInFullscreen && MochiConfig.fullscreen) && !MochiWake.waving
                    && mascotWin.my === 470 * mascotWin.s && !mascotBox.away
                text: root.caption
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15 * mascotWin.s
            }
        }
        }
    }
}
