pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// GitHub contributions for the desktop card (N04). No token, no API: the public
// contributions page, the same one github.com draws its heatmap from.
// Cached in ~/.cache/mochi/github.json so the card shows at once on start and offline.
// Refreshes every 30 min, and when the network comes back; after a failed fetch it
// retries every 2 min and keeps the last data.
Singleton {
    id: root

    readonly property string user: "priyansh10ff"
    readonly property string url: `https://github.com/users/${user}/contributions`
    readonly property string profileUrl: `https://github.com/${user}`
    readonly property string cachePath: `${Quickshell.env("HOME")}/.cache/mochi/github.json`

    property var days: []        // [{ d: "YYYY-MM-DD", l: 0..4, c: count }], oldest first
    property int total: 0        // "N contributions in the last year"
    property real fetchedAt: 0   // ms since epoch of the data shown
    property bool lastFetchFailed: false
    readonly property bool ready: days.length > 0

    // consecutive days with contributions, ending today or yesterday
    readonly property int streak: {
        if (days.length === 0) return 0;
        const today = isoDate(new Date());
        let i = days.length - 1;
        while (i >= 0 && days[i].d > today) i--;          // just in case of a timezone edge
        if (i >= 0 && days[i].d === today && days[i].l === 0) i--; // today not started yet
        let n = 0;
        for (; i >= 0 && days[i].l > 0; i--) n++;
        return n;
    }

    function isoDate(d) {
        return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
    }

    function parse(html) {
        const counts = {};
        // <tool-tip for="contribution-day-component-0-3" ...>4 contributions on March 1st.</tool-tip>
        const tipRe = /<tool-tip[^>]*\bfor="([^"]+)"[^>]*>([^<]*)<\/tool-tip>/g;
        let m;
        while ((m = tipRe.exec(html)) !== null) {
            const n = m[2].match(/^\s*(\d[\d,]*)\s+contribution/);
            counts[m[1]] = n ? parseInt(n[1].replace(/,/g, "")) : 0;
        }
        const out = [];
        const tdRe = /<td\b[^>]*\bdata-date="(\d{4}-\d{2}-\d{2})"[^>]*>/g;
        while ((m = tdRe.exec(html)) !== null) {
            const tag = m[0];
            const level = tag.match(/\bdata-level="(\d)"/);
            const id = tag.match(/\bid="([^"]+)"/);
            out.push({ d: m[1], l: level ? parseInt(level[1]) : 0, c: id && counts[id[1]] !== undefined ? counts[id[1]] : -1 });
        }
        out.sort((a, b) => a.d < b.d ? -1 : a.d > b.d ? 1 : 0);
        const t = html.match(/([\d,]+)\s+contributions?\s+in the last year/);
        return { days: out, total: t ? parseInt(t[1].replace(/,/g, "")) : out.reduce((s, x) => s + Math.max(0, x.c), 0) };
    }

    function refresh() {
        if (!fetchProc.running) fetchProc.running = true;
    }

    Process {
        id: fetchProc
        // mkdir: FileView.setText doesn't create the cache folder
        command: ["sh", "-c", 'mkdir -p "$(dirname "$1")" && exec curl -fsSL --max-time 25 -A "Mozilla/5.0 (mochi desktop)" "$2"',
            "sh", root.cachePath, root.url]
        stdout: StdioCollector {
            id: out
            onStreamFinished: {
                const r = root.parse(out.text);
                if (r.days.length < 300) { // not the page we expect (or an error page)
                    root.lastFetchFailed = true;
                    if (out.text.length > 0) console.warn(`[MochiGithub] unexpected page (${r.days.length} days)`);
                    return;
                }
                root.days = r.days;
                root.total = r.total;
                root.fetchedAt = Date.now();
                root.lastFetchFailed = false;
                cacheWriter.setText(JSON.stringify({ fetchedAt: root.fetchedAt, total: root.total, days: root.days }));
            }
        }
        onExited: (code, status) => { if (code !== 0) root.lastFetchFailed = true; }
    }

    // separate writer: a write on the reading FileView can cancel its startup read
    FileView { id: cacheWriter; path: root.cachePath; printErrors: false }
    FileView {
        id: cacheFile
        path: root.cachePath
        printErrors: false
        onLoaded: {
            try {
                const c = JSON.parse(cacheFile.text());
                if (root.fetchedAt === 0 && Array.isArray(c.days)) { // a fresh fetch may have won the race
                    root.days = c.days;
                    root.total = c.total ?? 0;
                    root.fetchedAt = c.fetchedAt ?? 0;
                }
            } catch (e) {
                console.warn("[MochiGithub] bad cache, ignoring");
            }
        }
    }

    Timer { // every 30 min, or every 2 min while the last fetch failed
        interval: root.lastFetchFailed ? 2 * 60 * 1000 : 30 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    readonly property bool online: Network.ethernet || Network.wifiStatus === "connected"
    onOnlineChanged: if (online) refreshSoon.restart()
    Timer { id: refreshSoon; interval: 5000; onTriggered: root.refresh() } // let DNS settle

    IpcHandler {
        target: "mochiGithub"
        function refresh(): void { root.refresh() }
        function status(): string {
            return `${root.days.length} days · ${root.total} in the last year · streak ${root.streak} · fetched ${new Date(root.fetchedAt).toISOString()} · failed ${root.lastFetchFailed}`;
        }
    }
}
