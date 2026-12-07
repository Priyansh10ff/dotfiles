pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// A06 step 4: once per login (a marker in $XDG_RUNTIME_DIR, gone after logout/reboot; shell
// restarts don't replay it) the desktop mascot starts at the bottom centre, where the boot and
// login mochi sat, waves for ~2s, hops to its corner, and the taskbar slides up once.
Singleton {
    id: root
    property bool waving: false      // mascot at the bottom centre, waving
    property bool taskbarPeek: false // taskbar shown once, after the hop

    function start() {
        waving = true;
        waveTimer.restart();
    }
    Timer { id: waveTimer; interval: 2200; onTriggered: { root.waving = false; peekDelay.restart(); } }
    Timer { id: peekDelay; interval: 700; onTriggered: { root.taskbarPeek = true; peekTimer.restart(); } }
    Timer { id: peekTimer; interval: 1600; onTriggered: root.taskbarPeek = false }

    Process {
        running: MochiConfig.wakeUp
        command: ["sh", "-c", "f=\"${XDG_RUNTIME_DIR:-/tmp}/mochi-woke\"; if [ -e \"$f\" ]; then echo seen; else : > \"$f\"; echo new; fi"]
        stdout: StdioCollector {
            id: out
            onStreamFinished: if (out.text.trim() === "new") root.start()
        }
    }

    IpcHandler {
        target: "mochiWake"
        function replay(): void { root.start() }   // see it again without logging out
    }
}
