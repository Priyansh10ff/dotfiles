pragma Singleton
import QtQuick
import Quickshell

// Doodle mochis for the screensaver: the board body (300x240 art) with a hand-drawn outline.
// Every number of the body path is nudged by a seeded random amount, and a thin second
// "pencil" stroke with its own nudges sits on top. Three variants per mochi (k = 0..2) are
// shown in turn at ~6 fps, which gives the gentle line boil of the boards' #wob filter
// without any shader. Faces follow the S01/S02 boards.
Singleton {
    id: root
    readonly property string ink: "#4a3530"
    readonly property string body: "M30 200 C 20 110 80 40 150 40 C 220 40 280 110 270 200 C 230 215 70 215 30 200 Z"

    function rng(seed) { // mulberry32
        let a = seed >>> 0;
        return () => {
            a = (a + 0x6D2B79F5) >>> 0;
            let t = a;
            t = Math.imul(t ^ (t >>> 15), t | 1);
            t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
            return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
        };
    }
    function wobble(path, r, amount) {
        return path.replace(/-?\d+(\.\d+)?/g, n => (parseFloat(n) + (r() - 0.5) * 2 * amount).toFixed(1));
    }
    function line(d, w) {
        return `<path d="${d}" fill="none" stroke="${ink}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
    }
    function dot(x, y, r) { return `<circle cx="${x}" cy="${y}" r="${r}" fill="${ink}"/>`; }

    function face(kind) {
        switch (kind) {
        case "sleep":    return line("M103 123 q 12 10 24 0 M173 123 q 12 10 24 0", 7) + line("M141 150 q 9 7 18 0", 6);
        case "happy":    return line("M103 129 q 12 -12 24 0 M173 129 q 12 -12 24 0", 7)
                             + `<path d="M132 146 q 18 20 36 0 Z" fill="#e07a6a" stroke="${ink}" stroke-width="6" stroke-linejoin="round"/>`;
        case "smile":    return line("M103 129 q 12 -12 24 0 M173 129 q 12 -12 24 0", 7) + line("M138 148 q 12 11 24 0", 7);
        case "fight":    return line("M101 117 l 24 9 M101 133 l 24 -7 M199 117 l -24 9 M199 133 l -24 -7", 7) + line("M138 154 h 24", 7);
        case "push":     return line("M103 125 h 24 M173 125 h 24", 7) + line("M136 152 q 7 -7 14 0 q 7 7 14 0", 6);
        case "surprised": return dot(115, 122, 12) + dot(185, 122, 12) + `<circle cx="119" cy="118" r="4" fill="#fffaf5"/><circle cx="189" cy="118" r="4" fill="#fffaf5"/>`
                             + `<ellipse cx="150" cy="156" rx="9" ry="11" fill="${ink}"/>`;
        case "up":       return dot(118, 112, 9) + dot(188, 112, 9) + line("M140 150 q 10 8 20 0", 6);
        case "lookL":    return dot(104, 125, 9) + dot(174, 125, 9) + line("M132 150 q 10 8 20 0", 6);
        case "lookR":    return dot(126, 125, 9) + dot(196, 125, 9) + line("M148 150 q 10 8 20 0", 6);
        case "dizzy":    return line("M104 116 l 20 18 M124 116 l -20 18 M176 116 l 20 18 M196 116 l -20 18", 6) + line("M136 154 q 7 -7 14 0 q 7 7 14 0", 6);
        case "wee":      return line("M103 129 q 12 -12 24 0 M173 129 q 12 -12 24 0", 7)
                             + `<ellipse cx="150" cy="154" rx="12" ry="10" fill="#e07a6a" stroke="${ink}" stroke-width="6"/>`;
        case "sneeze":   return line("M103 122 l 22 6 M197 122 l -22 6", 7) + `<ellipse cx="150" cy="154" rx="7" ry="6" fill="${ink}"/>`;
        default:         return dot(115, 125, 9) + dot(185, 125, 9) + line("M138 148 q 12 11 24 0", 7); // "open"
        }
    }

    // Species: the same 300x240 frame and feet line (y 211), so every activity works for all.
    // Each body is a list of parts drawn in order: [path, fill?] (fill "" = no fill, null = the pet's fill).
    readonly property string clawdOrange: "#d97757"
    function parts(species) {
        switch (species) {
        case "cat": return [
            ["M72 100 L84 30 L134 62 Z", null], ["M228 100 L216 30 L166 62 Z", null],
            ["M86 82 L92 48 L118 64 Z", "#ffb3a7"], ["M214 82 L208 48 L182 64 Z", "#ffb3a7"],
            [body, null],
            ["M40 150 h -28 M42 164 h -26 M260 150 h 28 M258 164 h 26", ""]];
        case "bunny": return [
            ["M92 70 C 70 30 80 2 104 4 C 128 6 130 40 122 72 Z", null], ["M208 70 C 230 30 220 2 196 4 C 172 6 170 40 178 72 Z", null],
            ["M100 62 C 88 34 94 16 104 16 C 116 18 116 42 112 64 Z", "#ffb3a7"], ["M200 62 C 212 34 206 16 196 16 C 184 18 184 42 188 64 Z", "#ffb3a7"],
            [body, null]];
        case "chick": return [
            ["M150 42 q -10 -26 6 -34 M152 42 q 14 -20 30 -14", ""],
            [body, null],
            ["M40 170 q 10 -40 46 -28 q -18 20 -46 28 Z", null], ["M260 170 q -10 -40 -46 -28 q 18 20 46 28 Z", null],
            ["M138 140 l 12 14 l 12 -14 Z", "#f4a259"]];
        case "frog": return [
            ["M64 64 C 64 47 79 34 98 34 C 117 34 132 47 132 64 C 132 81 117 94 98 94 C 79 94 64 81 64 64 Z", null], ["M168 64 C 168 47 183 34 202 34 C 221 34 236 47 236 64 C 236 81 221 94 202 94 C 183 94 168 81 168 64 Z", null],
            ["M20 206 C 14 128 70 80 150 80 C 230 80 286 128 280 206 C 240 220 60 220 20 206 Z", null],
            ["M87 58 C 87 52 92 48 98 48 C 104 48 109 52 109 58 C 109 64 104 68 98 68 C 92 68 87 64 87 58 Z", "#fffaf5"], ["M191 58 C 191 52 196 48 202 48 C 208 48 213 52 213 58 C 213 64 208 68 202 68 C 196 68 191 64 191 58 Z", "#fffaf5"]];
        case "ghost": return [
            ["M62 211 L62 112 C 62 46 238 46 238 112 L238 211 L208 194 L180 211 L150 194 L120 211 L92 194 Z", null]];
        case "clawd": return [
            ["M74 172 h 18 v 39 h -18 Z M114 172 h 18 v 39 h -18 Z M168 172 h 18 v 39 h -18 Z M208 172 h 18 v 39 h -18 Z", null],
            ["M48 112 h 26 v 34 h -26 Z", null], ["M226 112 h 26 v 34 h -26 Z", null],
            ["M70 66 h 160 v 112 h -160 Z", null]];
        default: return [[body, null]];
        }
    }

    // fill / blush colours, seed, variant k (0..2), face kind, species
    function svg(fill, blush, seed, k, kind, species) {
        const r = rng(seed * 977 + k * 131 + 7);
        let out = "";
        for (const [d, f] of parts(species ?? "mochi")) {
            const main = wobble(d, r, 3.0);
            const fillC = f === null ? fill : (f === "" ? "none" : f);
            out += `<path d="${main}" fill="${fillC}" stroke="${ink}" stroke-width="${f === "" ? 5 : (6.4 + r() * 1).toFixed(1)}" stroke-linejoin="round" stroke-linecap="round"/>`;
            if (f === null) out += `<path d="${wobble(d, r, 4.5)}" fill="none" stroke="${ink}" stroke-width="2.4" stroke-opacity="0.45" stroke-linecap="round"/>`;
        }
        const fx = ((r() - 0.5) * 1.6).toFixed(1), fy = ((r() - 0.5) * 1.6).toFixed(1);
        const dy = species === "clawd" ? -4 : species === "frog" ? 8 : 0;
        return `<svg xmlns="http://www.w3.org/2000/svg" width="300" height="240" viewBox="0 0 300 240"${species === "ghost" ? ' opacity="0.93"' : ""}>`
            + out
            + `<g transform="translate(${fx} ${(parseFloat(fy) + dy).toFixed(1)})">`
            + `<ellipse cx="88" cy="152" rx="15" ry="8" fill="${blush}"/><ellipse cx="212" cy="152" rx="15" ry="8" fill="${blush}"/>`
            + face(kind) + `</g></svg>`;
    }
    // a soft doodle cloud to stand on (300x80, flat-ish top at y 10)
    function cloud(seed) {
        const r = rng(seed * 31 + 3);
        const d = wobble("M24 22 Q 40 6 84 10 Q 120 2 160 9 Q 206 2 248 11 Q 284 14 282 40 Q 292 70 254 70 L 46 70 Q 8 70 16 44 Q 6 30 24 22 Z", r, 2.5);
        return uri(`<svg xmlns="http://www.w3.org/2000/svg" width="300" height="80" viewBox="0 0 300 80"><path d="${d}" fill="#fffaf5" stroke="${ink}" stroke-width="4" stroke-linejoin="round"/><path d="M70 56 q 20 8 40 0 M170 58 q 24 8 48 0" fill="none" stroke="${ink}" stroke-width="3" stroke-opacity="0.35" stroke-linecap="round"/></svg>`);
    }
    function uri(svg) { return "data:image/svg+xml;utf8," + encodeURIComponent(svg); }

    // little props (viewBox sizes noted)
    readonly property string star: uri(`<svg xmlns="http://www.w3.org/2000/svg" width="80" height="80" viewBox="-40 -40 80 80"><path d="M0 -34 L8 -10 L34 -8 L13 8 L20 33 L0 18 L-20 33 L-13 8 L-34 -8 L-8 -10 Z" fill="#ffe8a3" stroke="${ink}" stroke-width="5" stroke-linejoin="round"/></svg>`)
    readonly property string butterfly: uri(`<svg xmlns="http://www.w3.org/2000/svg" width="44" height="36" viewBox="0 0 44 36"><path d="M22 18 C 8 0 0 12 10 20 C 2 30 16 34 22 18 C 28 34 42 30 34 20 C 44 12 36 0 22 18 Z" fill="#cfe3f5" stroke="${ink}" stroke-width="3" stroke-linejoin="round"/></svg>`)
    function kite(fill) {
        return uri(`<svg xmlns="http://www.w3.org/2000/svg" width="80" height="108" viewBox="110 10 80 108"><path d="M150 14 L186 60 L150 114 L114 60 Z" fill="${fill}" stroke="${ink}" stroke-width="4" stroke-linejoin="round"/><path d="M150 14 V114 M114 60 H186" stroke="${ink}" stroke-width="3"/></svg>`);
    }
    readonly property string pillow: uri(`<svg xmlns="http://www.w3.org/2000/svg" width="80" height="56" viewBox="0 0 80 56"><rect x="6" y="8" width="68" height="40" rx="16" fill="#cfe3f5" stroke="${ink}" stroke-width="5" transform="rotate(14 40 28)"/><circle cx="8" cy="10" r="4" fill="#fffaf5" stroke="${ink}" stroke-width="2.5"/><circle cx="72" cy="46" r="4" fill="#fffaf5" stroke="${ink}" stroke-width="2.5"/></svg>`)
    readonly property string feather: uri(`<svg xmlns="http://www.w3.org/2000/svg" width="24" height="14" viewBox="0 0 24 14"><ellipse cx="12" cy="7" rx="10" ry="5" fill="#fffaf5" stroke="${ink}" stroke-width="2" stroke-opacity="0.6"/></svg>`)
    readonly property string sweat: uri(`<svg xmlns="http://www.w3.org/2000/svg" width="20" height="28" viewBox="0 0 20 28"><path d="M10 2 q -9 14 0 22 q 9 -8 0 -22 Z" fill="#cfe3f5" stroke="${ink}" stroke-width="3"/></svg>`)
    readonly property string lines: uri(`<svg xmlns="http://www.w3.org/2000/svg" width="50" height="50" viewBox="0 0 50 50"><path d="M6 10 h22 M2 25 h28 M6 40 h22" stroke="${ink}" stroke-width="4" stroke-linecap="round"/></svg>`)
    readonly property string drop: uri(`<svg xmlns="http://www.w3.org/2000/svg" width="10" height="24" viewBox="0 0 10 24"><rect x="2" y="2" width="6" height="20" rx="3" fill="#9cc3e6" stroke="${ink}" stroke-width="1.6"/></svg>`)
    readonly property string puddle: uri(`<svg xmlns="http://www.w3.org/2000/svg" width="200" height="24" viewBox="0 0 200 24"><ellipse cx="100" cy="12" rx="96" ry="9" fill="#cfe3f5" stroke="${ink}" stroke-width="2.5" stroke-opacity="0.7"/></svg>`)
}
