import QtQuick
import qs.modules.mochi
import qs.modules.mochi.life

// A friend's mochi: the same body as yours, in their blush colour and with their hat (#1).
// face: "happy" | "nap" | "wave" | "plain". Drawn only from the colour and hat they shared.
Item {
    id: root
    property color blush: "#ffb3a7"
    property string hat: ""
    property string face: "happy"
    property bool dashed: false            // "out visiting": just the outline
    readonly property real k: width / 300
    implicitWidth: 120
    implicitHeight: implicitWidth * 300 / 300
    readonly property string ink: "#4a3530"

    function svg() {
        const b = String(blush);
        if (dashed)
            return `<svg xmlns="http://www.w3.org/2000/svg" width="300" height="300" viewBox="0 -60 300 300"><path d="M30 200 C 20 110 80 40 150 40 C 220 40 280 110 270 200 C 230 215 70 215 30 200 Z" fill="none" stroke="${ink}" stroke-opacity="0.55" stroke-width="6" stroke-dasharray="16 12" stroke-linecap="round"/></svg>`;
        const line = (d, w) => `<path d="${d}" fill="none" stroke="${ink}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
        let f = `<ellipse cx="88" cy="152" rx="15" ry="8" fill="${b}"/><ellipse cx="212" cy="152" rx="15" ry="8" fill="${b}"/>`;
        if (face === "nap")
            f += line("M103 123 q 12 10 24 0 M173 123 q 12 10 24 0", 7) + line("M141 152 q 9 7 18 0", 6)
                + `<text x="236" y="40" font-family="Fredoka" font-size="30" font-weight="600" fill="${ink}">z</text>`;
        else if (face === "plain")
            f += `<circle cx="115" cy="125" r="9" fill="${ink}"/><circle cx="185" cy="125" r="9" fill="${ink}"/>` + line("M140 150 q 10 8 20 0", 6);
        else
            f += `<circle cx="115" cy="125" r="9" fill="${ink}"/><circle cx="185" cy="125" r="9" fill="${ink}"/>`
                + `<path d="M134 146 q 16 16 32 0 Z" fill="#e07a6a" stroke="${ink}" stroke-width="6" stroke-linejoin="round"/>`;
        return `<svg xmlns="http://www.w3.org/2000/svg" width="300" height="300" viewBox="0 -60 300 300">`
            + `<path d="M30 200 C 20 110 80 40 150 40 C 220 40 280 110 270 200 C 230 215 70 215 30 200 Z" fill="#fffaf5" stroke="${ink}" stroke-width="7"/>`
            + f + `</svg>`;
    }

    MochiSvg { anchors.fill: parent; svg: root.svg() }
    MochiSvg {                              // their hat, same art as yours
        anchors.fill: parent
        visible: !root.dashed && root.hat !== ""
        svg: root.hat ? MochiLife.hatSvg(root.hat) : ""
    }
    MochiSvg {                              // wave: a little arm
        visible: root.face === "wave"
        x: 252 * root.k; y: 130 * root.k
        width: 40 * root.k; height: 90 * root.k
        transformOrigin: Item.BottomLeft
        svg: `<svg xmlns="http://www.w3.org/2000/svg" width="40" height="90" viewBox="0 0 40 90"><path d="M6 84 C 22 66 30 44 24 10" fill="none" stroke="#4a3530" stroke-width="7" stroke-linecap="round"/></svg>`
        SequentialAnimation on rotation {
            running: root.face === "wave"; loops: Animation.Infinite
            NumberAnimation { to: 18; duration: 220; easing.type: Easing.InOutSine }
            NumberAnimation { to: -12; duration: 220; easing.type: Easing.InOutSine }
        }
    }
}
