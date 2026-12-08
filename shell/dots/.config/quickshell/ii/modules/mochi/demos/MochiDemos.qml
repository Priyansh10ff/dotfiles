pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// MOCHI-OS-4 demos (#1 QR that reads you, #3 photo tells on you, #4-D what your phone shouts,
// #5-D traffic on a globe). Each helper runs only while its demo is open in the dashboard's
// "demos" tab (the view sets `open`); closing the view stops it. Nothing here writes data
// except which consent notes were already shown (~/.local/state/mochi/demos.json).
Singleton {
    id: root
    property string open: ""                 // "", "qr", "photo", "shouts", "globe": the demo on screen
    property bool viewShown: false           // the demos view is visible (dashboard or settings)
    readonly property string live: viewShown ? open : ""

    readonly property var info: ({
        qr: { title: "the qr that reads you", line: "one scan tells any website a lot", on: MochiConfig.demoQr, key: "demos.qr" },
        photo: { title: "the photo tells on you", line: "every photo carries where it was taken", on: MochiConfig.demoPhoto, key: "demos.photo" },
        shouts: { title: "what your phone shouts", line: "phones call out the wi-fi they remember", on: MochiConfig.demoShouts, key: "demos.shouts" },
        globe: { title: "your traffic on a globe", line: "every server an app talks to", on: MochiConfig.demoGlobe, key: "demos.globe" }
    })
    readonly property var consentLine: ({
        qr: "for showing people: they choose to scan. it only shows what any website already sees, and stores nothing.",
        photo: "use it on your own photos, or on a file someone handed you. nothing leaves the laptop.",
        shouts: "point this at your own phone, or a friend's who is watching and agreed. never at strangers.",
        globe: "your own apps' connections, from x-ray. nothing is logged beyond x-ray's seen-list."
    })

    function setOn(name, v) { Quickshell.execDetached(["mochi-config", "set", info[name].key, v ? "true" : "false"]); if (!v && open === name) open = ""; }

    // ---- consent notes: shown once per demo ----------------------------------------------
    property var seen: ({})
    function consentNeeded(name) { return !seen[name]; }
    function agree(name) {
        const s = Object.assign({}, seen); s[name] = true; seen = s;
        stateFile.setText(JSON.stringify({ consent: s }));
    }
    FileView {
        id: stateFile
        path: `${Quickshell.env("HOME")}/.local/state/mochi/demos.json`
        printErrors: false
        onLoaded: { try { root.seen = JSON.parse(text()).consent ?? {}; } catch (e) { root.seen = {}; } }
    }

    // ---- #1 QR that reads you --------------------------------------------------------------
    property string qrUrl: ""
    property string qrSvg: ""
    property string qrError: ""
    property var visits: []                  // newest first, in memory only; dropped on close
    Process {
        id: qrProc
        running: root.live === "qr" && MochiConfig.demoQr && !root.consentNeeded("qr")
        command: ["mochi-qrreads"]
        stdinEnabled: true                   // the helper stops when this pipe closes
        onRunningChanged: if (!running) { root.qrUrl = ""; root.qrSvg = ""; root.visits = []; }
        stdout: SplitParser {
            onRead: line => {
                let m; try { m = JSON.parse(line); } catch (e) { return; }
                if (m.url) { root.qrUrl = m.url; root.qrSvg = m.svg; root.qrError = ""; }
                else if (m.error) root.qrError = m.error;
                else if (m.visit) root.visits = [m.visit].concat(root.visits).slice(0, 4);
                else if (m.bye) root.visits = root.visits.filter(v => v.id !== m.bye);
            }
        }
    }

    // ---- #3 photo tells on you ---------------------------------------------------------------
    property string photoPath: ""
    property var photo: null
    property string cleanResult: ""
    function readPhoto(path) {
        path = String(path).replace(/^file:\/\//, "");
        try { path = decodeURIComponent(path); } catch (e) {}
        photoPath = path; photo = null; cleanResult = "";
        photoProc.command = ["mochi-photo", "read", path]; photoProc.running = true;
    }
    function cleanCopy() {
        if (!photoPath) return;
        cleanResult = "cleaning…";
        cleanProc.command = ["mochi-photo", "clean", photoPath]; cleanProc.running = true;
    }
    Process {
        id: photoProc
        stdout: StdioCollector { onStreamFinished: { try { root.photo = JSON.parse(text); } catch (e) { root.photo = { ok: false, why: "mochi couldn't read it" }; } } }
    }
    Process {
        id: cleanProc
        stdout: StdioCollector {
            onStreamFinished: {
                let m = {}; try { m = JSON.parse(text); } catch (e) {}
                root.cleanResult = m.ok ? "saved " + m.path.split("/").pop() + " next to it" : (m.why ?? "couldn't clean it");
            }
        }
    }

    // ---- #4-D what your phone shouts -------------------------------------------------------
    property var shouts: null
    Process {
        id: shoutsProc
        running: root.live === "shouts" && MochiConfig.demoShouts && !root.consentNeeded("shouts")
        command: ["mochi-shouts"]
        stdinEnabled: true
        onRunningChanged: if (!running) root.shouts = null;
        stdout: SplitParser { onRead: line => { try { root.shouts = JSON.parse(line); } catch (e) {} } }
    }

    // ---- #5-D traffic on a globe -------------------------------------------------------------
    property var home: ({ lat: 20, lon: 78, cc: "" })
    property var xray: ({ windows: {}, dests: [] })
    property string globeApp: ""             // "" = every app
    readonly property var apps: {
        const seen = {};
        for (const d of (xray.dests ?? [])) seen[d.app] = (seen[d.app] ?? 0) + 1;
        return Object.keys(seen).sort((a, b) => seen[b] - seen[a]);
    }
    readonly property var globeDests: (xray.dests ?? []).filter(d => !globeApp || d.app === globeApp)
    Process {
        id: globeProc
        running: root.live === "globe" && MochiConfig.demoGlobe && !root.consentNeeded("globe")
        command: ["mochi-globe"]
        onRunningChanged: if (!running) root.xray = { windows: {}, dests: [] };
        stdout: SplitParser {
            onRead: line => {
                let m; try { m = JSON.parse(line); } catch (e) { return; }
                if (m.home) root.home = m.home; else root.xray = m;
            }
        }
    }

    // the world map (Natural Earth, public domain), loaded once on first use
    property var world: []
    FileView {
        path: `${Quickshell.env("HOME")}/.local/share/mochi/geo-data/world.json`
        blockLoading: false
        printErrors: false
        onLoaded: { try { root.world = JSON.parse(text()).countries ?? []; } catch (e) { root.world = []; } }
    }
    function centroid(cc) {
        const c = world.find(x => x.iso === cc);
        return c ? { lon: c.at[0], lat: c.at[1] } : null;
    }
}
