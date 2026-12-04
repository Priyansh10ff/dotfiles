pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Mascot mood (K10), each driven by a real value.
// Priority: oh! > oops > hungry > happy snack > locked in > sleepy.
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

    readonly property string mood: ohActive ? "oh"
        : oopsActive ? "oops"
        : hungry ? "hungry"
        : charging ? "happy"
        : gpuAwake ? "lockedin"
        : "sleepy"

    readonly property var labels: ({
        "oh": "oh!", "oops": "oops", "hungry": "hungry",
        "happy": "happy snack", "lockedin": "locked in", "sleepy": "sleepy"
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
    }
    IpcHandler {
        target: "mochi"
        function mood(): string { return root.mood }
        function poke(m: string): void { root.poke(m) }
        function gpu(): string { return root.gpuStatus }
    }
}
