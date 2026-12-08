import QtQuick
import qs.modules.mochi

// Small ink-outlined icons for the four demo cards (qr, photo, shouts, globe).
MochiSvg {
    id: icon
    property string kind: "qr"
    readonly property string ink: String(Mochi.ink)
    svg: {
        const k = ink, s = `stroke="${k}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"`;
        const b = {
            qr: `<rect x="8" y="8" width="64" height="64" rx="12" fill="${Mochi.paper}" ${s}/>`
                + `<rect x="18" y="18" width="16" height="16" rx="3" fill="${k}"/><rect x="46" y="18" width="16" height="16" rx="3" fill="${k}"/>`
                + `<rect x="18" y="46" width="16" height="16" rx="3" fill="${k}"/><rect x="46" y="46" width="7" height="7" fill="${Mochi.alert}"/><rect x="55" y="55" width="7" height="7" fill="${k}"/>`,
            photo: `<rect x="6" y="16" width="68" height="52" rx="12" fill="${Mochi.sky}" ${s}/><path d="M6 56 L28 36 L44 50 L54 42 L74 58" fill="none" ${s}/>`
                + `<path d="M58 8 c-8 0 -12 6 -12 11 c0 8 12 18 12 18 s12 -10 12 -18 c0 -5 -4 -11 -12 -11 z" fill="${Mochi.alert}" ${s}/><circle cx="58" cy="19" r="3.5" fill="${Mochi.paper}"/>`,
            shouts: `<rect x="22" y="10" width="36" height="62" rx="9" fill="${Mochi.paper}" ${s}/><circle cx="40" cy="62" r="3" fill="${k}"/>`
                + `<path d="M8 26 q-5 10 0 20 M14 30 q-3 6 0 12 M72 26 q5 10 0 20 M66 30 q3 6 0 12" fill="none" ${s}/>`,
            globe: `<circle cx="40" cy="40" r="31" fill="${Mochi.sky}" ${s}/><path d="M22 26 q10 -6 18 2 q6 6 0 12 q-8 4 -4 12 M50 18 q8 8 2 16 q-4 6 6 12" fill="${Mochi.dough}" ${s}/>`
                + `<path d="M40 40 Q58 4 74 22" fill="none" stroke="${Mochi.alert}" stroke-width="3.5" stroke-linecap="round"/><circle cx="74" cy="22" r="4" fill="${Mochi.butter}" ${s}/>`
        }[kind] ?? "";
        return MochiArt.svg(80, 80, b);
    }
}
