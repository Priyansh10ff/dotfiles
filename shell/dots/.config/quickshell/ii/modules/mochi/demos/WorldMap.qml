import QtQuick
import qs.modules.mochi
import qs.modules.mochi.demos

// The demos' world: a flat map with a pin (photo demo) or a globe with wires (traffic demo).
// Natural Earth 1:110m countries (public domain), drawn on a Canvas. It animates only while
// `running` and visible (wires' little mochis, a slow drift; drag to turn the globe).
Canvas {
    id: map
    property string mode: "globe"            // "globe" | "flat"
    property var pins: []                    // flat: [{lon, lat}]
    property var home: ({ lon: 78, lat: 20 })
    property var wires: []                   // globe: [{lon, lat, accent, active}]
    property bool running: false
    property real lon0: home.lon - 25
    property real lat0: 18
    property real phase: 0
    property bool dragged: false
    readonly property real r: Math.min(width, height) / 2 - 10
    renderStrategy: Canvas.Cooperative

    onWiresChanged: requestPaint()
    onPinsChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Connections { target: MochiDemos; function onWorldChanged() { map.requestPaint(); } }

    Timer {
        interval: 66
        repeat: true
        running: map.running && map.visible && map.mode === "globe"
        onTriggered: {
            map.phase = (map.phase + 0.012) % 1;
            if (!map.dragged) map.lon0 += 0.25;
            map.requestPaint();
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: map.mode === "globe"
        property real px: 0; property real py: 0
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: e => { px = e.x; py = e.y; map.dragged = true; }
        onPositionChanged: e => {
            map.lon0 -= (e.x - px) * 0.4;
            map.lat0 = Math.max(-60, Math.min(60, map.lat0 + (e.y - py) * 0.4));
            px = e.x; py = e.y; map.requestPaint();
        }
    }

    function rad(d) { return d * Math.PI / 180; }
    // orthographic: [x, y, z] with z > 0 facing us; lift > 1 raises the point above the ground
    function ortho(lon, lat, lift) {
        const l = rad(lon - lon0), p = rad(lat), p0 = rad(lat0), k = (lift ?? 1) * r;
        return [width / 2 + k * Math.cos(p) * Math.sin(l),
                height / 2 - k * (Math.cos(p0) * Math.sin(p) - Math.sin(p0) * Math.cos(p) * Math.cos(l)),
                Math.sin(p0) * Math.sin(p) + Math.cos(p0) * Math.cos(p) * Math.cos(l)];
    }
    function flat(lon, lat) {
        const w = Math.min(width, height * 2), h = w / 2, ox = (width - w) / 2, oy = (height - h) / 2;
        return [ox + (lon + 180) / 360 * w, oy + (90 - lat) / 180 * h];
    }
    // points along the great circle from a to b
    function arc(a, b, n) {
        const v = (lon, lat) => [Math.cos(rad(lat)) * Math.cos(rad(lon)), Math.cos(rad(lat)) * Math.sin(rad(lon)), Math.sin(rad(lat))];
        const A = v(a.lon, a.lat), B = v(b.lon, b.lat);
        const dot = Math.max(-1, Math.min(1, A[0] * B[0] + A[1] * B[1] + A[2] * B[2]));
        const w = Math.acos(dot), out = [];
        for (let i = 0; i <= n; i++) {
            const t = i / n;
            let s1 = 1 - t, s2 = t;
            if (w > 1e-4) { s1 = Math.sin((1 - t) * w) / Math.sin(w); s2 = Math.sin(t * w) / Math.sin(w); }
            const x = s1 * A[0] + s2 * B[0], y = s1 * A[1] + s2 * B[1], z = s1 * A[2] + s2 * B[2];
            out.push({ lon: Math.atan2(y, x) * 180 / Math.PI, lat: Math.atan2(z, Math.hypot(x, y)) * 180 / Math.PI,
                       lift: 1 + Math.min(0.28, 0.12 + w * 0.08) * Math.sin(Math.PI * t), t: t });
        }
        return out;
    }
    function shown(q) { return q[2] > 0 || Math.hypot(q[0] - width / 2, q[1] - height / 2) > r; }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const ink = String(Mochi.ink), soft = String(Mochi.inkSoft), land = String(Mochi.dough), sea = String(Mochi.sky);
        const accent = String(Mochi.alert);
        ctx.lineJoin = "round"; ctx.lineCap = "round";
        if (mode === "flat") {
            const tl = flat(-180, 90), br = flat(180, -90);
            ctx.fillStyle = sea; ctx.strokeStyle = ink; ctx.lineWidth = 2.5;
            ctx.beginPath(); ctx.roundedRect(tl[0], tl[1], br[0] - tl[0], br[1] - tl[1], 14, 14); ctx.fill(); ctx.stroke();
            ctx.fillStyle = land; ctx.strokeStyle = soft; ctx.lineWidth = 0.8;
            for (const c of MochiDemos.world) for (const ring of c.rings) {
                ctx.beginPath();
                ring.forEach((pt, i) => { const q = flat(pt[0], pt[1]); i ? ctx.lineTo(q[0], q[1]) : ctx.moveTo(q[0], q[1]); });
                ctx.closePath(); ctx.fill(); ctx.stroke();
            }
            for (const p of pins) {
                const q = flat(p.lon, p.lat);
                ctx.fillStyle = accent; ctx.strokeStyle = ink; ctx.lineWidth = 2.5;
                ctx.beginPath(); ctx.moveTo(q[0], q[1]);
                ctx.bezierCurveTo(q[0] - 14, q[1] - 16, q[0] - 10, q[1] - 30, q[0], q[1] - 30);
                ctx.bezierCurveTo(q[0] + 10, q[1] - 30, q[0] + 14, q[1] - 16, q[0], q[1]);
                ctx.fill(); ctx.stroke();
                ctx.fillStyle = String(Mochi.paper); ctx.beginPath(); ctx.arc(q[0], q[1] - 20, 4, 0, Math.PI * 2); ctx.fill();
            }
            return;
        }
        // globe
        const cx = width / 2, cy = height / 2;
        ctx.fillStyle = ink; ctx.beginPath(); ctx.arc(cx, cy + 6, r, 0, Math.PI * 2); ctx.fill();      // solid ink shadow
        ctx.fillStyle = sea; ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.fill();
        ctx.save(); ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.clip();
        ctx.fillStyle = land; ctx.strokeStyle = soft; ctx.lineWidth = 0.8;
        for (const c of MochiDemos.world) for (const ring of c.rings) {
            let any = false; const pts = [];
            for (const pt of ring) {
                let q = ortho(pt[0], pt[1]);
                if (q[2] > 0) any = true;
                else { const d = Math.hypot(q[0] - cx, q[1] - cy) || 1; q = [cx + (q[0] - cx) * r / d, cy + (q[1] - cy) * r / d]; }
                pts.push(q);
            }
            if (!any) continue;
            ctx.beginPath(); pts.forEach((q, i) => i ? ctx.lineTo(q[0], q[1]) : ctx.moveTo(q[0], q[1]));
            ctx.closePath(); ctx.fill(); ctx.stroke();
        }
        ctx.restore();
        ctx.strokeStyle = ink; ctx.lineWidth = 3; ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.stroke();

        // wires from home, with little mochis riding the active ones
        wires.forEach((w, wi) => {
            const pts = arc(home, w, 40);
            ctx.strokeStyle = w.accent ? accent : ink; ctx.lineWidth = w.accent ? 2.6 : 1.8;
            ctx.setLineDash(w.active ? [] : [5, 5]);
            ctx.beginPath(); let pen = false;
            for (const p of pts) {
                const q = ortho(p.lon, p.lat, p.lift);
                if (shown(q)) { pen ? ctx.lineTo(q[0], q[1]) : ctx.moveTo(q[0], q[1]); pen = true; } else pen = false;
            }
            ctx.stroke(); ctx.setLineDash([]);
            const end = ortho(w.lon, w.lat);
            if (end[2] > 0) {
                ctx.fillStyle = w.accent ? accent : String(Mochi.butter); ctx.strokeStyle = ink; ctx.lineWidth = 2;
                ctx.beginPath(); ctx.arc(end[0], end[1], 5, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
            }
            if (w.active && running) {
                const t = (phase + wi * 0.37) % 1, p = pts[Math.round(t * 40)];
                const q = ortho(p.lon, p.lat, p.lift);
                if (shown(q)) {
                    ctx.fillStyle = String(Mochi.paper); ctx.strokeStyle = ink; ctx.lineWidth = 1.8;
                    ctx.beginPath(); ctx.moveTo(q[0] - 6, q[1] + 4);
                    ctx.bezierCurveTo(q[0] - 7, q[1] - 6, q[0] + 7, q[1] - 6, q[0] + 6, q[1] + 4); ctx.closePath(); ctx.fill(); ctx.stroke();
                    ctx.fillStyle = ink; ctx.fillRect(q[0] - 2.5, q[1] - 0.5, 1.6, 1.6); ctx.fillRect(q[0] + 1, q[1] - 0.5, 1.6, 1.6);
                }
            }
        });
        const h = ortho(home.lon, home.lat);
        if (h[2] > 0) {
            ctx.fillStyle = String(Mochi.mint); ctx.strokeStyle = ink; ctx.lineWidth = 2.5;
            ctx.beginPath(); ctx.arc(h[0], h[1], 7, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
        }
    }
}
