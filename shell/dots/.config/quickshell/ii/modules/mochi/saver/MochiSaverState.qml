pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.modules.mochi

// MOCHI-SAVER controller: when to start and stop the screensaver. Tiny at rest (an idle
// monitor, an IPC handler and a few bindings); the layer itself lives in MochiSaver's
// LazyLoader and only exists while `running`.
//
// Start: Quickshell's own ext-idle-notify monitor (end-4's hypridle is untouched). It must
// come before hypridle's first timeout (lock at 300s here), so when that timeout is at or
// under saver.startAfterSec the saver starts at 60% of it.
// Stop: any input on the layer, Esc, `qs ipc -c ii call mochiSaver stop`, lock, screen off,
// fullscreen / recording / screen share appearing (any power mode, battery or not),
// or an error (unloads at once).
Singleton {
    id: root

    property bool running: false      // the LazyLoader's `active`
    property bool leaving: false      // scatter + fade-out playing (0.7s), then unload
    property string reason: ""        // "idle" | "preview"
    property string lastStop: ""
    property real startedAt: 0
    property bool spent: false        // stopped on battery: wait for activity before the next run
    property int runs: 0              // ever, for the first-three-runs hint
    property var history: []          // last 10 runs, for `status` (this shell session only)
    function note(text) {
        const d = new Date();
        history = [...history.slice(-9), `${d.toTimeString().slice(0, 8)} ${text}`];
    }
    readonly property bool showHint: runs <= 3

    // ---- hypridle's first timeout (read only) ----
    property int firstIdleTimeout: 0
    FileView {
        path: `${Quickshell.env("HOME")}/.config/hypr/hypridle.conf`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const re = /^\s*timeout\s*=\s*(\d+)/gm, t = [];
            let m;
            while ((m = re.exec(text())) !== null) if (parseInt(m[1]) > 0) t.push(parseInt(m[1]));
            root.firstIdleTimeout = t.length ? Math.min(...t) : 0;
        }
        onLoadFailed: root.firstIdleTimeout = 0
    }
    readonly property int startAfter: {
        const s = MochiConfig.saverStartAfterSec;
        if (firstIdleTimeout > 0 && firstIdleTimeout <= s) return Math.max(10, Math.round(firstIdleTimeout * 0.6));
        return s;
    }

    // A live timeout change doesn't re-arm an existing ext-idle-notify listener, so switch the
    // monitor off and on again whenever the start time changes.
    property bool monitorOn: true
    onStartAfterChanged: { monitorOn = false; Qt.callLater(() => { root.monitorOn = true; }); }
    IdleMonitor {
        id: idle
        enabled: MochiConfig.saverEnable && root.monitorOn
        timeout: root.startAfter
        respectInhibitors: true       // video, calls: no saver
        onIsIdleChanged: {
            if (isIdle) {
                if (!root.spent) root.start("idle");
            } else {
                root.spent = false;
                if (root.running) root.stop("activity");
            }
        }
    }

    // ---- reasons not to run ----
    // Hyprland's "screencast" event also fires for one-shot captures (grim, screenshots), so it
    // only counts as a screen share once the capture has been open for 2s.
    property bool screencast: false
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "screencast") return;
            if (event.data.split(",")[0] === "1") shareTimer.restart();
            else { shareTimer.stop(); root.screencast = false; }
        }
    }
    Timer { id: shareTimer; interval: 2000; onTriggered: root.screencast = true }
    readonly property bool inhibited: { // an idle inhibitor on a visible workspace (preview path; idle path respects them itself)
        const visible = HyprlandData.monitors.map(m => m.activeWorkspace?.id);
        return HyprlandData.windowList.some(w => w.inhibitingIdle && visible.includes(w.workspace?.id));
    }
    readonly property string blocker: MochiConfig.locked ? "locked"
        : MochiConfig.fullscreen ? "fullscreen window"
        : screencast ? "screen share"
        : MochiIslandState.recording ? "screen recording"
        : ""
    onBlockerChanged: if (blocker && running) stop(blocker)

    function start(why: string): string {
        if (!MochiConfig.saverEnable) return "off (saver.enable is false)";
        if (running) return leaving ? "stopping" : "already running";
        if (blocker) return `not started: ${blocker}`;
        // idle inhibitors (video, calls, busy apps) only hold back the automatic start
        // (IdleMonitor.respectInhibitors); a preview you asked for always runs
        reason = why;
        leaving = false;
        startedAt = Date.now();
        runs++;
        note(`start (${why})`);
        stateFile.setText(JSON.stringify({ runs: runs }));
        running = true;
        return "started";
    }
    function stop(why: string): string {
        if (!running) return "not running";
        if (leaving) return "stopping";
        lastStop = why;
        note(`stop (${why}) after ${Math.round((Date.now() - startedAt) / 1000)}s`);
        leaving = true;                // the layer scatters the mochis and fades the tint
        unload.restart();
        return "stopping";
    }
    function fail(msg: string) {      // anything wrong inside: unload right away
        console.warn(`[MochiSaver] ${msg}; unloading`);
        lastStop = `error: ${msg}`;
        note(lastStop);
        unload.stop();
        running = false;
        leaving = false;
    }
    Timer { // 0.4s scatter + 0.3s fade, then unload (runs even if the layer is broken)
        id: unload
        interval: 760
        onTriggered: { root.running = false; root.leaving = false; }
    }

    // ---- on battery: one minute, then let the normal idle flow continue ----
    readonly property bool onBattery: Battery.available && !Battery.isPluggedIn
    // (switched off at Priyansh's request: the saver runs in every power mode, on battery too,
    //  until the lock screen; kept as a flag in case it's wanted back)
    readonly property bool batteryLimit: false
    Timer {
        running: root.batteryLimit && root.running && !root.leaving && root.onBattery
        interval: 60000
        onTriggered: { root.spent = root.reason === "idle"; root.stop("battery: 1 minute"); }
    }

    // ---- screen off (DPMS): poll only while running ----
    Process {
        id: dpms
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    if (JSON.parse(text).some(m => m.dpmsStatus === false)) root.stop("screen off");
                } catch (e) {}
            }
        }
    }
    Timer {
        running: root.running && !root.leaving
        interval: 5000
        repeat: true
        onTriggered: dpms.running = true
    }

    // ---- run counter (hint shows the first three times) ----
    FileView {
        id: stateFile
        path: `${Quickshell.env("HOME")}/.local/state/mochi/saver.json`
        printErrors: false
        atomicWrites: true
        onLoaded: { try { root.runs = JSON.parse(text()).runs ?? 0; } catch (e) { root.runs = 0; } }
    }
    Process { running: true; command: ["mkdir", "-p", `${Quickshell.env("HOME")}/.local/state/mochi`] }

    signal ringRequested()
    function toggle(): string { return running && !leaving ? stop("toggle") : start("preview"); }

    IpcHandler {
        target: "mochiSaver"
        function start(): string { return root.start("preview"); }
        function stop(): string { return root.stop("ipc"); }
        function toggle(): string { return root.toggle(); }
        function ring(): string { if (!root.running) return "not running"; root.ringRequested(); return "ring"; }
        function status(): string {
            return JSON.stringify({
                running: root.running, leaving: root.leaving, reason: root.reason, lastStop: root.lastStop,
                blocker: root.blocker, inhibited: root.inhibited, startAfterSec: root.startAfter,
                firstIdleTimeout: root.firstIdleTimeout, idle: idle.isIdle, onBattery: root.onBattery, runs: root.runs, history: root.history
            });
        }
    }
    GlobalShortcut {
        name: "mochiSaverToggle"
        description: "Mochi screensaver preview (Super+Ctrl+M)"
        onPressed: root.toggle()
    }
}
