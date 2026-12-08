pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.modules.mochi

// MOCHI-WIN #4: task manager state. The helper (mochi-taskmgr stream, psutil) runs only while
// the window is open and prints one sample every 1.5 s. Processes are grouped by app: a window's
// process and everything under it; your other processes are "background"; other users' are "system".
Singleton {
    id: root
    property bool open: false
    property string tab: "apps"
    property var sample: null
    property var groups: []
    property var hist: ({ cpu: [], mem: [], disk: [], net: [] })
    property var ending: ({})        // group key -> time the polite close was sent
    property var startup: []
    readonly property int histLen: 40   // 60 s

    function show(t) { if (t) tab = t; open = true; }
    function toggle() { open = !open; }
    onOpenChanged: if (!open) { sample = null; groups = []; hist = { cpu: [], mem: [], disk: [], net: [] }; ending = ({}); }

    Process {
        id: stream
        running: root.open && MochiConfig.taskManager
        command: ["mochi-taskmgr", "stream"]
        stdout: SplitParser { onRead: line => root.take(line) }
    }
    Process {
        id: startupProc
        command: ["mochi-taskmgr", "startup"]
        stdout: StdioCollector { onStreamFinished: { try { root.startup = JSON.parse(text); } catch (e) {} } }
    }
    function loadStartup() { startupProc.running = true; }
    onTabChanged: if (tab === "startup" && open) loadStartup()

    function push(a, v) { const b = a.concat([v]); return b.length > histLen ? b.slice(b.length - histLen) : b; }
    function take(line) {
        let d;
        try { d = JSON.parse(line); } catch (e) { return; }
        if (d.error) { sample = d; return; }
        sample = d;
        hist = {
            cpu: push(hist.cpu, d.cpu),
            mem: push(hist.mem, d.mem.pct),
            disk: push(hist.disk, d.disk.read + d.disk.write),
            net: push(hist.net, d.net.rx + d.net.tx)
        };
        groups = group(d);
    }
    function group(d) {
        const kids = {};
        for (const p of d.procs) (kids[p.ppid] = kids[p.ppid] ?? []).push(p);
        const byPid = {};
        for (const p of d.procs) byPid[p.pid] = p;
        const used = new Set();
        const out = {};
        for (const w of d.windows) {
            const key = "app:" + (w.class || w.pid);
            const g = out[key] ?? (out[key] = { key: key, kind: "app", name: w.class || "app", cls: w.class, windows: [], pids: [], cpu: 0, mem: 0, disk: 0 });
            g.windows.push(w);
            const stack = byPid[w.pid] ? [byPid[w.pid]] : [];
            while (stack.length) {
                const p = stack.pop();
                if (used.has(p.pid)) continue;
                used.add(p.pid);
                g.pids.push(p.pid); g.cpu += p.cpu; g.mem += p.mem; g.disk += p.disk;
                for (const c of kids[p.pid] ?? []) stack.push(c);
            }
        }
        for (const p of d.procs) {
            if (used.has(p.pid)) continue;
            const kind = p.own ? "background" : "system";
            const key = kind + ":" + p.name;
            const g = out[key] ?? (out[key] = { key: key, kind: kind, name: p.name, cls: "", windows: [], pids: [], cpu: 0, mem: 0, disk: 0, cmd: p.cmd });
            g.pids.push(p.pid); g.cpu += p.cpu; g.mem += p.mem; g.disk += p.disk;
        }
        for (const g of Object.values(out)) {
            if (g.kind === "app") {
                const t = g.windows[0]?.title ?? "";
                g.title = g.windows.length > 1 ? `${g.windows.length} windows` : t;
            }
            g.cpu = Math.round(g.cpu * 10) / 10;
        }
        return Object.values(out);
    }
    // Polite: close each window (the app may ask to save), or SIGTERM a background process.
    function endTask(g) {
        if (g.kind === "system") return;
        if (g.windows.length) {
            for (const w of g.windows) Hyprland.dispatch(`hl.dsp.window.close({ window = "address:${w.address}" })`);
        } else Quickshell.execDetached(["mochi-taskmgr", "term"].concat(g.pids.map(String)));
        const e = Object.assign({}, ending); e[g.key] = Date.now(); ending = e;
    }
    function forceQuit(g) {
        Quickshell.execDetached(["mochi-taskmgr", "kill"].concat(g.pids.map(String)));
        const e = Object.assign({}, ending); delete e[g.key]; ending = e;
    }
    function setStartup(it, on) {
        Quickshell.execDetached(["sh", "-c", `mochi-taskmgr startup-set ${it.kind} '${it.id.replace(/'/g, "")}' ${on ? "on" : "off"}`]);
        startup = startup.map(s => s === it ? Object.assign({}, s, { on: on }) : s);
    }

    GlobalShortcut { name: "mochiTaskManager"; description: "Mochi: task manager"; onPressed: if (MochiConfig.taskManager) root.toggle() }
    IpcHandler {
        target: "mochiTaskManager"
        function open(tab: string): void { root.show(tab); }
        function close(): void { root.open = false; }
    }
}
