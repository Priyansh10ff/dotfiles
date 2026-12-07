pragma Singleton
import QtQuick
import Quickshell

// Mochi mascot art, copied from the boards (K10 moods, K01/K06/K07/K08/K09 variants).
// Rendered by Qt's SVG plugin through data URIs, so the shapes match the boards exactly.
Singleton {
    id: root
    readonly property string ink: "#4a3530"
    // blush follows the workspace flavour (A07); the target colour, not the 300ms fade,
    // so each SVG is rebuilt once per switch
    readonly property string accent: MochiFlavour.target.toString()

    function uri(svg) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
    }
    function svg(w, h, body) {
        return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${body}</svg>`;
    }

    readonly property string body190: `<path d="M16 140 C 10 70 50 22 95 22 C 140 22 180 70 174 140 C 140 150 50 150 16 140 Z" fill="#fffaf5" stroke="#4a3530" stroke-width="4"/>`
    readonly property string blush190: `<ellipse cx="54" cy="102" rx="11" ry="6" fill="${root.accent}"/><ellipse cx="136" cy="102" rx="11" ry="6" fill="${root.accent}"/>`

    // K10 moods, 190x150. Text glyphs are drawn as paths-free <text> in Fredoka.
    readonly property var moods: ({
        "sleepy": svg(190, 150, body190
            + `<path d="M62 84 q 10 9 20 0" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
            + `<path d="M108 84 q 10 9 20 0" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
            + blush190
            + `<path d="M88 106 q 7 6 14 0" fill="none" stroke="#4a3530" stroke-width="3" stroke-linecap="round"/>`
            + `<text x="150" y="36" font-family="Fredoka" font-size="22" font-weight="600" fill="#4a3530">z</text>`
            + `<text x="168" y="16" font-family="Fredoka" font-size="16" font-weight="600" fill="#4a3530">z</text>`),
        "lockedin": svg(190, 150, body190
            + `<path d="M30 60 C 70 48 120 48 160 60" fill="none" stroke="#e07a6a" stroke-width="10" stroke-linecap="round"/>`
            + `<circle cx="72" cy="88" r="6" fill="#4a3530"/><circle cx="118" cy="88" r="6" fill="#4a3530"/>`
            + `<path d="M62 76 l 16 4 M128 76 l -16 4" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
            + `<path d="M84 108 h 22" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
            + `<ellipse cx="54" cy="104" rx="11" ry="6" fill="${root.accent}"/><ellipse cx="136" cy="104" rx="11" ry="6" fill="${root.accent}"/>`),
        "happy": svg(190, 150, body190
            + `<path d="M62 88 q 10 -9 20 0" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
            + `<path d="M108 88 q 10 -9 20 0" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
            + `<ellipse cx="52" cy="104" rx="16" ry="9" fill="#ff8f7f"/><ellipse cx="138" cy="104" rx="16" ry="9" fill="#ff8f7f"/>`
            + `<path d="M84 104 q 11 10 22 0" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
            + `<path d="M150 20 l 12 -16 l -4 14 l 12 -2 l -14 18 l 4 -12 Z" fill="#ffe8a3" stroke="#4a3530" stroke-width="3" stroke-linejoin="round"/>`),
        "hungry": svg(190, 150,
            `<path d="M10 140 C 10 96 46 58 95 58 C 144 58 180 96 180 140 C 140 150 50 150 10 140 Z" fill="#fffaf5" stroke="#4a3530" stroke-width="4"/>`
            + `<path d="M60 100 h 18 M112 100 h 18" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
            + `<path d="M84 122 q 11 -8 22 0" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
            + `<path d="M150 70 q -8 14 0 18 q 8 -4 0 -18 Z" fill="#cfe3f5" stroke="#4a3530" stroke-width="3"/>`),
        "oh": svg(190, 150, body190
            + `<circle cx="72" cy="84" r="7" fill="#4a3530"/><circle cx="118" cy="84" r="7" fill="#4a3530"/>`
            + `<ellipse cx="95" cy="108" rx="7" ry="9" fill="#4a3530"/>`
            + blush190
            + `<rect x="146" y="6" width="26" height="34" rx="8" fill="#ffe8a3" stroke="#4a3530" stroke-width="3"/>`
            + `<text x="159" y="31" font-family="Fredoka" font-size="20" font-weight="600" fill="#4a3530" text-anchor="middle">!</text>`),
        "oops": svg(190, 150, body190
            + `<path d="M64 80 l 14 14 M78 80 l -14 14 M112 80 l 14 14 M126 80 l -14 14" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
            + `<path d="M80 116 q 7 -6 15 0 q 8 6 15 0" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
            + `<ellipse cx="54" cy="104" rx="11" ry="6" fill="${root.accent}"/><ellipse cx="136" cy="104" rx="11" ry="6" fill="${root.accent}"/>`)
    })

    // K02 launcher peek (120x80)
    readonly property string peek: svg(120, 80,
        `<path d="M8 80 C 6 30 30 6 60 6 C 90 6 114 30 112 80 Z" fill="#fffaf5" stroke="#4a3530" stroke-width="4"/>`
        + `<circle cx="44" cy="46" r="5" fill="#4a3530"/><circle cx="76" cy="46" r="5" fill="#4a3530"/>`
        + `<ellipse cx="32" cy="58" rx="8" ry="5" fill="${root.accent}"/><ellipse cx="88" cy="58" rx="8" ry="5" fill="${root.accent}"/>`)

    // K06 waving (160x130)
    readonly property string waving: svg(160, 130,
        `<path d="M16 120 C 10 60 44 14 80 14 C 116 14 150 60 144 120 C 120 128 40 128 16 120 Z" fill="#fffaf5" stroke="#4a3530" stroke-width="4"/>`
        + `<circle cx="60" cy="66" r="6" fill="#4a3530"/><circle cx="100" cy="66" r="6" fill="#4a3530"/>`
        + `<path d="M70 84 q 10 9 20 0" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
        + `<ellipse cx="44" cy="84" rx="10" ry="6" fill="${root.accent}"/><ellipse cx="116" cy="84" rx="10" ry="6" fill="${root.accent}"/>`
        + `<path d="M144 70 q 14 -8 10 -26" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`)

    // K07 asleep under a sky blanket (260x190)
    readonly property string blanket: svg(260, 190,
        `<ellipse cx="130" cy="180" rx="110" ry="9" fill="#4a3530" fill-opacity="0.10"/>`
        + `<path d="M26 160 C 18 84 70 26 130 26 C 190 26 242 84 234 160 Z" fill="#fffaf5" stroke="#4a3530" stroke-width="5"/>`
        + `<path d="M86 98 q 12 10 24 0" fill="none" stroke="#4a3530" stroke-width="5" stroke-linecap="round"/>`
        + `<path d="M150 98 q 12 10 24 0" fill="none" stroke="#4a3530" stroke-width="5" stroke-linecap="round"/>`
        + `<ellipse cx="78" cy="118" rx="13" ry="7" fill="${root.accent}"/><ellipse cx="182" cy="118" rx="13" ry="7" fill="${root.accent}"/>`
        + `<path d="M14 140 C 70 122 190 122 246 140 L 246 172 C 190 184 70 184 14 172 Z" fill="#cfe3f5" stroke="#4a3530" stroke-width="5" stroke-linejoin="round"/>`
        + `<path d="M40 150 h 20 M80 146 h 20 M120 145 h 20 M160 146 h 20 M200 150 h 20" stroke="#4a3530" stroke-width="3" stroke-linecap="round" stroke-opacity="0.4"/>`)

    // K07 variant: same blanket, eyes open (shown while typing: "type to wake mochi up")
    readonly property string blanketAwake: svg(260, 190,
        `<ellipse cx="130" cy="180" rx="110" ry="9" fill="#4a3530" fill-opacity="0.10"/>`
        + `<path d="M26 160 C 18 84 70 26 130 26 C 190 26 242 84 234 160 Z" fill="#fffaf5" stroke="#4a3530" stroke-width="5"/>`
        + `<circle cx="98" cy="96" r="7" fill="#4a3530"/><circle cx="162" cy="96" r="7" fill="#4a3530"/>`
        + `<circle cx="100" cy="94" r="2.2" fill="#fffaf5"/><circle cx="164" cy="94" r="2.2" fill="#fffaf5"/>`
        + `<ellipse cx="78" cy="118" rx="13" ry="7" fill="${root.accent}"/><ellipse cx="182" cy="118" rx="13" ry="7" fill="${root.accent}"/>`
        + `<path d="M14 140 C 70 122 190 122 246 140 L 246 172 C 190 184 70 184 14 172 Z" fill="#cfe3f5" stroke="#4a3530" stroke-width="5" stroke-linejoin="round"/>`
        + `<path d="M40 150 h 20 M80 146 h 20 M120 145 h 20 M160 146 h 20 M200 150 h 20" stroke="#4a3530" stroke-width="3" stroke-linecap="round" stroke-opacity="0.4"/>`)

    // Dough dot grid tile (boards' background: 1px dots every 6px at 1440 wide)
    readonly property string dots: svg(12, 12, `<circle cx="6" cy="6" r="1.6" fill="#78503c" fill-opacity="0.09"/>`)

    // K08 awake (150x130)
    readonly property string awake: svg(150, 130,
        `<path d="M14 120 C 8 60 40 14 75 14 C 110 14 142 60 136 120 C 112 128 38 128 14 120 Z" fill="#fffaf5" stroke="#4a3530" stroke-width="4"/>`
        + `<circle cx="56" cy="68" r="6" fill="#4a3530"/><circle cx="94" cy="68" r="6" fill="#4a3530"/>`
        + `<circle cx="58" cy="66" r="2" fill="#fffaf5"/><circle cx="96" cy="66" r="2" fill="#fffaf5"/>`
        + `<path d="M66 84 q 9 9 18 0" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>`
        + `<ellipse cx="40" cy="84" rx="10" ry="6" fill="${root.accent}"/><ellipse cx="110" cy="84" rx="10" ry="6" fill="${root.accent}"/>`)

    // K04 small "oh" face for toasts (56x48)
    readonly property string toastFace: svg(56, 48,
        `<path d="M4 46 C 2 18 16 4 28 4 C 40 4 54 18 52 46 Z" fill="#fffaf5" stroke="#4a3530" stroke-width="3"/>`
        + `<circle cx="20" cy="26" r="3.5" fill="#4a3530"/><circle cx="36" cy="26" r="3.5" fill="#4a3530"/>`
        + `<ellipse cx="28" cy="36" rx="4" ry="5" fill="#4a3530"/>`
        + `<ellipse cx="13" cy="34" rx="5" ry="3" fill="${root.accent}"/><ellipse cx="43" cy="34" rx="5" ry="3" fill="${root.accent}"/>`)
}
