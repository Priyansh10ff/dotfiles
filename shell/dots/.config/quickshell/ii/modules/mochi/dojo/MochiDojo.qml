pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// MOCHI-OS #33 dojo: runs ~/.local/bin/mochi-dojo when you start a match (never on its own).
Singleton {
    id: root
    property var rounds: []
    property int current: 0           // move being played (1..5), 0 = none
    property var score: null
    readonly property bool running: proc.running
    function start() {
        if (!MochiConfig.dojo || proc.running) return;
        rounds = []; score = null; current = 0;
        proc.running = true;
    }
    function stop() { if (proc.running) proc.signal(15); }
    Process {
        id: proc
        command: [`${Quickshell.env("HOME")}/.local/bin/mochi-dojo`]
        stdout: SplitParser {
            onRead: line => {
                let m;
                try { m = JSON.parse(line); } catch (e) { return; }
                if (m.t === "move") root.current = m.n;
                else if (m.t === "round") root.rounds = [...root.rounds, m];
                else if (m.t === "score") { root.score = m; root.current = 0; }
            }
        }
        onExited: root.current = 0
    }
    IpcHandler {
        target: "mochiDojo"
        function start(): void { root.start(); }
        function status(): string { return JSON.stringify({ running: root.running, current: root.current, score: root.score }); }
    }
}
