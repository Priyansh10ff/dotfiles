pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.services
import qs.modules.mochi

// A03 dynamic island: what the top-centre tab shows. One instance for all screens.
// Priority: volume/brightness flash (1.5s) > recording > charging (4s) > download > music > rest.
Singleton {
    id: root
    readonly property bool enabled: MochiConfig.island

    // ---- volume / brightness (replaces MochiOsd's pop-up while the island is on) ----
    property string osdKind: ""            // "volume" | "brightness" | ""
    readonly property var brightnessMonitor: Brightness.getMonitorForScreen(Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null)
    readonly property real osdValue: osdKind === "volume" ? (Audio.sink?.audio?.volume ?? 0) : (brightnessMonitor?.brightness ?? 0)
    readonly property bool osdMuted: osdKind === "volume" && (Audio.sink?.audio?.muted ?? false)
    function flash(kind) {
        if (!enabled) return;
        osdKind = kind;
        osdTimer.restart();
    }
    Timer { id: osdTimer; interval: 1500; onTriggered: root.osdKind = "" }
    Connections {
        target: Brightness
        function onBrightnessChanged() { root.flash("brightness"); }
    }
    Connections {
        target: Audio.sink?.audio ?? null
        function onVolumeChanged() { if (Audio.ready) root.flash("volume"); }
        function onMutedChanged() { if (Audio.ready) root.flash("volume"); }
    }

    // ---- screen recording: end-4's record.sh (wf-recorder) announces start/stop ----
    property bool recording: false
    property real recordingSince: 0
    readonly property string recordScript: `${Quickshell.env("HOME")}/.config/quickshell/ii/scripts/videos/record.sh`
    Connections {
        target: Notifications
        function onNotify(n) {
            if (n.appName !== "Recorder") return;
            if (n.summary.startsWith("Starting recording")) { root.recording = true; root.recordingSince = Date.now(); }
            else if (n.summary.startsWith("Recording")) root.recording = false; // Stopped / cancelled
        }
    }
    // Safety net: pick up a recording already running at start, notice a crashed one.
    Process {
        id: recCheck
        command: ["sh", "-c", "pid=$(pgrep -xo wf-recorder) && ps -o etimes= -p \"$pid\""]
        stdout: StdioCollector {
            id: recOut
            onStreamFinished: {
                const secs = parseInt(recOut.text.trim());
                if (!isNaN(secs)) {
                    if (!root.recording) root.recordingSince = Date.now() - secs * 1000;
                    root.recording = true;
                }
            }
        }
        onExited: code => { if (code !== 0) root.recording = false; }
    }
    Timer {
        interval: 15000
        repeat: true
        running: root.enabled && root.recording
        triggeredOnStart: false
        onTriggered: recCheck.running = true
    }
    Component.onCompleted: recCheck.running = true
    function stopRecording() { Quickshell.execDetached(["bash", recordScript]); } // toggles: stops it

    // ---- charging: 4s after plugging in ----
    property bool chargeFlash: false
    readonly property bool pluggedIn: Battery.available && Battery.isPluggedIn
    onPluggedInChanged: if (pluggedIn && enabled) { chargeFlash = true; chargeTimer.restart(); }
    Timer { id: chargeTimer; interval: 4000; onTriggered: root.chargeFlash = false }
    readonly property int batteryPercent: Math.round((Battery.percentage ?? 0) * 100)

    // ---- downloads: ~/.local/bin/mochi-downloads (inotify on ~/Downloads) ----
    property var downloads: []
    Process {
        running: root.enabled
        command: [`${Quickshell.env("HOME")}/.local/bin/mochi-downloads`]
        stdout: SplitParser {
            onRead: line => { try { root.downloads = JSON.parse(line); } catch (e) {} }
        }
    }

    // ---- music ----
    readonly property var player: MprisController.activePlayer
    readonly property bool music: (player?.isPlaying ?? false)
    readonly property string musicTitle: player?.trackTitle || player?.identity || "playing"

    // unlock hello: when windows cover the desktop mochi, the island says it instead
    readonly property bool desktopCovered: {
        const ws = Hyprland.focusedMonitor?.activeWorkspace?.id;
        return HyprlandData.windowList.some(w => w.workspace?.id === ws && !w.hidden);
    }
    readonly property bool hello: MochiWake.greeting !== "" && desktopCovered

    readonly property string state: !enabled ? "rest"
        : osdKind !== "" ? "osd"
        : hello ? "hello"
        : recording ? "rec"
        : chargeFlash ? "charge"
        : downloads.length > 0 ? "download"
        : music ? "music"
        : "rest"

    IpcHandler {
        target: "mochiIsland"
        function state(): string { return root.state }
        function flash(kind: string): void { root.flash(kind) }
        function stop(): void { root.stopRecording() }
    }
}

