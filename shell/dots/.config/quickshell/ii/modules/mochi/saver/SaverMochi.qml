pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import qs.modules.mochi

// One doodle mochi of the screensaver. The stage's planner (10 Hz) sets the current step
// (act, t0, dur, from/to); everything you see is a plain function of the stage's 30 fps
// clock, so there are no running QML animations. Positions are in the layer's logical px;
// (x0,y0)/(x1,y1) are the bottom-centre "feet".
Item {
    id: m
    required property Item stage
    property int idx: 0
    property real size: 100
    readonly property real h: size * 0.8
    readonly property real foot: 211 / 240          // feet line of the 300x240 art
    property string fill: "#fffaf5"
    property string blush: "#ffb3a7"
    property int seed: 1
    property string species: "mochi"   // mochi, cat, bunny, chick, frog, ghost, clawd
    readonly property bool floaty: species === "ghost"

    // ---- current step (written by the planner) ----
    property string act: "hidden"
    property real t0: 0
    property real dur: 1
    property real x0: -500
    property real y0: -500
    property real x1: -500
    property real y1: -500
    property real arcH: 0
    property int facing: 1
    property bool rope: false
    property real ropeX: 0
    property real ropeL: 0
    property bool leader: false
    property var partner: null
    property Item stackOn: null
    property real stackOff: 0
    property real extra: 0
    property bool showArc: false
    property bool landing: false
    property real landedAt: -1e9
    // planner bookkeeping (not bound to)
    property var plat: null
    property var queue: []
    property real fx: -500                           // where the current step ends
    property real fy: -500
    property string last: ""

    readonly property real e: stage.clock - t0
    readonly property real t: dur > 0 ? Math.max(0, Math.min(1, e / dur)) : 1

    function smooth(u) { return u * u * (3 - 2 * u); }
    function keyed(p, ks) { // [[p, v], ...] piecewise, smoothstep between keys
        for (let i = 1; i < ks.length; i++) {
            if (p <= ks[i][0]) {
                const a = ks[i - 1], b = ks[i];
                return a[1] + (b[1] - a[1]) * smooth((p - a[0]) / (b[0] - a[0]));
            }
        }
        return ks[ks.length - 1][1];
    }
    readonly property var bumpX: [[0, 0], [0.42, 58], [0.5, 40], [0.7, -14], [1, 0]]   // board bumpL
    readonly property var bumpR: [[0, 0], [0.42, 4], [0.5, -8], [0.7, -3], [1, 0]]

    // [x, y, rotation, scaleX, scaleY]
    readonly property var pose: {
        const c = stage.clock, e = m.e, t = m.t;
        let x = x0, y = y0, rot = 0, sx = 1, sy = 1;
        switch (act) {
        case "hidden": return [x0, -1000, 0, 1, 1];
        case "walk": case "chase": {
            const fast = act === "chase";
            x = x0 + (x1 - x0) * t;
            y = y0 - (fast ? 12 : 8) * Math.abs(Math.sin(Math.PI * e / (fast ? 200 : 280)));
            break;
        }
        case "float": { // the ghost: glides anywhere, bobbing
            const u = smooth(t);
            x = x0 + (x1 - x0) * u;
            y = y0 + (y1 - y0) * u + 10 * Math.sin(2 * Math.PI * e / 1800);
            rot = 4 * Math.sin(2 * Math.PI * e / 2600);
            break;
        }
        case "drop": x = x0; y = y0 + (y1 - y0) * t * t; sy = 1 + 0.1 * t; sx = 1 - 0.06 * t; break;
        case "jump": case "fall": {
            x = x0 + (x1 - x0) * t;
            y = y0 + (y1 - y0) * t - arcH * 4 * t * (1 - t);
            const s = Math.sin(Math.PI * t);
            sy = 1 + 0.08 * s; sx = 1 - 0.05 * s;
            rot = act === "jump" ? facing * 10 * s : 0;
            break;
        }
        case "slide": x = x0; y = y0 + (y1 - y0) * t * (0.35 + 0.65 * t); rot = -facing * 5; sx = 0.96; break;
        case "nap": { const s = 0.5 + 0.5 * Math.sin(2 * Math.PI * e / 3000); sx = 1 + 0.03 * s; sy = 1 - 0.04 * s; break; }
        case "push": { const s = 0.5 + 0.5 * Math.sin(2 * Math.PI * e / 700); rot = facing * (8 + 3 * s); x = x0 + facing * 4 * s; break; }
        case "bump": { const p = (e % 1800) / 1800; x = x0 + facing * keyed(p, bumpX); rot = facing * keyed(p, bumpR); break; }
        case "roll": { const u = 1 - (1 - t) * (1 - t); x = x0 + (x1 - x0) * u; rot = facing * 720 * u; break; }
        case "hop": y = y0 - 26 * Math.abs(Math.sin(Math.PI * e / 380)); break;
        // ---- ground games ----
        case "parade": { // conga line: bouncier walk with a sway
            x = x0 + (x1 - x0) * t;
            y = y0 - 16 * Math.abs(Math.sin(Math.PI * e / 360));
            rot = 7 * Math.sin(Math.PI * e / 360);
            break;
        }
        case "water": { const s = Math.sin(2 * Math.PI * e / 900); rot = facing * (9 + 2 * s); y = y0 - 2 * s; break; }
        case "kick": {
            const L = (e - (leader ? 0 : 1200) + 2400) % 2400;   // since I kicked
            if (L < 320) { const q = Math.sin(Math.PI * L / 320); x = x0 + facing * 12 * q; rot = facing * 10 * q; sy = 1 - 0.05 * q; }
            break;
        }
        case "munch": { const q = Math.abs(Math.sin(e / 260)); sy = 1 - 0.05 * q; sx = 1 + 0.03 * q; break; }
        case "bubbles": { const q = 0.5 + 0.5 * Math.sin(2 * Math.PI * e / 1500); sx = 1 + 0.06 * q; sy = 1 - 0.03 * q; break; }
        case "puddle": {
            const p = (e % 600) / 600;
            y = y0 - 34 * Math.sin(Math.PI * p);
            if (p < 0.14) { const q = Math.sin(Math.PI * p / 0.14); sy = 1 - 0.14 * q; sx = 1 + 0.1 * q; }
            break;
        }
        case "swing": {
            const amp = 30 * Math.min(1, e / 700);
            const th = -amp * Math.sin(2 * Math.PI * e / 2400);
            const r = th * Math.PI / 180, d = ropeL + h * 0.71;
            x = ropeX - d * Math.sin(r); y = d * Math.cos(r); rot = th;
            break;
        }
        case "stack": case "towerBase": {
            const th = stage.towerAngle(extra);
            if (act === "stack" && stackOn) {
                const r = th * Math.PI / 180;
                x = stackOn.x0 + stackOff * Math.sin(r); y = stackOn.y0 - stackOff * Math.cos(r);
            }
            rot = th;
            break;
        }
        case "peek": {
            const p = t < 0.2 ? t / 0.2 : t > 0.8 ? (1 - t) / 0.2 : 1, inn = smooth(p);
            x = facing > 0 ? -0.75 * h + inn * 0.5 * h : stage.width + 0.75 * h - inn * 0.5 * h;
            rot = facing * 90;
            break;
        }
        case "scatter": x = x0 + (x1 - x0) * t * t; y = y0 + (y1 - y0) * t * t; rot = facing * 30 * t; break;
        case "trip": {
            const k = t < 0.15 ? t / 0.15 : t < 0.65 ? 1 : 1 - (t - 0.65) / 0.35;
            rot = facing * 82 * smooth(Math.max(0, Math.min(1, k)));
            break;
        }
        case "sneeze": {
            if (t < 0.55) { const k = t / 0.55; sx = sy = 1 + 0.08 * k; }
            else { const k = Math.min(1, (t - 0.55) / 0.12); x = x0 - facing * 22 * k; sy = 1 - 0.1 * (1 - k); }
            break;
        }
        case "pillow": {
            const L = (e - (leader ? 0 : 1400) + 2800) % 2800;       // time since a pillow hit me
            if (e > 1400 && L < 260) { const q = Math.sin(Math.PI * L / 260); sy = 1 - 0.14 * q; sx = 1 + 0.08 * q; x = x0 - facing * 8 * q; }
            break;
        }
        }
        const L = c - landedAt; // landing squish
        if (L >= 0 && L < 240) { const q = Math.sin(Math.PI * L / 240); sy *= 1 - 0.16 * q; sx *= 1 + 0.1 * q; }
        return [x, y, rot, sx, sy];
    }

    readonly property string face: {
        const g = stage.gazeTarget(m);
        if (g) return g;
        switch (act) {
        case "look": return Math.floor(e / 900) % 2 ? "lookL" : "lookR";
        case "nap": return "sleep";
        case "chase": case "kite": case "sit": case "swing": case "float": return "smile";
        case "jump": case "slide": return "wee";
        case "fall": case "drop": case "scatter": return "surprised";
        case "bump": return "fight";
        case "roll": case "trip": return "dizzy";
        case "giggle": case "hop": case "puddle": case "parade": case "kick": case "munch": return "happy";
        case "water": return "smile";
        case "bubbles": return Math.floor(e / 1500) % 2 ? "wee" : "smile";
        case "push": case "towerBase": return "push";
        case "stack": return stackOff > h * 1.2 ? "surprised" : "smile";
        case "ropeDrop": case "stargaze": return "up";
        case "peek": return "lookR";
        case "sneeze": return t < 0.55 ? "sneeze" : "open";
        case "pillow": {
            const L = (e - (leader ? 0 : 1400) + 2800) % 2800;
            return e > 1400 && L < 500 ? "surprised" : "happy";
        }
        default: return "open";
        }
    }

    property var cache: ({})
    function src(k, f) {
        const key = k + f;
        return cache[key] ?? (cache[key] = MochiSaverArt.uri(MochiSaverArt.svg(fill, blush, seed, k, f, species)));
    }

    // ---- the body ----
    Item {
        id: body
        x: m.pose[0] - m.size / 2
        y: m.pose[1] - m.h * m.foot
        width: m.size
        height: m.h
        readonly property real oy: m.act === "roll" ? m.h * 0.58 : m.h * m.foot
        transform: [
            Scale { origin.x: m.size / 2; origin.y: body.oy; xScale: m.pose[3] * m.facing; yScale: m.pose[4] },
            Rotation { origin.x: m.size / 2; origin.y: body.oy; angle: m.pose[2] }
        ]
        Repeater {
            model: 3
            delegate: Image {
                required property int index
                anchors.fill: parent
                visible: m.stage.boil === index
                source: m.src(index, m.face)
                sourceSize: Qt.size(Math.ceil(m.size * 2), Math.ceil(m.h * 2))
                smooth: true
                cache: true
            }
        }
    }

    // ---- extras, created only while in use ----
    readonly property real cx: pose[0]
    readonly property real cy: pose[1]

    Loader { // "z z" while napping
        active: m.act === "nap"
        sourceComponent: Item {
            Repeater {
                model: 2
                delegate: Text {
                    required property int index
                    readonly property real p: ((m.e + index * 1000) % 2000) / 2000
                    x: m.cx + m.facing * m.size * 0.32 + index * 10
                    y: m.cy - m.h * 0.78 - index * 14 - 34 * p
                    opacity: 1 - p
                    text: "z"
                    color: MochiSaverArt.ink
                    font.family: Mochi.font
                    font.weight: Font.DemiBold
                    font.pixelSize: index ? 13 : 17
                }
            }
        }
    }
    Loader { // pushing: sweat drop + motion lines behind
        active: m.act === "push"
        sourceComponent: Item {
            Image {
                source: MochiSaverArt.sweat
                width: 12; height: 17
                x: m.cx + m.facing * m.size * 0.18 - 6
                y: m.cy - m.h * 0.86 + 6 * ((m.e % 1400) / 1400)
                opacity: 1 - ((m.e % 1400) / 1400) * 0.6
            }
            Image {
                source: MochiSaverArt.lines
                width: 30; height: 30
                mirror: m.facing < 0
                x: m.cx - m.facing * (m.size * 0.55 + 14) - 15
                y: m.cy - m.h * 0.45
                opacity: 0.6 + 0.4 * Math.abs(Math.sin(m.e / 220))
            }
        }
    }
    Loader { // chase: the butterfly just ahead
        active: m.act === "chase"
        sourceComponent: Image {
            source: MochiSaverArt.butterfly
            width: 30; height: 25
            readonly property real away: m.t > 0.85 ? (m.t - 0.85) / 0.15 : 0
            x: m.cx + m.facing * (m.size * 0.6 + 30 + 12 * Math.sin(m.e / 300)) - 15
            y: m.cy - m.h - 20 + 16 * Math.sin(2 * Math.PI * m.e / 900) - 120 * away
            opacity: 1 - away
            transform: Scale { origin.x: 15; xScale: 0.55 + 0.45 * Math.abs(Math.sin(2 * Math.PI * m.e / 260)) }
        }
    }
    Loader { // jump: dashed arc of the path
        active: m.act === "jump" && m.showArc
        sourceComponent: Shape {
            opacity: 0.85 * (1 - m.t * 0.5)
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: MochiSaverArt.ink
                strokeWidth: 3
                fillColor: "transparent"
                strokeStyle: ShapePath.DashLine
                dashPattern: [1, 3]
                capStyle: ShapePath.RoundCap
                startX: m.x0; startY: m.y0 - m.h * 0.35
                PathQuad {
                    x: m.x1; y: m.y1 - m.h * 0.35
                    controlX: (m.x0 + m.x1) / 2; controlY: (m.y0 + m.y1) / 2 - m.h * 0.35 - 2 * m.arcH
                }
            }
        }
    }
    Loader { // swing: dashed rope from the top edge
        active: m.rope
        sourceComponent: Item {
            id: ropeItem
            x: m.ropeX
            y: 0
            readonly property real len: m.act === "ropeDrop" ? m.ropeL * m.smooth(m.t)
                : m.act === "fall" ? m.ropeL * (1 - m.t) : m.ropeL
            rotation: m.act === "swing" ? m.pose[2] : 0
            transformOrigin: Item.TopLeft
            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: MochiSaverArt.ink
                    strokeWidth: 3
                    fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [1, 2]
                    capStyle: ShapePath.RoundCap
                    startX: 0; startY: 0
                    PathLine { x: 0; y: Math.max(1, ropeItem.len) }
                }
            }
        }
    }
    Loader { // kite on a dashed string
        active: m.act === "kite"
        sourceComponent: Item {
            id: kiteItem
            readonly property real rise: m.smooth(Math.min(1, m.e / 1800)) * (m.t > 0.9 ? 1 - (m.t - 0.9) / 0.1 : 1)
            readonly property real kx: m.cx + m.facing * (150 + 24 * Math.sin(2 * Math.PI * m.e / 5200))
            readonly property real ky: m.cy - m.h * 0.5 - 60 - 300 * rise + 14 * Math.sin(2 * Math.PI * m.e / 3700)
            Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: MochiSaverArt.ink
                    strokeWidth: 3
                    fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [0.7, 2.4]
                    capStyle: ShapePath.RoundCap
                    startX: m.cx + m.facing * m.size * 0.36; startY: m.cy - m.h * 0.35
                    PathQuad {
                        x: kiteItem.kx; y: kiteItem.ky + 50
                        controlX: (m.cx + kiteItem.kx) / 2 + m.facing * 30
                        controlY: (m.cy + kiteItem.ky) / 2 + 60
                    }
                }
            }
            Image {
                source: MochiSaverArt.kite(m.stage.accent)
                width: 52; height: 70
                x: parent.kx - 26
                y: parent.ky - 18
                rotation: -5 + 11 * (0.5 + 0.5 * Math.sin(2 * Math.PI * m.e / 2600))
            }
        }
    }
    Loader { // play fight: butter star at each hit (one of the pair draws it)
        active: m.act === "bump" && m.leader
        sourceComponent: Image {
            readonly property real p: (m.e % 1800) / 1800
            readonly property real k: m.keyed(p, [[0, 0], [0.38, 0], [0.45, 1.15], [0.52, 1.15], [0.62, 0], [1, 0]])
            source: MochiSaverArt.star
            width: 40; height: 40
            x: m.x0 + m.facing * (m.size * 0.5 + 58) - 20
            y: m.y0 - m.h * 0.95
            scale: Math.max(0.01, k)
            opacity: Math.min(1, k)
        }
    }
    Loader { // pillow fight: the pillow flies between the two, feathers drift down
        active: m.act === "pillow" && m.leader && m.partner !== null
        sourceComponent: Item {
            readonly property real ph: (m.e % 2800) / 2800
            readonly property bool out: ph < 0.5
            readonly property real u: out ? ph / 0.5 : (ph - 0.5) / 0.5
            readonly property real ax: m.x0; readonly property real ay: m.y0 - m.h * 0.75
            readonly property real bx: m.partner ? m.partner.x0 : m.x0; readonly property real by: m.partner ? m.partner.y0 - m.partner.h * 0.75 : ay
            readonly property real fromX: out ? ax : bx; readonly property real fromY: out ? ay : by
            readonly property real toX: out ? bx : ax; readonly property real toY: out ? by : ay
            readonly property real hitAge: m.e < 1400 ? 1e9 : (m.e - 1400) % 1400   // since the last landing
            readonly property real hitX: out ? ax : bx
            readonly property real hitY: out ? ay : by
            Image {
                source: MochiSaverArt.pillow
                width: 54; height: 38
                x: parent.fromX + (parent.toX - parent.fromX) * parent.u - 27
                y: parent.fromY + (parent.toY - parent.fromY) * parent.u - 90 * 4 * parent.u * (1 - parent.u) - 19
                rotation: (parent.out ? 1 : -1) * 300 * parent.u
            }
            Repeater {
                model: 4
                delegate: Image {
                    required property int index
                    readonly property real p: Math.min(1, parent.hitAge / 1600)
                    source: MochiSaverArt.feather
                    width: 18; height: 10
                    x: parent.hitX + (index - 1.5) * 16 + (16 + index * 7) * p - 9
                    y: parent.hitY - 20 + 70 * p + index * 4
                    rotation: (index % 2 ? 160 : -140) * p
                    opacity: 1 - p
                }
            }
        }
    }
    Loader { // rain: puddle under the hopping mochi, splashes on landing
        active: m.act === "puddle"
        sourceComponent: Item {
            readonly property real p: (m.e % 600) / 600
            Image {
                source: MochiSaverArt.puddle
                width: m.size * 1.7; height: 16
                x: m.x0 - width / 2
                y: m.y0 - 10
                opacity: Math.min(1, m.e / 300) * (m.t > 0.92 ? (1 - m.t) / 0.08 : 1)
            }
            Repeater {
                model: 2
                delegate: Image {
                    required property int index
                    readonly property real q: parent.p < 0.3 ? parent.p / 0.3 : 1
                    source: MochiSaverArt.drop
                    width: 6; height: 13
                    visible: parent.p < 0.3
                    x: m.x0 + (index ? 1 : -1) * (m.size * 0.45 + 30 * q) - 3
                    y: m.y0 - 10 - 26 * Math.sin(Math.PI * q)
                    rotation: (index ? 1 : -1) * 40
                    opacity: 1 - q
                }
            }
        }
    }
    Loader { // sneeze: a little "achoo"
        active: m.act === "sneeze" && m.t > 0.55
        sourceComponent: Text {
            x: m.cx + m.facing * m.size * 0.55 - (m.facing < 0 ? width : 0)
            y: m.cy - m.h * 0.75 - 18 * (m.t - 0.55)
            opacity: 1 - (m.t - 0.55) / 0.45
            text: "achoo"
            color: MochiSaverArt.ink
            font.family: Mochi.font
            font.weight: Font.DemiBold
            font.pixelSize: 16
        }
    }
    Loader { // watering a flower: the can tips, drops fall
        active: m.act === "water"
        sourceComponent: Item {
            Image {
                source: MochiSaverArt.can
                width: 52; height: 39
                mirror: m.facing < 0
                x: m.cx + m.facing * (m.size * 0.42) - 26
                y: m.cy - m.h * 0.62
                rotation: m.facing * (22 + 6 * Math.sin(2 * Math.PI * m.e / 900))
            }
            Repeater {
                model: 3
                delegate: Image {
                    required property int index
                    readonly property real p: ((m.e + index * 330) % 1000) / 1000
                    source: MochiSaverArt.drop
                    width: 6; height: 13
                    x: m.cx + m.facing * (m.size * 0.42 + 30 + index * 5) - 3
                    y: m.cy - m.h * 0.5 + (m.h * 0.5 - 6) * p
                    opacity: m.t < 0.9 ? 1 - p * 0.5 : 0
                }
            }
        }
    }
    Loader { // kick-about: the ball rolls and bounces between the two (one of the pair draws it)
        active: m.act === "kick" && m.leader && m.partner !== null
        sourceComponent: Image {
            readonly property real ph: (m.e % 2400) / 2400
            readonly property bool out: ph < 0.5
            readonly property real u: out ? ph / 0.5 : (ph - 0.5) / 0.5
            readonly property real ax: m.x0 + m.size * 0.45
            readonly property real bx: m.partner ? m.partner.x0 - m.partner.size * 0.45 : ax
            source: MochiSaverArt.ball
            width: 40; height: 40
            x: (out ? ax + (bx - ax) * u : bx + (ax - bx) * u) - 20
            y: m.y0 - 40 - 70 * 4 * u * (1 - u)
            rotation: (out ? 1 : -1) * 540 * u
        }
    }
    Loader { // soap bubbles drifting up
        active: m.act === "bubbles"
        sourceComponent: Item {
            Repeater {
                model: 5
                delegate: Image {
                    required property int index
                    readonly property real p: ((m.e + index * 420) % 2100) / 2100
                    readonly property real sz: 16 + (index * 7) % 18
                    source: MochiSaverArt.bubble
                    width: sz; height: sz
                    visible: m.e > index * 420
                    x: m.cx + m.facing * (m.size * 0.4 + 60 * p) + 14 * Math.sin(p * 6 + index) - sz / 2
                    y: m.cy - m.h * 0.45 - 170 * p - sz / 2
                    opacity: (m.t > 0.92 ? (1 - m.t) / 0.08 : 1) * (p > 0.85 ? (1 - p) / 0.15 : 1)
                }
            }
        }
    }
    Loader { // parade leader carries a little flag
        active: m.act === "parade" && m.leader
        sourceComponent: Image {
            source: MochiSaverArt.flag
            width: 30; height: 45
            mirror: m.facing < 0
            x: m.cx + m.facing * m.size * 0.3 - 15
            y: m.cy - m.h - 38
            rotation: m.facing * (6 * Math.sin(Math.PI * m.e / 360))
        }
    }
}
