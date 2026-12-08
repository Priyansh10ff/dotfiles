pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.services
import qs.modules.mochi
import qs.modules.mochi.life
import qs.modules.mochi.guard
import qs.modules.mochi.link

// A01 living mochi: the desktop mascot. Faces from the A01 board (300x240 art), drawn as
// one SVG per state (rebuilt only when the state changes) plus two QML pupils that follow
// the pointer. Click-through (the desktop window's mask leaves it out).
// Runs nothing while covered by a window, in fullscreen, locked or on power-saver.
Item {
    id: root
    property real s: 1                      // desktop scale (screen width / 1440)
    property ShellScreen screen
    property point origin: Qt.point(x, y)   // top-left on the screen (it may sit in its own window)
    readonly property string mood: MochiMood.mood
    readonly property bool living: MochiConfig.livingMochi

    // ---- visibility: only animate / poll while someone can actually see mochi ----
    readonly property HyprlandMonitor monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property int activeWs: monitor?.activeWorkspace?.id ?? -1
    readonly property rect globalRect: Qt.rect((screen?.x ?? 0) + origin.x, (screen?.y ?? 0) + origin.y, width, height)
    readonly property bool covered: HyprlandData.windowList.some(w => w.workspace?.id === activeWs && !w.hidden
        && w.at[0] < globalRect.x + globalRect.width && w.at[0] + w.size[0] > globalRect.x
        && w.at[1] < globalRect.y + globalRect.height && w.at[1] + w.size[1] > globalRect.y)
    readonly property bool sunk: MochiConfig.mochiHideInFullscreen && MochiConfig.fullscreen
    readonly property bool animate: visible && !covered && !MochiConfig.paused

    // ---- art ----
    readonly property real k: art.width / 300   // art units -> pixels
    readonly property string ink: "#4a3530"
    readonly property string blushColor: MochiFlavour.target.toString()
    readonly property bool waving: MochiWake.waving || MochiWake.hello   // A06 hello wave; also after every unlock
    readonly property bool composed: waving || (living && ["watch", "dance", "dizzy", "yawn", "nap"].includes(mood))
    readonly property bool usePupils: composed && mood === "watch" && !waving
    property bool shy: false

    function face() {
        const B = `<path d="M30 200 C 20 110 80 40 150 40 C 220 40 280 110 270 200 C 230 215 70 215 30 200 Z" fill="#fffaf5" stroke="${ink}" stroke-width="7"/>`;
        const blush = (rx, ry) => `<ellipse cx="88" cy="152" rx="${rx}" ry="${ry}" fill="${blushColor}"/><ellipse cx="212" cy="152" rx="${rx}" ry="${ry}" fill="${blushColor}"/>`;
        const line = (d, w) => `<path d="${d}" fill="none" stroke="${ink}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
        const closed = line("M103 123 q 12 10 24 0 M173 123 q 12 10 24 0", 7);
        const zz = `<text x="240" y="64" font-family="Fredoka" font-size="30" font-weight="600" fill="${ink}">z</text><text x="266" y="36" font-family="Fredoka" font-size="20" font-weight="600" fill="${ink}">z</text>`;
        const band = (MochiMood.gpuAwake || MochiLink.lending) ? `<path d="M46 98 C 106 78 194 78 254 98" fill="none" stroke="#e07a6a" stroke-width="15" stroke-linecap="round"/>` : "";
        let f = "";
        switch (waving ? "wave" : mood) {
        case "wave": // A06 step 4: happy eyes, open smile
            f = blush(15, 8) + `<circle cx="115" cy="125" r="9" fill="${ink}"/><circle cx="185" cy="125" r="9" fill="${ink}"/>`
                + `<path d="M134 146 q 16 16 32 0 Z" fill="#e07a6a" stroke="${ink}" stroke-width="6" stroke-linejoin="round"/>`;
            break;
        case "watch":
            f = shy ? blush(19, 10) + line("M136 152 q 7 -6 14 0 q 7 6 14 0", 6)
                    : blush(15, 8) + line("M138 148 q 12 11 24 0", 7);
            break;
        case "dance":
            f = blush(15, 8) + line("M103 129 q 12 -12 24 0 M173 129 q 12 -12 24 0", 7)
                + `<path d="M132 146 q 18 20 36 0 Z" fill="#e07a6a" stroke="${ink}" stroke-width="6" stroke-linejoin="round"/>`;
            break;
        case "dizzy":
            f = blush(15, 8) + line("M104 125 a11 11 0 1 1 11 11 a7 7 0 1 1 -7 -7 a3.5 3.5 0 1 1 3.5 3.5 M174 125 a11 11 0 1 1 11 11 a7 7 0 1 1 -7 -7 a3.5 3.5 0 1 1 3.5 3.5", 5)
                + line("M132 154 q 9 -8 18 0 q 9 8 18 0", 6);
            break;
        case "yawn":
            f = blush(15, 8) + closed
                + `<ellipse cx="150" cy="158" rx="15" ry="19" fill="${ink}"/><ellipse cx="150" cy="166" rx="9" ry="8" fill="#e07a6a"/>`;
            break;
        case "nap":
            f = blush(15, 8) + closed + line("M141 152 q 9 7 18 0", 6) + zz;
            break;
        }
        return `<svg xmlns="http://www.w3.org/2000/svg" width="300" height="240" viewBox="0 0 300 240">${B}${band}${f}</svg>`;
    }

    // ---- pointer (A01: Hyprland's request socket, max 8 Hz, only while watching) ----
    property point pointer: Qt.point(-1, -1)
    property point look: Qt.point(0, 0)     // pupil offset in pixels (max ~7)
    readonly property bool tracking: MochiConfig.mochiWatchCursor && animate && !sunk && usePupils

    // ~/.local/bin/mochi-cursorpos: Hyprland's request socket at 8 Hz, prints only on change.
    // (A Quickshell Socket per request logs a PeerClosedError warning every time.)
    Process {
        running: root.tracking
        command: [`${Quickshell.env("HOME")}/.local/bin/mochi-cursorpos`]
        stdout: SplitParser {
            onRead: line => {
                const p = line.split(" ").map(Number);
                if (p.length !== 2 || isNaN(p[0])) return;
                root.pointer = Qt.point(p[0] - (root.screen?.x ?? 0), p[1] - (root.screen?.y ?? 0));
                root.updateLook();
            }
        }
        onRunningChanged: if (!running) { root.look = Qt.point(0, 0); root.shy = false; }
    }
    function updateLook() {
        const e = art.mapToItem(root, 157 * k, 120 * k);
        const eye = Qt.point(origin.x + e.x, origin.y + e.y);
        const dx = pointer.x - eye.x, dy = pointer.y - eye.y;
        const inside = pointer.x >= origin.x && pointer.x <= origin.x + width
            && pointer.y >= origin.y && pointer.y <= origin.y + height;
        shy = inside;
        if (inside) { // looks away shyly: down and to the other side
            look = Qt.point(dx > 0 ? -7 : 7, 4);
            return;
        }
        const d = Math.max(1, Math.hypot(dx, dy));
        const m = Math.min(7, d / 40);
        look = Qt.point(dx / d * m, dy / d * m * 0.7);
    }

    // ---- layout ----
    Rectangle { // floor shadow, as on the board (ink at 10%)
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.89
        width: parent.width * 0.8
        height: parent.height * 0.1
        radius: height / 2
        color: Qt.rgba(74 / 255, 53 / 255, 48 / 255, 0.10)
        opacity: root.sunk ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 250 } }
    }

    Item {
        id: art
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        // body bottom sits at 211/240 of the art: put it on the floor shadow
        anchors.bottomMargin: parent.height * 0.08 - height * 29 / 240
        width: parent.width * 0.92
        height: width * 240 / 300
        transformOrigin: Item.Bottom

        // fullscreen: sink until only the top peeks out; peek back afterwards
        transform: [
            Translate { id: sink; y: root.sunk ? art.height * 0.72 : 0
                Behavior on y { NumberAnimation { duration: 420; easing.type: root.sunk ? Easing.InBack : Easing.OutBack } } },
            Scale { id: squish; origin.x: art.width / 2; origin.y: art.height * 0.88 },
            // OS-1 #1: grows a little at 30 / 100 / 365 days (feet stay on the floor)
            Scale { origin.x: art.width / 2; origin.y: art.height * 211 / 240
                xScale: MochiLife.growth; yScale: MochiLife.growth },
            // OS-1: one happy hop when something is unlocked
            Translate { id: hop; y: 0 }
        ]
        SequentialAnimation {
            id: hopAnim
            NumberAnimation { target: hop; property: "y"; to: -26 * root.k; duration: 180; easing.type: Easing.OutQuad }
            NumberAnimation { target: hop; property: "y"; to: 0; duration: 260; easing.type: Easing.OutBounce }
        }
        Connections { target: MochiLife; function onBounce() { hopAnim.restart(); } }

        MochiSvg { // composed A01 faces
            anchors.fill: parent
            visible: root.composed
            svg: root.composed ? root.face() : ""
        }
        MochiSvg { // K10 moods (oh, oops, hungry, happy) and the old moods when living is off
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: parent.height * 29 / 240
            width: parent.width * 190 / 300 * 1.58
            height: width * 150 / 190
            visible: !root.composed
            svg: root.composed ? "" : (MochiArt.moods[root.mood] ?? "")
        }
        // OS-1 #1 wardrobe / #8 sudo crown (300x300 art with 60 units above the 240 body box)
        MochiSvg {
            // K10 mood art puts the body top ~0.1 of the width higher than the composed faces
            visible: svg.length > 0
            x: 0; y: -60 * root.k - (root.composed ? 0 : art.width * 0.103)
            scale: root.composed ? 1 : 1.04
            width: 300 * root.k; height: 300 * root.k
            svg: MochiLife.hatSvg(MochiLife.hat)
        }
        // OS-2 #32 / #27: hair stands up while something is held or was just caught
        MochiSvg {
            visible: MochiGuard.spooked && MochiLife.hat === ""
            x: 0; y: -60 * root.k - (root.composed ? 0 : art.width * 0.103)
            width: 300 * root.k; height: 300 * root.k
            svg: `<svg xmlns="http://www.w3.org/2000/svg" width="300" height="300" viewBox="0 -60 300 300"><path d="M112 44 L104 4 M134 38 L132 -6 M150 36 L152 -10 M168 38 L172 -6 M190 44 L200 4" fill="none" stroke="#4a3530" stroke-width="7" stroke-linecap="round"/></svg>`
            SequentialAnimation on y {
                running: MochiGuard.spooked; loops: Animation.Infinite
                NumberAnimation { to: -64 * root.k; duration: 90 }
                NumberAnimation { to: -60 * root.k; duration: 90 }
            }
        }
        // A06 wave: a little arm on the right, waving for the ~2s hello
        MochiSvg {
            visible: root.waving
            x: 252 * root.k; y: 70 * root.k
            width: 40 * root.k; height: 90 * root.k
            transformOrigin: Item.BottomLeft
            svg: `<svg xmlns="http://www.w3.org/2000/svg" width="40" height="90" viewBox="0 0 40 90"><path d="M6 84 C 22 66 30 44 24 10" fill="none" stroke="${root.ink}" stroke-width="7" stroke-linecap="round"/></svg>`
            SequentialAnimation on rotation {
                running: root.waving
                loops: Animation.Infinite
                NumberAnimation { to: 18; duration: 220; easing.type: Easing.InOutSine }
                NumberAnimation { to: -12; duration: 220; easing.type: Easing.InOutSine }
            }
        }

        // pupils
        Repeater {
            model: root.usePupils ? [122, 192] : []
            delegate: Rectangle {
                required property int modelData
                width: 18 * root.k
                height: width
                radius: width / 2
                color: Mochi.ink
                x: (modelData - 9) * root.k + root.look.x
                y: (120 - 9) * root.k + root.look.y
                Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }
                Behavior on y { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }
            }
        }

        // calm breathing when nothing else moves
        SequentialAnimation on scale {
            loops: Animation.Infinite
            running: root.animate && !root.sunk && !dance.running && !wobble.running
            NumberAnimation { from: 1.0; to: 1.025; duration: 1800; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.025; to: 1.0; duration: 1800; easing.type: Easing.InOutSine }
            onRunningChanged: if (!running) art.scale = 1
        }
        // dance: squish 1.06 x 0.9 to a steady 120 bpm (A01 "bop .5s")
        SequentialAnimation {
            id: dance
            loops: Animation.Infinite
            running: root.animate && root.mood === "dance"
            ParallelAnimation {
                NumberAnimation { target: squish; property: "xScale"; to: 1.06; duration: 250; easing.type: Easing.InOutSine }
                NumberAnimation { target: squish; property: "yScale"; to: 0.9; duration: 250; easing.type: Easing.InOutSine }
            }
            ParallelAnimation {
                NumberAnimation { target: squish; property: "xScale"; to: 1; duration: 250; easing.type: Easing.InOutSine }
                NumberAnimation { target: squish; property: "yScale"; to: 1; duration: 250; easing.type: Easing.InOutSine }
            }
            onRunningChanged: if (!running) { squish.xScale = 1; squish.yScale = 1; }
        }
        // dizzy: +-6 degree wobble
        SequentialAnimation on rotation {
            id: wobble
            loops: Animation.Infinite
            running: root.animate && root.mood === "dizzy"
            NumberAnimation { to: -6; duration: 250; easing.type: Easing.InOutSine }
            NumberAnimation { to: 6; duration: 500; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0; duration: 250; easing.type: Easing.InOutSine }
            onRunningChanged: if (!running) art.rotation = 0
        }

        // music notes floating up (text glyphs, not emoji)
        Repeater {
            model: root.mood === "dance" && root.animate ? [{ g: "♪", x: 250, y: 30, size: 34, delay: 0 }, { g: "♫", x: 30, y: 52, size: 26, delay: 600 }] : []
            delegate: Text {
                id: note
                required property var modelData
                text: modelData.g
                color: Mochi.ink
                font.family: Mochi.font
                font.pixelSize: modelData.size * root.k
                font.weight: Font.DemiBold
                x: modelData.x * root.k
                y: modelData.y * root.k
                opacity: 0
                SequentialAnimation {
                    running: true
                    loops: Animation.Infinite
                    PauseAnimation { duration: note.modelData.delay }
                    ParallelAnimation {
                        NumberAnimation { target: note; property: "y"; from: note.modelData.y * root.k; to: (note.modelData.y - 34) * root.k; duration: 1600; easing.type: Easing.OutQuad }
                        NumberAnimation { target: note; property: "opacity"; from: 1; to: 0; duration: 1600; easing.type: Easing.OutQuad }
                    }
                    PauseAnimation { duration: 600 - note.modelData.delay }
                }
            }
        }
    }
}
