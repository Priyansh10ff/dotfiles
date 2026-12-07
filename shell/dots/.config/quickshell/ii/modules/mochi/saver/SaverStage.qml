pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.services
import qs.modules.mochi

// The screensaver's playground on one monitor: a dough tint over the real windows and a
// crowd of doodle mochis using the windows' top edges as floors, their sides as walls and
// the bottom of the screen as the ground. Only reads the window map; never moves, resizes
// or focuses a window (pushing one is acting only).
//
// One 30 fps clock drives every pose; a 10 Hz planner picks each mochi's next step
// (weighted random, so the screen never loops). Any JS error in the planner unloads the
// whole saver (MochiSaverState.fail).
Item {
    id: stage
    required property string screenName

    // ---- clock ----
    property real clock: 0
    readonly property real startMs: Date.now()
    readonly property int boil: Math.floor(clock / 166) % 3          // line boil, ~6 fps
    Timer {
        interval: 33                                                // 30 fps cap
        repeat: true
        running: true
        onTriggered: stage.clock = Date.now() - stage.startMs
    }

    readonly property string accent: "#ffb3a7"
    readonly property bool extras: MochiConfig.saverWeatherExtras
    readonly property bool night: extras && MochiSky.night
    readonly property bool raining: extras && ["rain", "thunder"].includes(MochiSky.condition)

    function rand(a, b) { return a + Math.random() * (b - a); }
    function clamp(v, a, b) { return Math.max(a, Math.min(b, v)); }

    // ---- window map ----
    property var wins: []
    property var plats: []
    property var walls: []
    property var testWindows: null     // [{x,y,w,h,z}] instead of Hyprland's (offscreen tests only)
    function readMap() {
        const mon = HyprlandData.monitors.find(mm => mm.name === screenName);
        let list = [];
        if (testWindows) list = testWindows;
        else if (mon) {
            const ws = mon.activeWorkspace?.id, sp = mon.specialWorkspace?.id ?? 0;
            list = HyprlandData.windowList.filter(w => w.mapped && !w.hidden
                    && (w.workspace?.id === ws || (sp !== 0 && w.workspace?.id === sp) || (w.pinned && w.monitor === mon.id)))
                .map(w => ({
                    x: w.at[0] - mon.x, y: w.at[1] - mon.y, w: w.size[0], h: w.size[1],
                    z: (sp !== 0 && w.workspace?.id === sp ? 2000 : (w.floating || w.pinned) ? 1000 : 0) + 100 - Math.min(99, w.focusHistoryID ?? 99)
                }));
        }
        const W = width, H = height;
        const ps = [{ x0: 0, x1: W, y: H, ground: true, le: false, re: false }];
        for (const a of list) {
            if (a.y < 24 || a.y > H - 80) continue;
            const ax0 = Math.max(0, a.x), ax1 = Math.min(W, a.x + a.w);
            let segs = [[ax0, ax1]];
            for (const b of list) {
                if (b === a || b.z <= a.z || !(b.y < a.y - 1 && b.y + b.h > a.y)) continue;
                const out = [];
                for (const s of segs) {
                    if (b.x + b.w <= s[0] || b.x >= s[1]) { out.push(s); continue; }
                    if (b.x > s[0]) out.push([s[0], b.x]);
                    if (b.x + b.w < s[1]) out.push([b.x + b.w, s[1]]);
                }
                segs = out;
            }
            for (const s of segs)
                if (s[1] - s[0] >= 90) ps.push({ x0: s[0], x1: s[1], y: a.y, ground: false, le: s[0] === ax0, re: s[1] === ax1 });
        }
        const ws = [];
        for (const a of list) {
            ws.push({ x: a.x, top: a.y, bot: a.y + a.h, side: -1 });
            ws.push({ x: a.x + a.w, top: a.y, bot: a.y + a.h, side: 1 });
        }
        if (!clouds.length && W > 0) clouds = makeClouds(list, W, H);
        for (const c of clouds) ps.push({ x0: c.x + c.w * 0.08, x1: c.x + c.w * 0.92, y: c.y, ground: false, cloud: true, le: false, re: false });
        wins = list; plats = ps; walls = ws;
        revalidate();
    }
    // Doodle clouds at four heights, so the pets play all over the screen and not only on the
    // ground (made once per run; drawn in the scene; never where a window top already is).
    property var clouds: []
    function makeClouds(list, W, H) {
        const out = [];
        const tiers = [0.80, 0.62, 0.45, 0.28];
        tiers.forEach((f, i) => {
            const per = W > 1600 ? 2 : 1;
            for (let j = 0; j < per; j++) {
                for (let tries = 0; tries < 8; tries++) {
                    const w = rand(230, 320), y = Math.round(H * f + rand(-30, 30));
                    const half = W / per, x = Math.round(rand(j * half + 30, (j + 1) * half - w - 30));
                    const clash = list.some(a => Math.abs(a.y - y) < 90 && a.x < x + w && a.x + a.w > x)
                        || out.some(c => Math.abs(c.y - y) < 120 && c.x < x + w + 60 && c.x + c.w + 60 > x);
                    if (!clash && x > 10 && x + w < W - 10) { out.push({ x: x, y: y, w: w, seed: i * 7 + j }); break; }
                }
            }
        });
        return out;
    }
    Repeater { // the clouds (under the pets)
        model: stage.clouds
        delegate: Image {
            required property var modelData
            z: 4
            source: MochiSaverArt.cloud(modelData.seed)
            x: modelData.x
            y: modelData.y - modelData.w * 0.267 * 10 / 80 - 2
            width: modelData.w
            height: modelData.w * 0.267
            sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
            opacity: stage.booted ? 1 : 0
        }
    }

    Connections {
        target: HyprlandData
        function onWindowListChanged() { mapTimer.restart(); }
        function onMonitorsChanged() { mapTimer.restart(); }
    }
    Timer { id: mapTimer; interval: 120; onTriggered: stage.readMap() }

    function supportAt(x, y) {
        return plats.find(q => Math.abs(q.y - y) < 4 && x >= q.x0 - 8 && x <= q.x1 + 8) ?? null;
    }
    function below(x, y) { // highest platform under (x, y); the ground at worst
        let best = plats[0];
        for (const q of plats) if (q.y > y + 4 && x >= q.x0 && x <= q.x1 && q.y < best.y) best = q;
        return best;
    }
    function roomy(q, m) { return q.y - m.h * 0.74 >= 0 && q.x1 - q.x0 >= m.size * 0.9; }

    // ---- the crowd ----
    property int count: 0            // fixed once at boot (a binding would rebuild the crowd on resize)
    function crowdSize() {
        const c = MochiConfig.saverCount;
        if (c !== "auto" && !isNaN(parseInt(c))) return clamp(parseInt(c), 1, 20);
        return clamp(Math.round(width * height / 170000), 10, 16);
    }
    readonly property var fills: ["#fffaf5", "#ffe8a3", "#cfe8d4", "#cfe3f5", accent]
    property var mochis: []
    readonly property var speciesList: ["mochi", "clawd", "cat", "bunny", "chick", "frog", "ghost", "mochi", "cat", "clawd", "bunny", "mochi", "chick", "frog", "mochi", "cat"]
    function fillFor(sp, i) {
        switch (sp) {
        case "clawd": return MochiSaverArt.clawdOrange;
        case "chick": return "#ffe8a3";
        case "frog": return "#cfe8d4";
        case "ghost": return "#fffaf5";
        case "cat": return ["#fffaf5", "#ffe8a3", "#cfe3f5"][i % 3];
        case "bunny": return ["#fffaf5", "#cfe3f5", "#ffb3a7"][i % 3];
        default: return fills[i % 5];
        }
    }
    Repeater {
        id: crowd
        model: stage.count
        delegate: SaverMochi {
            required property int index
            stage: stage
            idx: index
            seed: index * 13 + 5 + Math.floor(Math.random() * 1000)
            size: 70 + ((index * 37) % 61) + Math.random() * 6        // ~70-130
            species: stage.speciesList[index % stage.speciesList.length]
            fill: stage.fillFor(species, index)
            blush: species === "clawd" ? "#f2b49a" : fill === stage.accent ? "#ffe8a3" : "#ffb3a7"
            z: 10 + index
        }
    }

    // ---- planner ----
    function begin(m, s) {
        if (typeof s === "function") s = s();
        if (!s) { next(m); return; }
        const sx = s.x0 ?? m.fx, sy = s.y0 ?? m.fy;
        m.x0 = sx; m.y0 = sy;
        m.x1 = s.x1 ?? sx; m.y1 = s.y1 ?? sy;
        m.arcH = s.arcH ?? 0;
        m.dur = Math.max(1, s.dur);
        if (s.facing) m.facing = s.facing;
        else if (Math.abs(m.x1 - m.x0) > 1) m.facing = m.x1 > m.x0 ? 1 : -1;
        m.rope = !!s.rope;
        m.leader = !!s.leader;
        m.stackOn = s.stackOn ?? null;
        m.stackOff = s.stackOff ?? 0;
        m.extra = s.extra ?? 0;
        m.showArc = !!s.arc;
        m.landing = !!s.lands;
        if (s.plat !== undefined) m.plat = s.plat;
        m.fx = s.fx ?? m.x1; m.fy = s.fy ?? m.y1;
        m.t0 = clock;
        m.act = s.act;
    }
    function next(m) {
        if (m.queue.length) { begin(m, m.queue.shift()); return; }
        if (m.partner) m.partner = null;
        if (m.act === "hidden") return;
        if (m.floaty) { begin(m, floatStep(m)); return; }
        if (!m.plat || !supportAt(m.fx, m.fy)) { fall(m); return; }
        choose(m);
    }
    function fall(m) {
        const q = below(m.fx, m.fy - 2);
        const p = supportAt(m.fx, m.fy);
        if (p) { m.plat = p; begin(m, { act: "look", dur: 1500 }); return; }
        m.queue = [];
        begin(m, { act: "fall", x0: m.fx, y0: m.fy, x1: clamp(m.fx, q.x0 + 10, q.x1 - 10), y1: q.y,
                   dur: 300 + Math.sqrt(Math.max(0, q.y - m.fy)) * 22, lands: true, plat: q });
    }
    function settle(m) { // stop mid-walk where it is
        m.queue = [];
        m.fx = m.pose[0];
        m.fy = m.plat ? m.plat.y : m.pose[1];
    }
    function free(o) {
        return o.act !== "hidden" && !o.partner && o.queue.length === 0 && o.plat
            && ["look", "sit", "walk", "stargaze"].includes(o.act);
    }
    function interrupt(m) { // map changed under it, or a partner went away
        const p = m.partner;
        m.queue = []; m.partner = null;
        if (p) { p.partner = null; p.queue = []; if (p.act !== "fall") { settle(p); next(p); } }
    }
    function revalidate() {
        for (const m of mochis) {
            if (["hidden", "drop", "jump", "fall", "scatter", "peek", "slide", "swing", "ropeDrop", "float"].includes(m.act)) continue;
            if (m.act === "stack" || m.act === "towerBase") continue;   // towers only stand on the ground
            const p = supportAt(m.fx, m.fy);
            if (p) { m.plat = p; continue; }
            interrupt(m);
            m.fx = m.pose[0]; m.fy = m.pose[1];
            fall(m);
        }
    }

    function walkTo(m, x, speed) {
        return { act: "walk", x1: x, y1: m.plat.y, dur: Math.max(300, Math.abs(x - m.fx) / speed * 1000) };
    }
    readonly property var builders: ({
        wander: m => {
            const p = m.plat, lo = p.x0 + m.size * 0.35, hi = p.x1 - m.size * 0.35;
            if (hi - lo < 60) return false;
            let x = rand(lo, hi);
            if (Math.abs(x - m.fx) < 80) x = m.fx + (m.fx - lo > hi - m.fx ? -1 : 1) * rand(80, 260);
            begin(m, walkTo(m, clamp(x, lo, hi), rand(55, 90)));
            return true;
        },
        look: m => { begin(m, { act: "look", dur: rand(1800, 3600) }); return true; },
        sit: m => { begin(m, { act: "sit", dur: rand(2500, 5500) }); return true; },
        nap: m => { begin(m, { act: "nap", dur: rand(6000, 12000) }); return true; },
        stargaze: m => { begin(m, { act: "stargaze", dur: rand(7000, 12000) }); return true; },
        jump: m => {
            const opts = plats.filter(q => q !== m.plat && roomy(q, m) && q.y - m.fy > (m.plat.ground ? -950 : -620)
                && Math.min(Math.abs(q.x0 - m.fx), Math.abs(q.x1 - m.fx), (m.fx >= q.x0 && m.fx <= q.x1) ? 0 : 1e9) < 650);
            if (!opts.length) return false;
            let sum = 0;
            for (const o of opts) sum += platWeight(o) * (o.y < m.fy ? 1.5 : 1);
            let r = Math.random() * sum, q = opts[0];
            for (const o of opts) { r -= platWeight(o) * (o.y < m.fy ? 1.5 : 1); if (r <= 0) { q = o; break; } }
            const x = clamp(m.fx + rand(-420, 420), q.x0 + m.size * 0.35, q.x1 - m.size * 0.35);
            const dy = q.y - m.fy, d = Math.hypot(x - m.fx, dy);
            begin(m, { act: "jump", x1: x, y1: q.y, arcH: dy < 0 ? -dy * 0.55 + 70 : 60 + d * 0.06,
                       dur: Math.min(1700, 650 + d * 0.5), lands: true, plat: q, arc: true });
            return true;
        },
        chase: m => {
            const p = m.plat;
            if (p.x1 - p.x0 < 320) return false;
            const x = m.fx - p.x0 > p.x1 - m.fx ? p.x0 + m.size * 0.4 : p.x1 - m.size * 0.4;
            if (Math.abs(x - m.fx) < 200) return false;
            begin(m, { act: "chase", x1: x, y1: p.y, dur: Math.max(1500, Math.abs(x - m.fx) / 150 * 1000) });
            m.queue = [{ act: "sit", dur: 1500 }];
            return true;
        },
        push: m => {
            const p = m.plat, W = width;
            const opts = [];
            for (const w of walls) {
                if (!(w.top < p.y - m.h * 0.5 && w.bot >= p.y - 45)) continue;
                const x = w.x + w.side * m.size * 0.36;   // just outside the window's side
                if (x < p.x0 + m.size * 0.2 || x > p.x1 - m.size * 0.2 || x < m.size * 0.5 || x > W - m.size * 0.5) continue;
                if (Math.abs(x - m.fx) > 900) continue;
                opts.push({ x: x, facing: w.side < 0 ? 1 : -1 });
            }
            if (!opts.length) return false;
            const o = opts[Math.floor(Math.random() * opts.length)];
            begin(m, walkTo(m, o.x, 85));
            m.queue = [{ act: "push", dur: rand(4000, 6000), facing: o.facing }, { act: "sit", dur: 1600 }];
            return true;
        },
        swing: m => {
            const p = m.plat;
            if (p.y < 340 + m.h) return false;
            const ax = clamp(m.fx, m.size, width - m.size);
            const L = clamp(p.y - m.h * 0.71 - 260, 110, 380);
            if (L + m.h * 0.71 > p.y - 120) return false;
            const hy = L + m.h * 0.71;
            m.ropeX = ax; m.ropeL = L;
            begin(m, { act: "ropeDrop", x1: ax, dur: 700, rope: true, x0: ax });
            m.queue = [
                { act: "jump", x1: ax, y1: hy, arcH: 40, dur: 600, rope: true },
                { act: "swing", x0: ax, y0: hy, dur: 2400 * Math.floor(rand(2, 4)), rope: true },
                () => { const q = below(ax, hy); return { act: "fall", x0: ax, y0: hy, x1: ax, y1: q.y, dur: 300 + Math.sqrt(q.y - hy) * 22, rope: true, lands: true, plat: q }; }
            ];
            return true;
        },
        kite: m => {
            if (!m.plat.ground || kiteBusy()) return false;
            begin(m, { act: "kite", dur: rand(10000, 14000), facing: m.fx < width / 2 ? 1 : -1 });
            m.queue = [{ act: "sit", dur: 1500 }];
            return true;
        },
        peek: m => {
            const p = m.plat, W = width;
            const canL = p.x0 <= 5, canR = p.x1 >= W - 5;
            if (!canL && !canR) return false;
            const side = canL && canR ? (m.fx < W / 2 ? -1 : 1) : canL ? -1 : 1;
            if (Math.abs((side < 0 ? 0 : W) - m.fx) > 900) return false;
            begin(m, walkTo(m, side < 0 ? -m.size * 0.7 : W + m.size * 0.7, 110));
            const y = rand(height * 0.22, height * 0.7);
            m.queue = [
                { act: "peek", x0: side < 0 ? -200 : W + 200, y0: y, dur: 4500, facing: side < 0 ? 1 : -1 },
                () => dropStep(m)
            ];
            return true;
        },
        slide: m => {
            const p = m.plat, W = width;
            if (p.ground) return false;
            const sides = [];
            if (p.re && p.x1 + m.size * 0.36 < W - m.size * 0.5) sides.push(1);
            if (p.le && p.x0 - m.size * 0.36 > m.size * 0.5) sides.push(-1);
            if (!sides.length) return false;
            const s = sides[Math.floor(Math.random() * sides.length)];
            const edge = s > 0 ? p.x1 : p.x0, out = edge + s * m.size * 0.36, top = p.y + m.h * 0.62;
            begin(m, walkTo(m, edge - s * m.size * 0.25, 90));
            m.queue = [
                { act: "jump", x1: out, y1: top, arcH: 36, dur: 380, facing: s },
                () => { const q = below(out, top); return { act: "slide", x0: out, y0: top, x1: out, y1: q.y, dur: Math.max(600, (q.y - top) / 420 * 1000), lands: true, plat: q, facing: s }; },
                { act: "sit", dur: 1200 }
            ];
            return true;
        },
        puddle: m => {
            if (!m.plat.ground) return false;
            begin(m, { act: "puddle", dur: 600 * Math.floor(rand(4, 7)) });
            m.queue = [{ act: "sit", dur: 1500 }];
            return true;
        },
        fight: m => pair(m, false),
        pillow: m => pair(m, true),
        tower: m => tower(m)
    })
    function kiteBusy() { return mochis.some(o => o.act === "kite"); }

    function pair(m, pillow) {
        const p = m.plat;
        const others = mochis.filter(o => o !== m && free(o) && o.plat === p);
        if (!others.length) return false;
        const o = others[Math.floor(Math.random() * others.length)];
        const gap = pillow ? 170 + (m.size + o.size) / 2 : 116 + 0.85 * (m.size + o.size) / 2;
        let mid = (m.fx + (o.act === "walk" ? o.pose[0] : o.fx)) / 2;
        const lo = p.x0 + gap / 2 + 20, hi = p.x1 - gap / 2 - 20;
        if (hi < lo) return false;
        mid = clamp(mid, lo, hi);
        settle(o);
        const a = m.fx <= o.fx ? m : o, b = a === m ? o : m;
        const xa = mid - gap / 2, xb = mid + gap / 2;
        const walk = Math.max(400, Math.max(Math.abs(xa - a.fx), Math.abs(xb - b.fx)) / 120 * 1000);
        a.partner = b; b.partner = a;
        const play = pillow ? 2800 * 3 : 1800 * Math.floor(rand(3, 5));
        const act = pillow ? "pillow" : "bump";
        a.queue = [{ act: "walk", x1: xa, y1: p.y, dur: walk }, { act: act, x0: xa, y0: p.y, dur: play, facing: 1, leader: true }];
        b.queue = [{ act: "walk", x1: xb, y1: p.y, dur: walk }, { act: act, x0: xb, y0: p.y, dur: play, facing: -1 }];
        if (pillow) {
            a.queue.push({ act: "giggle", dur: 1600 }); b.queue.push({ act: "giggle", dur: 1600 });
        } else {
            const loser = Math.random() < 0.5 ? a : b, winner = loser === a ? b : a;
            const dir = loser === a ? -1 : 1;
            const rx = clamp(loser === a ? xa - 220 : xb + 220, p.x0 + loser.size * 0.3, p.x1 - loser.size * 0.3);
            loser.queue.push({ act: "roll", x0: loser === a ? xa : xb, x1: rx, y1: p.y, dur: 1100, facing: dir });
            loser.queue.push({ act: "giggle", dur: 1800 });
            winner.queue.push({ act: "hop", dur: 1100 });
            winner.queue.push({ act: "sit", dur: 1800 });
        }
        next(a); next(b);
        return true;
    }
    function tower(base) {
        const p = base.plat;
        if (!p.ground || mochis.some(o => o.act === "towerBase")) return false;
        const others = mochis.filter(o => o !== base && free(o) && o.size <= base.size * 1.05 && Math.abs(o.fx - base.fx) < 900)
            .sort((u, v) => v.size - u.size).slice(0, 2);
        if (others.length < 2) return false;
        const [a, c] = others;
        const bx = clamp(base.fx, base.size, width - base.size), by = p.y;
        if (by - 0.66 * (base.h + a.h) - c.h < 0) return false;
        settle(a); settle(c);
        const t0 = clock, oa = 0.66 * base.h, oc = oa + 0.66 * a.h;
        base.queue = [];
        base.partner = a; a.partner = base; c.partner = base;
        begin(base, { act: "towerBase", x0: bx, y0: by, dur: 7100, extra: t0 });
        base.queue = [{ act: "sit", dur: 1800 }];
        const off = (o, dx) => () => ({ act: "jump", x0: o.pose[0], y0: o.pose[1], x1: clamp(bx + dx, o.size, width - o.size), y1: by,
                                         arcH: 70, dur: 700, lands: true, plat: p });
        a.queue = [{ act: "jump", x1: bx, y1: by - oa, arcH: 80 + oa, dur: 900, plat: p, fx: bx, fy: by - oa },
                   { act: "stack", stackOn: base, stackOff: oa, dur: 6200, extra: t0, fx: bx, fy: by - oa },
                   off(a, -190), { act: "giggle", dur: 1200 }];
        c.queue = [{ act: "look", dur: 1000 },
                   { act: "jump", x1: bx, y1: by - oc, arcH: 80 + oc, dur: 900, plat: p },
                   { act: "stack", stackOn: base, stackOff: oc, dur: 5200, extra: t0, fx: bx, fy: by - oc },
                   off(c, 190), { act: "giggle", dur: 1200 }];
        next(a); next(c);
        return true;
    }
    function towerAngle(t0) {
        const amp = 3 * clamp((clock - t0 - 1900) / 600, 0, 1);
        return amp * Math.sin(2 * Math.PI * clock / 2000);
    }

    function choose(m) {
        const p = m.plat, g = p.ground;
        const w = {
            wander: 22, look: 10, sit: 8, nap: night ? 12 : 6, jump: g ? 30 : 14,
            fight: night ? 3 : 8, pillow: night ? 9 : 0, chase: night ? 1 : 4, push: 6, swing: 5,
            tower: g ? 3 : 0, kite: g && !night ? 5 : 0, peek: 4, slide: g ? 0 : 6,
            stargaze: night ? (g ? 5 : 14) : 0, puddle: raining && g ? 14 : 0
        };
        if (w[m.last]) w[m.last] *= 0.25;
        for (let tries = 0; tries < 6; tries++) {
            let sum = 0;
            for (const k in w) sum += w[k];
            let r = Math.random() * sum, pick = "look";
            for (const k in w) { r -= w[k]; if (r <= 0) { pick = k; break; } }
            if (builders[pick](m)) { m.last = pick; return; }
            w[pick] = 0;
        }
        builders.look(m);
    }

    function floatStep(m) { // glide somewhere new, or hover a moment
        if (Math.random() < 0.3) return { act: "float", x1: m.fx, y1: m.fy, dur: rand(1500, 3500) };
        const x = rand(m.size, width - m.size), y = rand(m.h + 60, height - 40);
        return { act: "float", x1: x, y1: y, dur: Math.max(1500, Math.hypot(x - m.fx, y - m.fy) / 70 * 1000) };
    }
    function platWeight(q) { return q.ground ? 0.5 : q.cloud ? 1.6 : 1.2 + (q.x1 - q.x0) / 2500; }
    function dropStep(m) {
        if (m.floaty) {
            const x = rand(m.size, width - m.size);
            return { act: "float", x0: x, y0: -m.h, x1: x, y1: rand(m.h + 80, height * 0.7), dur: 1600 };
        }
        const opts = plats.filter(q => roomy(q, m));
        let sum = 0;
        for (const q of opts) sum += platWeight(q);
        let r = Math.random() * sum, q = plats[0];
        for (const o of opts) { r -= platWeight(o); if (r <= 0) { q = o; break; } }
        const x = rand(q.x0 + m.size * 0.4, q.x1 - m.size * 0.4);
        return { act: "drop", x0: x, y0: -m.h * 0.2, x1: x, y1: q.y, dur: 380 + Math.sqrt(q.y) * 14, lands: true, plat: q };
    }

    function tick() {
        const c = clock;
        for (const m of mochis) {
            if (c < m.t0 + m.dur) continue;
            if (m.landing) { m.landedAt = c; m.landing = false; }
            next(m);
        }
        if (c > nextRare) rare();
    }
    Timer {
        interval: 100
        repeat: true
        running: stage.booted && !MochiSaverState.leaving
        onTriggered: {
            try { stage.tick(); }
            catch (e) { MochiSaverState.fail(`planner: ${e} ${e.stack ?? ""}`); }
        }
    }

    // ---- entrance (tint 0.4s, then one by one from the top over ~3s) and exit ----
    // The layer gets its size from the compositor a moment after it's created: boot then.
    property bool booted: false
    function boot() {
        if (booted || width <= 0 || height <= 0) return;
        booted = true;
        try {
            readMap();
            count = crowdSize();
            const list = [];
            for (let i = 0; i < crowd.count; i++) list.push(crowd.itemAt(i));
            if (list.some(m => !m)) throw new Error("crowd not built");
            mochis = list;
            const n = list.length;
            list.forEach((m, i) => {
                begin(m, { act: "hidden", x0: -500, y0: -1000, dur: 400 + i * 2600 / n });
                m.queue = [() => dropStep(m)];
            });
        } catch (e) { MochiSaverState.fail(`start: ${e}`); }
    }
    Component.onCompleted: boot()
    onWidthChanged: { boot(); mapTimer.restart(); }
    onHeightChanged: { boot(); mapTimer.restart(); }
    function scatter() {
        for (const m of mochis) {
            m.queue = []; m.partner = null;
            const x = m.pose[0], y = m.pose[1];
            begin(m, { act: "scatter", x0: x, y0: y, x1: x < width / 2 ? -m.size * 1.4 : width + m.size * 1.4,
                       y1: y - rand(30, 160), dur: 400, facing: x < width / 2 ? -1 : 1 });
        }
    }
    Connections {
        target: MochiSaverState
        function onLeavingChanged() { if (MochiSaverState.leaving) stage.scatter(); }
    }

    // ---- rare moments: a trip, a sneeze, everyone watching a butterfly ----
    property real nextRare: rand(70000, 140000)
    property real gazeUntil: -1
    property real gazeT0: 0
    readonly property bool gazing: clock < gazeUntil
    readonly property real gazeX: gazing ? -60 + (width + 120) * ((clock - gazeT0) / 5000) : 0
    readonly property real gazeY: gazing ? height * 0.18 + 40 * Math.sin((clock - gazeT0) / 400) : 0
    function gazeTarget(m) {
        if (!gazing || !["look", "sit", "walk", "kite", "stargaze", "nap", "float"].includes(m.act) || m.partner) return "";
        const dx = (gazeX - m.cx) * m.facing;
        return (m.cy - gazeY > Math.abs(gazeX - m.cx) * 1.2) ? "up" : dx >= 0 ? "lookR" : "lookL";
    }
    function rare() {
        nextRare = clock + rand(110000, 220000);
        const kind = ["trip", "sneeze", "gaze"][Math.floor(Math.random() * 3)];
        if (kind === "gaze") { gazeT0 = clock; gazeUntil = clock + 5000; return; }
        const want = kind === "trip" ? ["walk"] : ["look", "sit"];
        const c = mochis.filter(o => want.includes(o.act) && !o.partner && o.queue.length === 0);
        if (!c.length) { gazeT0 = clock; gazeUntil = clock + 5000; return; }
        const m = c[Math.floor(Math.random() * c.length)];
        settle(m);
        begin(m, { act: kind, dur: kind === "trip" ? 1700 : 1600 });
    }

    // ---- layers: tint, then night sky and rain behind / in front of the crowd ----
    Rectangle {
        id: tint
        anchors.fill: parent
        z: 0
        color: Mochi.dough
        readonly property real target: ({ light: 0.35, medium: 0.5, strong: 0.8, hide: 1.0 })[MochiConfig.saverTint] ?? 0.5
        property bool shown: false                       // fades in over 0.4s once mapped
        property bool out: false                         // fades out 0.3s, after the 0.4s scatter
        Component.onCompleted: shown = true
        Timer { running: MochiSaverState.leaving; interval: 400; onTriggered: tint.out = true }
        opacity: shown && !out ? target : 0
        Behavior on opacity { NumberAnimation { duration: tint.out ? 300 : 400; easing.type: Easing.OutQuad } }
    }

    Loader { // stars while someone is stargazing, now and then a shooting star
        z: 5
        anchors.fill: parent
        active: stage.night && stage.mochis.some(o => o.act === "stargaze")
        sourceComponent: Item {
            Repeater {
                model: 7
                delegate: Image {
                    required property int index
                    source: MochiSaverArt.star
                    width: 22; height: 22
                    x: stage.width * (0.08 + index * 0.13 + (index % 2) * 0.03)
                    y: 40 + ((index * 53) % 170)
                    opacity: 0.55 + 0.45 * Math.sin(stage.clock / 700 + index * 1.7)
                }
            }
            Rectangle {
                readonly property real p: (stage.clock % 9000) / 9000
                visible: p < 0.12
                width: 70; height: 3; radius: 2
                color: MochiSaverArt.ink
                rotation: -25
                x: stage.width * 0.75 - 2400 * p
                y: 70 + 1100 * p
                opacity: 1 - p / 0.12
            }
        }
    }
    Loader { // light rain over the screen
        z: 50
        anchors.fill: parent
        active: stage.raining
        sourceComponent: Item {
            Repeater {
                model: 28
                delegate: Image {
                    required property int index
                    readonly property real sp: 0.55 + ((index * 7) % 5) * 0.06     // px per ms
                    source: MochiSaverArt.drop
                    width: 6; height: 15
                    x: ((index * 97 + 31) % 100) / 100 * stage.width
                    y: ((stage.clock * sp + index * 211) % (stage.height + 60)) - 40
                    opacity: 0.8
                }
            }
        }
    }
    Image { // rare moment: the butterfly everyone watches
        z: 60
        visible: stage.gazing
        source: MochiSaverArt.butterfly
        width: 34; height: 28
        x: stage.gazeX - 17
        y: stage.gazeY - 14
        transform: Scale { origin.x: 17; xScale: 0.55 + 0.45 * Math.abs(Math.sin(2 * Math.PI * stage.clock / 260)) }
    }

    // ---- clock pill: a different corner every minute ----
    Rectangle {
        id: pill
        z: 70
        visible: MochiConfig.saverClock
        property int corner: Math.floor(Math.random() * 4)
        property string time: ""
        function refresh() {
            const d = new Date();
            const h = d.getHours() % 12 || 12, mm = String(d.getMinutes()).padStart(2, "0");
            time = `${h}:${mm} ${d.getHours() < 12 ? "am" : "pm"}`;
        }
        Timer {
            interval: 1000; repeat: true; running: pill.visible
            property int lastMin: -1
            onTriggered: {
                const m = new Date().getMinutes();
                if (lastMin >= 0 && m !== lastMin) pill.corner = (pill.corner + 1 + Math.floor(Math.random() * 3)) % 4;
                lastMin = m;
                pill.refresh();
            }
        }
        Component.onCompleted: refresh()
        width: label.implicitWidth + 32
        height: 40
        radius: 20
        color: Mochi.butter
        border.color: Mochi.ink
        border.width: 3
        x: corner % 2 ? stage.width - width - 28 : 28
        y: corner < 2 ? 24 : stage.height - height - 28
        opacity: MochiSaverState.leaving ? 0 : 1
        Text {
            id: label
            anchors.centerIn: parent
            text: pill.time
            color: Mochi.ink
            font.family: Mochi.font
            font.weight: Font.DemiBold
            font.pixelSize: 18
        }
    }
    Rectangle { // hint, the first three runs only (10s)
        z: 70
        visible: MochiSaverState.showHint && stage.clock < 10000 && !MochiSaverState.leaving
        anchors.horizontalCenter: parent.horizontalCenter
        y: stage.height * 0.42
        width: hint.implicitWidth + 36
        height: 40
        radius: 20
        color: Mochi.ink
        opacity: Math.min(1, stage.clock / 600) * Math.min(1, (10000 - stage.clock) / 600)
        Text {
            id: hint
            anchors.centerIn: parent
            text: "move the mouse to come back"
            color: Mochi.paper
            font.family: Mochi.font
            font.weight: Font.Medium
            font.pixelSize: 16
        }
    }
}
