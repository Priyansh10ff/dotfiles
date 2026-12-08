pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.modules.mochi

// MOCHI-OS-4 #4 walk-away lock (board F07). Loaded only while the feature is on and a phone is
// chosen. Runs ~/.local/bin/mochi-walkaway, which looks for the paired phone a few times a
// minute; when it stays weak for the timeout the mochi waves bye and the session locks. When it
// is back the lock screen wakes (and unlocks only with "unlock when i'm back" on). The password
// always works; if the helper dies, the laptop just behaves normally.
Scope {
    id: root
    property bool weLocked: false
    property var last: ({ rssi: null, state: "" })
    property int restarts: 0
    readonly property bool locked: GlobalStates.screenLocked

    function tell(s) { if (proc.running) proc.write(s + "\n"); }
    onLockedChanged: {
        if (locked) tell(weLocked ? "walklocked" : "locked");
        else { weLocked = false; tell("unlocked"); }
    }

    Process {
        id: proc
        running: true
        stdinEnabled: true
        command: ["mochi-walkaway", "watch", MochiConfig.walkAwayDevice, String(MochiConfig.walkAwayThreshold), String(MochiConfig.walkAwayTimeout)]
        onRunningChanged: if (!running && !root.retuning && root.restarts < 5) { root.restarts++; again.restart(); }
        onCommandChanged: if (running) { root.retuning = true; running = false; root.retuning = false; again.interval = 300; again.restart(); }   // new threshold / timeout
        stdout: SplitParser {
            onRead: line => {
                let m; try { m = JSON.parse(line); } catch (e) { return; }
                if (m.event === "away" && !root.locked) {
                    root.weLocked = true;
                    MochiWake.say("bye! i'll keep it locked", 1800);
                    lockSoon.restart();
                } else if (m.event === "back" && root.locked && root.weLocked) {
                    Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "enable" })']);   // wake the screen
                    if (MochiConfig.walkAwayAutoUnlock && m.sure) GlobalStates.screenLocked = false;           // opt-in only
                } else if (m.state !== undefined) {
                    root.last = m;
                }
            }
        }
    }
    property bool retuning: false
    Timer { id: again; interval: 30000; onTriggered: { proc.running = true; interval = 30000; } }
    Timer { id: lockSoon; interval: 1600; onTriggered: if (!root.locked) Quickshell.execDetached(["loginctl", "lock-session"]) }
}
