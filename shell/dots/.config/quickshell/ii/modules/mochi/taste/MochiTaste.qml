pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// MOCHI-OS #31 tasting room: runs ~/.local/bin/mochi-taste on a file and keeps its progress and
// report. Start it by dropping a file on the desktop mascot, from Dolphin ("taste this file"),
// or `qs ipc -c ii call mochiTaste taste /path/to/file`.
Singleton {
    id: root
    property string file: ""
    property string stage: ""          // "", boot, running, download, done, static, failed
    property string text: ""
    property var report: null
    readonly property bool busy: proc.running

    function taste(path) {
        if (!MochiConfig.tastingRoom) return "off (tastingRoom in config.json)";
        if (proc.running) { MochiOs.open("taste"); return "already tasting " + file; }
        path = path.replace(/^file:\/\//, "");
        file = decodeURIComponent(path);
        report = null;
        stage = "starting"; text = "checking the file";
        proc.command = [`${Quickshell.env("HOME")}/.local/bin/mochi-taste`, file];
        proc.running = true;
        MochiOs.open("taste");
        return "tasting";
    }
    Process {
        id: proc
        stdout: SplitParser {
            onRead: line => {
                let m;
                try { m = JSON.parse(line); } catch (e) { return; }
                root.stage = m.stage ?? root.stage;
                root.text = m.text ?? root.text;
                if (m.report) root.report = m.report;
            }
        }
        stderr: StdioCollector { id: err }
        onExited: (code) => {
            if (code !== 0 && !root.report) { root.stage = "failed"; root.text = err.text.trim().split("\n").pop() || `stopped (${code})`; }
        }
    }
    IpcHandler {
        target: "mochiTaste"
        function taste(path: string): string { return root.taste(path); }
        function status(): string { return JSON.stringify({ stage: root.stage, file: root.file, verdict: root.report?.verdict ?? "" }); }
    }
}
