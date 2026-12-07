pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.modules.mochi

// A02 bongo mochi: a ~90px mochi rises from the bottom-right corner while you type and
// sinks 2s after the last key. One paw tap per key press, left/right alternating.
// Speed: presses in a rolling 5s window, wpm = presses / 5 per minute.
// Key presses come from ~/.local/bin/mochi-keycount, which prints only "." ticks
// (no key identity, nothing stored). Needs the `input` group; dormant without it.
// Overlay layer, click-through, hidden in fullscreen, while locked and on power-saver.
Scope {
    id: root

    property bool inInputGroup: false
    Process {
        running: true
        command: ["id", "-nG"]
        stdout: StdioCollector {
            id: groupsOut
            onStreamFinished: { root.inInputGroup = groupsOut.text.split(/\s+/).includes("input") }
        }
    }

    property var presses: []          // timestamps (ms) in the last 5s
    property int wpm: 0
    property bool active: false       // shown (rises), false 2s after the last key
    property int tap: 0               // alternates the paws
    readonly property bool fast: wpm >= 100

    function onKeys(n) {
        if (MochiConfig.paused) return;
        const now = Date.now();
        const recent = presses.filter(t => now - t < 5000);
        for (let i = 0; i < n; i++) recent.push(now);
        presses = recent.slice(-600);
        wpm = Math.round(presses.length / 5 * 12);
        tap += n;
        active = true;
        sinkTimer.restart();
    }

    Process {
        id: keys
        running: MochiConfig.bongo && root.inInputGroup
        command: [`${Quickshell.env("HOME")}/.local/bin/mochi-keycount`]
        stdout: SplitParser { onRead: line => root.onKeys(line.length) }
    }
    Timer { id: sinkTimer; interval: 2000; onTriggered: { root.active = false; sinking.restart(); } }
    Timer { id: sinking; interval: 360 } // keeps the window up while mochi slides down
    Timer { // let the speed fall while shown but idle
        interval: 500
        repeat: true
        running: root.active
        onTriggered: {
            const now = Date.now();
            root.presses = root.presses.filter(t => now - t < 5000);
            root.wpm = Math.round(root.presses.length / 5 * 12);
        }
    }

    readonly property ShellScreen screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    PanelWindow {
        id: win
        screen: root.screen
        readonly property real u: (root.screen?.height ?? 1280) / 1280 // 1 at 2048x1280
        WlrLayershell.namespace: "quickshell:mochiBongo"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        anchors { bottom: true; right: true }
        margins { right: 18 * u }
        implicitWidth: 190 * u
        implicitHeight: 112 * u
        mask: Region {}
        visible: MochiConfig.bongo && root.inInputGroup && (root.active || sinking.running) && !MochiConfig.paused

        Item {
            id: stage
            width: parent.width
            height: parent.height
            y: root.active ? 0 : height
            Behavior on y { NumberAnimation { duration: 320; easing.type: root.active ? Easing.OutBack : Easing.InQuad } }

            // wpm chip, left of mochi (mint, accent at 100+)
            Rectangle {
                id: chip
                x: 0
                y: bongo.y + board.y + board.height - height
                width: chipText.implicitWidth + 18 * win.u
                height: chipText.implicitHeight + 8 * win.u
                radius: height / 2
                color: root.fast ? Mochi.accent : Mochi.mint
                border.width: 2
                border.color: Mochi.ink
                Text {
                    id: chipText
                    anchors.centerIn: parent
                    text: `${root.wpm} wpm`
                    color: Mochi.ink
                    font.family: Mochi.font; font.pixelSize: 12 * win.u; font.weight: Font.DemiBold
                }
            }

            // mochi, 90px wide, paws resting on a small keyboard
            Item {
                id: bongo
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: 100 * win.u
                height: parent.height
                readonly property real k: 90 * win.u / 300 // art units -> px

                MochiSvg {
                    id: body
                    x: (parent.width - width) / 2
                    y: 4 * win.u
                    width: 300 * bongo.k
                    height: 240 * bongo.k
                    svg: {
                        const ink = "#4a3530", b = MochiFlavour.target.toString();
                        const blush = `<ellipse cx="88" cy="152" rx="15" ry="8" fill="${b}"/><ellipse cx="212" cy="152" rx="15" ry="8" fill="${b}"/>`;
                        const face = root.fast
                            ? `<circle cx="115" cy="122" r="12" fill="${ink}"/><circle cx="185" cy="122" r="12" fill="${ink}"/><circle cx="119" cy="118" r="4" fill="#fffaf5"/><circle cx="189" cy="118" r="4" fill="#fffaf5"/><ellipse cx="150" cy="154" rx="8" ry="10" fill="${ink}"/><path d="M246 78 q -10 18 0 24 q 10 -6 0 -24 Z" fill="#cfe3f5" stroke="${ink}" stroke-width="4"/>`
                            : `<path d="M103 129 q 12 -12 24 0 M173 129 q 12 -12 24 0" fill="none" stroke="${ink}" stroke-width="7" stroke-linecap="round"/><path d="M138 148 q 12 11 24 0" fill="none" stroke="${ink}" stroke-width="7" stroke-linecap="round"/>`;
                        return `<svg xmlns="http://www.w3.org/2000/svg" width="300" height="240" viewBox="0 0 300 240"><path d="M30 200 C 20 110 80 40 150 40 C 220 40 280 110 270 200 C 230 215 70 215 30 200 Z" fill="#fffaf5" stroke="${ink}" stroke-width="7"/>${blush}${face}</svg>`;
                    }
                }
                // keyboard
                Rectangle {
                    id: board
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: body.y + 208 * bongo.k
                    width: parent.width
                    height: 14 * win.u
                    radius: 5 * win.u
                    color: Mochi.dough
                    border.width: 2
                    border.color: Mochi.ink
                    Row {
                        anchors.centerIn: parent
                        spacing: 2 * win.u
                        Repeater {
                            model: 8
                            delegate: Rectangle { width: 8 * win.u; height: 5 * win.u; radius: 1.5 * win.u; color: Mochi.disabled }
                        }
                    }
                }
                // paws (ellipses at 112/188, 204 in art units), one tap per key press
                Repeater {
                    model: [112, 188]
                    delegate: Rectangle {
                        id: paw
                        required property int modelData
                        required property int index
                        width: 44 * bongo.k
                        height: 28 * bongo.k
                        radius: height / 2
                        color: Mochi.paper
                        border.width: Math.max(1.5, 6 * bongo.k)
                        border.color: Mochi.ink
                        x: body.x + (modelData - 22) * bongo.k
                        readonly property real restY: body.y + (204 - 14) * bongo.k
                        y: restY
                        readonly property int myTap: (root.tap + index) % 2
                        onMyTapChanged: if (myTap === 0 && win.visible) bump.restart()
                        SequentialAnimation {
                            id: bump
                            NumberAnimation { target: paw; property: "y"; to: paw.restY - 14 * bongo.k; duration: 60; easing.type: Easing.OutQuad }
                            NumberAnimation { target: paw; property: "y"; to: paw.restY; duration: 70; easing.type: Easing.InQuad }
                        }
                    }
                }
            }
        }
    }
}
