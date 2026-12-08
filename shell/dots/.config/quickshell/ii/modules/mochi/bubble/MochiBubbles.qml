pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// MOCHI-OS #28 bubble / #35 glass pipe: the shell end of ~/.local/bin/mochi-bubble.
// runtime: $XDG_RUNTIME_DIR/mochi/bubbles.json (running / just ended); configs: `mochi-bubble list`.
Singleton {
    id: root
    readonly property string bin: `${Quickshell.env("HOME")}/.local/bin/mochi-bubble`
    property var runtime: ({})
    property var bubbles: []                     // configs + runtime
    readonly property var running: Object.values(runtime).filter(r => r.status === "running")
    readonly property var ended: Object.values(runtime).filter(r => r.status === "ended")
    property string dragging: ""                 // app id being dragged from the taskbar
    property rect wandRect: Qt.rect(0, 0, 0, 0)  // the taskbar wand, in screen coordinates

    FileView {
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/mochi/bubbles.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.runtime = JSON.parse(text()) ?? {}; } catch (e) {} root.refresh(); }
        onLoadFailed: root.runtime = ({})
    }
    Process {
        id: lister
        command: [root.bin, "list"]
        stdout: StdioCollector { onStreamFinished: { try { root.bubbles = JSON.parse(text); } catch (e) {} } }
    }
    function refresh() { if (MochiConfig.bubble) lister.running = true; }

    function run(app) {
        if (!MochiConfig.bubble) return;
        Quickshell.execDetached([bin, "run", app]);
    }
    Process { id: setter; onExited: root.refresh() }
    function set(name, hole, value) {
        setter.command = [bin, "set", name, hole, typeof value === "boolean" ? (value ? "on" : "off") : value];
        setter.running = true;
    }
    function pop(name) { setter.command = [bin, "pop", name]; setter.running = true; }
    function keep(name) { setter.command = [bin, "keep", name]; setter.running = true; }
    function nameFor(appId) {     // same slug rule as mochi-bubble for desktop ids
        const id = appId.replace(/\.desktop$/, "").split(".").pop().toLowerCase();
        return id.replace(/[^a-z0-9._-]+/g, "-").replace(/^[-.]+|[-.]+$/g, "").slice(0, 40) || "app";
    }
    function conf(name) { return bubbles.find(b => b.name === name) ?? null; }

    IpcHandler {
        target: "mochiBubble"
        function run(app: string): void { root.run(app); }
        function list(): string { return JSON.stringify(root.runtime); }
    }
}
