pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import qs.services

// Mascot mood (K10 + A01), each driven by a real value.
// A01 (livingMochi on): awake by default, sleeps only when you're idle.
//   oh! > oops > hungry > happy snack (5s after plugging in) > dizzy > dance > yawn/nap > watch.
//   "locked in" (GPU awake) is shown as the headband + caption on top of whatever face is
//   showing, not as its own face: this laptop's GPU never runtime-suspends, so as a face it
//   would hide every lower reaction forever.
// livingMochi off: the old K10 rule (charging = happy, GPU awake = locked in, else sleepy).
Singleton {
    id: root

    // dGPU runtime PM state, read from sysfs every 5s. Reading this file never wakes the GPU.
    readonly property string gpuStatusPath: "/sys/bus/pci/devices/0000:02:00.0/power/runtime_status"
    property string gpuStatus: "suspended"
    readonly property bool gpuAwake: gpuStatus === "active"

    property bool ohActive: false
    property bool oopsActive: false
    readonly property bool hungry: Battery.available && Battery.percentage < 0.15 && !Battery.isPluggedIn
    readonly property bool charging: Battery.available && Battery.isCharging

    readonly property bool living: MochiConfig.livingMochi

    // happy snack: 5s right after the charger goes in
    property bool snackActive: false
    readonly property bool pluggedIn: Battery.available && Battery.isPluggedIn
    onPluggedInChanged: if (pluggedIn) { snackActive = true; snackTimer.restart(); }
    Timer { id: snackTimer; interval: 5000; onTriggered: root.snackActive = false }

    // dizzy: 3s. No automatic trigger (window-shake detection needs heavy polling, see
    // MOCHI-PROGRESS); reachable with `qs ipc -c ii call mochi poke dizzy`.
    property bool dizzyActive: false
    Timer { id: dizzyTimer; interval: 3000; onTriggered: root.dizzyActive = false }

    // dance while any MPRIS player plays
    readonly property bool musicPlaying: Mpris.players.values.some(p => p.isPlaying)
    readonly property bool dancing: MochiConfig.mochiDance && musicPlaying

    // idle: 3 min -> one yawn, 10 min -> asleep until input (ext-idle-notify via Quickshell)
    property bool yawnActive: false
    IdleMonitor {
        id: idle3
        enabled: MochiConfig.mochiNaps
        timeout: 180
        onIsIdleChanged: if (isIdle) { root.yawnActive = true; yawnTimer.restart(); }
    }
    IdleMonitor { id: idle10; enabled: MochiConfig.mochiNaps; timeout: 600 }
    Timer { id: yawnTimer; interval: 2600; onTriggered: root.yawnActive = false }
    // OS-3 #3: "nap side by side" with a visiting friend's mochi (20 s)
    property bool napTogether: false
    Timer { id: napTimer; interval: 20000; onTriggered: root.napTogether = false }
    readonly property bool napping: (MochiConfig.mochiNaps && idle10.isIdle) || napTogether

    readonly property string mood: ohActive ? "oh"
        : oopsActive ? "oops"
        : hungry ? "hungry"
        : !living ? (charging ? "happy" : gpuAwake ? "lockedin" : "sleepy")
        : snackActive ? "happy"
        : dizzyActive ? "dizzy"
        : dancing ? "dance"
        : napping ? "nap"
        : yawnActive ? "yawn"
        : "watch"

    readonly property var labels: ({
        "oh": "oh!", "oops": "oops", "hungry": "hungry",
        "happy": "happy snack", "lockedin": "locked in", "sleepy": "sleepy",
        "dizzy": "dizzy", "dance": "dancing", "nap": "napping", "yawn": "yawn", "watch": "watching"
    })
    readonly property string label: labels[mood]

    FileView {
        id: gpuFile
        path: root.gpuStatusPath
        blockLoading: true
        onLoaded: root.gpuStatus = gpuFile.text().trim()
    }
    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: gpuFile.reload()
    }

    // "oh!" for about 4 seconds on each new notification (not while do-not-disturb is on)
    Connections {
        target: Notifications
        function onNotify(notification) {
            if (Notifications.silent) return;
            root.ohActive = true;
            ohTimer.restart();
        }
    }
    Timer { id: ohTimer; interval: 4000; onTriggered: root.ohActive = false }

    // "oops" for about 10 seconds after a failed build/update.
    // Written by ~/.config/fish/conf.d/mochi.fish (timestamp in the file).
    readonly property string oopsPath: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi/oops`
    property string lastOops: ""
    FileView {
        id: oopsFile
        path: root.oopsPath
        printErrors: false
        onLoaded: {
            const t = oopsFile.text().trim();
            // Ignore the value already on disk at startup; react to new writes only
            if (root.lastOops !== "" && t !== root.lastOops) {
                root.oopsActive = true;
                oopsTimer.restart();
            }
            root.lastOops = t || "0";
        }
        onLoadFailed: root.lastOops = "0"
    }
    Timer { id: oopsTimer; interval: 10000; onTriggered: root.oopsActive = false }
    // Re-read every 2s: a file watch does not attach if the file is created after startup
    Timer { interval: 2000; running: true; repeat: true; onTriggered: oopsFile.reload() }

    function poke(m) { // for testing: qs ipc call mochi mood oh|oops
        if (m === "oh") { root.ohActive = true; ohTimer.restart(); }
        else if (m === "oops") { root.oopsActive = true; oopsTimer.restart(); }
        else if (m === "dizzy") { root.dizzyActive = true; dizzyTimer.restart(); }
        else if (m === "snack") { root.snackActive = true; snackTimer.restart(); }
        else if (m === "yawn") { root.yawnActive = true; yawnTimer.restart(); }
        else if (m === "nap") { root.napTogether = true; napTimer.restart(); }
    }
    IpcHandler {
        target: "mochi"
        function mood(): string { return root.mood }
        function poke(m: string): void { root.poke(m) }
        function gpu(): string { return root.gpuStatus }
    }
}
