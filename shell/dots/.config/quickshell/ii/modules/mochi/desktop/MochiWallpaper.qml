pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services
import qs.modules.mochi

// A04 live weather wallpaper. Same composition as wallpaper-desktop.png (2560x1600 design:
// big mochi + mint mochi bottom-left, dot texture; the third mochi is the live mascot).
// Shown by Background.qml only while the picked wallpaper is a Mochi one; the PNGs stay for
// lock / login / boot and as the fallback. Static parts are one SVG per scene (rebuilt only
// when the scene changes); at most 17 animated items; nothing runs per frame in JS.
Item {
    id: root
    property ShellScreen screen
    readonly property real u: width / 2560                 // design px -> logical px
    readonly property real dpr: Hyprland.monitorFor(screen)?.scale ?? 1
    readonly property string ink: "#4a3530"

    // ---- scene ----
    readonly property string condition: MochiSky.condition   // clear | rain | cloudy | thunder
    readonly property bool night: MochiSky.night
    readonly property bool wet: condition === "rain" || condition === "thunder"
    readonly property color tint: night ? "#e4e2ef"
        : wet ? "#dfe6ee"
        : condition === "cloudy" ? "#ece6e2"
        : MochiFlavour.tint
    property bool startled: false

    // ---- pause: only animate while someone can see it ----
    readonly property HyprlandMonitor monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property int activeWs: monitor?.activeWorkspace?.id ?? -1
    // windows on the active workspace hide at least half of it (tiled windows barely overlap)
    readonly property bool covered: HyprlandData.windowList
        .filter(w => w.workspace?.id === activeWs && !w.hidden)
        .reduce((sum, w) => sum + w.size[0] * w.size[1], 0) >= 0.5 * (screen?.width ?? 1) * (screen?.height ?? 1)
    readonly property bool animate: visible && !covered && !MochiConfig.paused

    // y for things standing on the bottom edge (keeps them on the floor on other aspect ratios)
    function floorY(designY) { return height - (1600 - designY) * u; }

    component Art: Image {
        property string svg: ""
        source: svg.length ? MochiArt.uri(svg) : ""
        sourceSize.width: Math.ceil(width * root.dpr)
        sourceSize.height: Math.ceil(height * root.dpr)
        smooth: true
        cache: false
    }

    // ---- static layer: tint, 12px dot texture, moon + specks at night ----
    Art {
        anchors.fill: parent
        svg: {
            const a = root.night ? 0.075 : 0.055;
            let sky = "";
            if (root.night && root.condition === "clear") {
                sky = `<g transform="translate(1240 110) scale(0.9)"><path d="M110 20 A 80 80 0 1 0 180 140 A 62 62 0 1 1 110 20 Z" fill="#ffe8a3" stroke="${root.ink}" stroke-width="9" stroke-linejoin="round"/></g>`
                    + [[880, 250], [1150, 300], [1480, 200], [1720, 260], [1380, 420]].map(p => `<circle cx="${p[0]}" cy="${p[1]}" r="5" fill="${root.ink}"/>`).join("");
            }
            return `<svg xmlns="http://www.w3.org/2000/svg" width="2560" height="1600" viewBox="0 0 2560 1600" preserveAspectRatio="xMidYMax slice">`
                + `<defs><pattern id="d" width="12" height="12" patternUnits="userSpaceOnUse"><circle cx="5.5" cy="5.5" r="2.9" fill="${root.ink}" fill-opacity="${a}"/></pattern></defs>`
                + `<rect width="2560" height="1600" fill="${root.tint}"/><rect width="2560" height="1600" fill="url(#d)"/>${sky}</svg>`;
        }
    }

    // ---- clear day: sun with slowly turning rays ----
    Item {
        visible: !root.night && root.condition === "clear"
        x: (1330 - 130) * root.u; y: (200 - 130) * root.u
        width: 260 * root.u; height: width
        Art {
            anchors.fill: parent
            svg: `<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120" viewBox="0 0 120 120"><path d="M60 6v14M60 100v14M6 60h14M100 60h14M22 22l10 10M88 88l10 10M22 98l10-10M88 32l10-10" stroke="${root.ink}" stroke-width="5" stroke-linecap="round"/></svg>`
            RotationAnimation on rotation {
                running: root.animate && parent.visible
                from: 0; to: 360; duration: 24000; loops: Animation.Infinite
            }
        }
        Art {
            anchors.fill: parent
            svg: `<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120" viewBox="0 0 120 120"><circle cx="60" cy="60" r="28" fill="#ffe8a3" stroke="${root.ink}" stroke-width="5"/></svg>`
        }
    }

    // ---- clear night: softly blinking stars (positions from wallpaper-night.png) ----
    Repeater {
        model: root.night && root.condition === "clear" ? [[1000, 200, 84, 3000], [1640, 144, 50, 4000], [1556, 356, 60, 5000], [930, 420, 46, 3500]] : []
        delegate: Art {
            id: star
            required property var modelData
            x: (modelData[0] - modelData[2] / 2) * root.u
            y: (modelData[1] - modelData[2] / 2) * root.u
            width: modelData[2] * root.u; height: width
            svg: `<svg xmlns="http://www.w3.org/2000/svg" width="84" height="84" viewBox="-42 -6 84 84"><path d="M0 0 l12 26 28 4 -20 20 5 28 -25 -13 -25 13 5 -28 -20 -20 28 -4z" fill="#ffe8a3" stroke="${root.ink}" stroke-width="6" stroke-linejoin="round"/></svg>`
            SequentialAnimation on opacity {
                running: root.animate
                loops: Animation.Infinite
                PauseAnimation { duration: star.modelData[3] * 0.6 }
                NumberAnimation { to: 0.35; duration: 600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 600; easing.type: Easing.InOutSine }
                onRunningChanged: if (!running) star.opacity = 1
            }
        }
    }

    // ---- clouds: two grey rain clouds, or three soft ones for cloudy / windy / fog ----
    Repeater {
        model: root.wet ? [[1000, 140, 300, 9000], [1750, 280, 360, 11000]]
            : root.condition === "cloudy" ? [[930, 120, 330, 9000], [1450, 300, 260, 13000], [1900, 140, 360, 11000]] : []
        delegate: Art {
            id: cloud
            required property var modelData
            x: modelData[0] * root.u
            y: modelData[1] * root.u
            width: modelData[2] * root.u; height: width * 80 / 150
            svg: `<svg xmlns="http://www.w3.org/2000/svg" width="150" height="80" viewBox="0 0 150 80"><path d="M30 70 a24 24 0 0 1 4 -47 a32 32 0 0 1 60 -4 a26 26 0 0 1 24 51 Z" fill="${root.wet ? "#eef1f6" : root.night ? "#f4f2f9" : "#fffaf5"}" stroke="${root.ink}" stroke-width="5" stroke-linejoin="round"/></svg>`
            transform: Translate { id: drift }
            SequentialAnimation {
                running: root.animate
                loops: Animation.Infinite
                NumberAnimation { target: drift; property: "x"; to: 40 * root.u; duration: cloud.modelData[3] / 2; easing.type: Easing.InOutSine }
                NumberAnimation { target: drift; property: "x"; to: -40 * root.u; duration: cloud.modelData[3]; easing.type: Easing.InOutSine }
                NumberAnimation { target: drift; property: "x"; to: 0; duration: cloud.modelData[3] / 2; easing.type: Easing.InOutSine }
            }
        }
    }

    // ---- rain: 13 drops, falling behind the mochis ----
    Repeater {
        model: root.wet ? [[90, 2.0, 0], [620, 2.4, 700], [880, 1.9, 300], [1060, 2.2, 1100], [1240, 2.0, 500],
            [1420, 2.5, 200], [1600, 2.1, 900], [1760, 1.8, 400], [1930, 2.3, 1300], [2090, 2.0, 100],
            [2250, 2.4, 800], [2420, 1.9, 600], [760, 2.2, 1500]] : []
        delegate: Rectangle {
            id: drop
            required property var modelData
            x: modelData[0] * root.u
            y: -60 * root.u
            width: 10 * root.u; height: 30 * root.u; radius: width / 2
            color: "#9cc7f0"
            border.width: Math.max(1, 3 * root.u); border.color: root.ink
            SequentialAnimation {
                running: root.animate
                loops: Animation.Infinite
                PauseAnimation { duration: drop.modelData[2] }
                NumberAnimation { target: drop; property: "y"; from: -60 * root.u; to: root.height + 20; duration: drop.modelData[1] * 1000; easing.type: Easing.Linear }
            }
        }
    }

    // ---- the two wallpaper mochis (faces follow the weather) ----
    Art { // big mochi (+ accent umbrella when it rains)
        x: 130 * root.u
        y: root.floorY(1100)
        width: 380 * root.u; height: 500 * root.u
        svg: {
            const ink = root.ink, b = MochiFlavour.target.toString();
            const line = (d, w) => `<path d="${d}" fill="none" stroke="${ink}" stroke-width="${w}" stroke-linecap="round"/>`;
            const smile = line("M169 408 q 22 16 44 0", 8);
            const closed = line("M134 376 q 16 12 32 0 M216 376 q 16 12 32 0", 8);
            let face;
            if (root.startled)
                face = `<circle cx="150" cy="378" r="15" fill="${ink}"/><circle cx="232" cy="378" r="15" fill="${ink}"/><circle cx="155" cy="372" r="5" fill="#fffaf5"/><circle cx="237" cy="372" r="5" fill="#fffaf5"/><ellipse cx="191" cy="418" rx="9" ry="12" fill="${ink}"/>`;
            else if (root.night)
                face = closed + line("M182 412 q 9 7 18 0", 7);
            else if (root.condition === "cloudy")
                face = closed + smile;
            else
                face = `<circle cx="150" cy="380" r="11" fill="${ink}"/><circle cx="232" cy="380" r="11" fill="${ink}"/>` + smile;
            const umbrella = root.wet
                ? `<g transform="translate(9.5 304) scale(1.2)"><path d="M150 -30 v 50" stroke="${ink}" stroke-width="7" stroke-linecap="round"/><path d="M40 -20 a110 90 0 0 1 220 0 q -27 -18 -55 0 q -27 -18 -55 0 q -27 -18 -55 0 q -27 -18 -55 0 Z" fill="${b}" stroke="${ink}" stroke-width="7" stroke-linejoin="round"/></g>`
                : "";
            return `<svg xmlns="http://www.w3.org/2000/svg" width="380" height="500" viewBox="0 0 380 500">`
                + `<path d="M20 530 L20 480 A169.5 209 0 0 1 359 480 L359 530 Z" fill="#fffaf5" stroke="${ink}" stroke-width="10"/>`
                + `<ellipse cx="116" cy="414" rx="20" ry="11" fill="${b}"/><ellipse cx="266" cy="414" rx="20" ry="11" fill="${b}"/>`
                + face + umbrella + `</svg>`;
        }
    }
    Art { // mint mochi
        x: 546 * root.u
        y: root.floorY(1440)
        width: 210 * root.u; height: 160 * root.u
        svg: {
            const ink = root.ink;
            const line = (d, w) => `<path d="${d}" fill="none" stroke="${ink}" stroke-width="${w}" stroke-linecap="round"/>`;
            const dots = (r) => `<circle cx="84" cy="110" r="${r}" fill="${ink}"/><circle cx="126" cy="110" r="${r}" fill="${ink}"/>`;
            let face;
            if (root.startled) face = dots(9) + `<ellipse cx="105" cy="130" rx="6" ry="8" fill="${ink}"/>`;
            else if (root.night) face = line("M76 108 q 8 7 16 0 M118 108 q 8 7 16 0", 6);
            else if (root.condition === "cloudy") face = line("M76 110 h 16 M118 110 h 16 M97 128 h 16", 6);
            else if (root.wet) face = dots(7) + line("M95 128 h 20", 6);
            else face = dots(7) + line("M93 124 q 12 9 24 0", 6);
            return `<svg xmlns="http://www.w3.org/2000/svg" width="210" height="160" viewBox="0 0 210 160">`
                + `<path d="M15 180 L15 160 A88.5 105 0 0 1 192 160 L192 180 Z" fill="#cfe8d4" stroke="${ink}" stroke-width="8"/>${face}</svg>`;
        }
    }

    // ---- thunder: an occasional flash + startled faces ----
    Rectangle {
        id: flash
        anchors.fill: parent
        color: "#ffffff"
        opacity: 0
        visible: opacity > 0
    }
    SequentialAnimation {
        id: flashAnim
        NumberAnimation { target: flash; property: "opacity"; to: 0.75; duration: 70 }
        NumberAnimation { target: flash; property: "opacity"; to: 0.1; duration: 90 }
        NumberAnimation { target: flash; property: "opacity"; to: 0.6; duration: 60 }
        NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 380; easing.type: Easing.OutQuad }
    }
    Timer {
        id: thunderTimer
        running: root.animate && root.condition === "thunder"
        repeat: true
        interval: 9000
        onTriggered: {
            interval = 8000 + Math.floor(Math.random() * 9000); // next one in 8-17s
            flashAnim.restart();
            root.startled = true;
            calmTimer.restart();
        }
    }
    Timer { id: calmTimer; interval: 1100; onTriggered: root.startled = false }
}
