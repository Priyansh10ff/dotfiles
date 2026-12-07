pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.mochi

// A09 lock screen guard: mochi guards the lock screen instead of sleeping on it.
// Loaded by MochiLockSurface through a Loader by URL, so if this file ever fails to load
// the old K07 blanket mochi shows and end-4's lock (PAM, password field) is untouched.
// It never takes focus or input, and it only looks at whether the password field is
// empty (never at what's in it). Nothing is logged.
Item {
    id: root
    property var context: null              // end-4's LockContext (set by the Loader)
    enabled: false                          // no input, ever

    readonly property bool typing: (context?.currentText?.length ?? 0) > 0
    property int misses: 0
    property bool nope: false               // just failed (1.2s)
    property bool happy: false              // right password
    property bool dozing: false             // 30s without typing
    property bool blink: false

    Connections {
        target: root.context
        function onFailed() {
            root.misses++;
            root.nope = true;
            nopeTimer.restart();
            headShake.restart();
            root.dozing = false;
            dozeTimer.restart();
        }
        function onUnlocked(targetAction) {
            root.happy = true;       // shown only for as long as the lock is still on screen;
            bounce.restart();        // unlocking itself is not delayed
        }
        function onCurrentTextChanged() {
            root.dozing = false;
            dozeTimer.restart();
        }
    }
    Timer { id: nopeTimer; interval: 1200; onTriggered: root.nope = false }
    Timer { running: root.happy; interval: 1500; onTriggered: { root.happy = false; root.misses = 0; } } // surface may be reused
    Timer { id: dozeTimer; interval: 30000; running: root.visible; onTriggered: if (!root.typing) root.dozing = true }
    Timer { // blink now and then while on guard
        interval: 4200
        repeat: true
        running: root.visible && !root.dozing && !root.typing
        onTriggered: { root.blink = true; blinkOff.restart(); }
    }
    Timer { id: blinkOff; interval: 140; onTriggered: root.blink = false }

    readonly property string mode: happy ? "happy"
        : nope ? "nope"
        : typing ? "peek"
        : dozing ? "doze"
        : misses >= 3 ? "worried"
        : "guard"

    function face() {
        const ink = "#4a3530", b = MochiFlavour.target.toString();
        const line = (d, w) => `<path d="${d}" fill="none" stroke="${ink}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
        const blush = `<ellipse cx="88" cy="152" rx="15" ry="8" fill="${b}"/><ellipse cx="212" cy="152" rx="15" ry="8" fill="${b}"/>`;
        const dots = `<circle cx="115" cy="125" r="9" fill="${ink}"/><circle cx="185" cy="125" r="9" fill="${ink}"/>`;
        const padlock = `<path d="M233 58 v -9 a 10 10 0 0 1 20 0 v 9" fill="none" stroke="${ink}" stroke-width="6"/><rect x="224" y="56" width="38" height="30" rx="7" fill="#ffe8a3" stroke="${ink}" stroke-width="6"/>`;
        let f = "";
        switch (mode) {
        case "guard":
            f = (blink ? line("M104 125 h 22 M174 125 h 22", 7) : dots) + line("M137 152 h 26", 7) + padlock;
            break;
        case "peek": // paws over the eyes, peeking with the right one
            f = `<circle cx="187" cy="116" r="8" fill="${ink}"/>`
                + `<ellipse cx="114" cy="124" rx="26" ry="19" fill="#fffaf5" stroke="${ink}" stroke-width="6"/>`
                + `<ellipse cx="196" cy="140" rx="24" ry="17" fill="#fffaf5" stroke="${ink}" stroke-width="6"/>`
                + line("M136 150 q 7 7 14 0 q 7 7 14 0", 6);
            break;
        case "nope":
            f = line("M102 124 h 24 M174 124 h 24", 7) + line("M130 154 q 6.5 -7 13 0 q 6.5 7 13 0 q 6.5 -7 13 0", 6);
            break;
        case "worried":
            f = dots + line("M100 100 q 12 -10 26 -2 M200 100 q -12 -10 -26 -2", 6)
                + line("M136 158 q 14 -10 28 0", 6)
                + `<path d="M250 96 q -10 18 0 24 q 10 -6 0 -24 Z" fill="#cfe3f5" stroke="${ink}" stroke-width="4"/>`;
            break;
        case "happy":
            f = line("M103 129 q 12 -12 24 0 M173 129 q 12 -12 24 0", 7)
                + `<path d="M132 146 q 18 20 36 0 Z" fill="#e07a6a" stroke="${ink}" stroke-width="6" stroke-linejoin="round"/>`;
            break;
        }
        return `<svg xmlns="http://www.w3.org/2000/svg" width="300" height="240" viewBox="0 0 300 240"><path d="M30 200 C 20 110 80 40 150 40 C 220 40 280 110 270 200 C 230 215 70 215 30 200 Z" fill="#fffaf5" stroke="${ink}" stroke-width="7"/>${blush}${f}</svg>`;
    }

    MochiSvg { // 30s without typing: dozes under the blanket again (the K07 look)
        anchors.fill: parent
        visible: root.mode === "doze"
        svg: visible ? MochiArt.blanket : ""
    }
    MochiSvg {
        id: art
        anchors.fill: parent
        visible: root.mode !== "doze"
        svg: visible ? root.face() : ""
        transform: Translate { id: shakeX }
        transformOrigin: Item.Bottom
    }
    SequentialAnimation { // head shake on a wrong password
        id: headShake
        NumberAnimation { target: shakeX; property: "x"; to: -14; duration: 60 }
        NumberAnimation { target: shakeX; property: "x"; to: 14; duration: 90 }
        NumberAnimation { target: shakeX; property: "x"; to: -9; duration: 80 }
        NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 70 }
    }
    SequentialAnimation { // happy bounce, 320ms
        id: bounce
        NumberAnimation { target: art; property: "scale"; to: 1.08; duration: 140; easing.type: Easing.OutQuad }
        NumberAnimation { target: art; property: "scale"; to: 1; duration: 180; easing.type: Easing.OutBack }
    }
}
