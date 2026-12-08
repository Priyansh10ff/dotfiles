import QtQuick
import qs.modules.mochi

// 60 s line graph on paper: ink line, accent fill under it. values: newest last.
Canvas {
    id: g
    property var values: []
    property real max: 100          // 0 = auto
    property int slots: 40
    property color fill: Mochi.accent
    onValuesChanged: requestPaint()
    onPaint: {
        const c = getContext("2d");
        c.reset();
        const w = width, h = height, n = values.length;
        c.strokeStyle = Mochi.line; c.lineWidth = 1.5;
        for (let i = 1; i < 4; i++) { c.beginPath(); c.moveTo(0, h * i / 4); c.lineTo(w, h * i / 4); c.stroke(); }
        if (n < 2) return;
        const top = max > 0 ? max : Math.max(1, ...values) * 1.2;
        const step = w / (slots - 1);
        const x0 = w - (n - 1) * step;
        c.beginPath();
        c.moveTo(x0, h);
        for (let i = 0; i < n; i++) c.lineTo(x0 + i * step, h - Math.min(1, values[i] / top) * (h - 4));
        c.lineTo(w, h); c.closePath();
        c.fillStyle = g.fill; c.globalAlpha = 0.55; c.fill(); c.globalAlpha = 1;
        c.beginPath();
        for (let i = 0; i < n; i++) { const x = x0 + i * step, y = h - Math.min(1, values[i] / top) * (h - 4); i ? c.lineTo(x, y) : c.moveTo(x, y); }
        c.strokeStyle = Mochi.ink; c.lineWidth = 3; c.lineJoin = "round"; c.stroke();
    }
}
