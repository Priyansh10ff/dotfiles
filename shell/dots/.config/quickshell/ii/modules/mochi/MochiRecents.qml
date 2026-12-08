pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// MOCHI-WIN #2: every "recent" list Mochi keeps, in one place. ~/.local/state/mochi/recents.json
// holds launcher searches, the run box history and when launcher recent files were last cleared
// (the system's recently-used.xbel is only hidden, not touched, unless "system recent files" is ticked).
// With privacy.noRecents on, nothing new is written anywhere.
Singleton {
    id: root
    readonly property bool keep: !MochiConfig.noRecents
    property var searches: []
    property var runs: []
    property string filesClearedAt: ""
    property bool askOpen: false

    readonly property var lists: [
        { id: "files", label: "launcher recent files", defaultOn: true },
        { id: "searches", label: "launcher recent searches", defaultOn: true },
        { id: "run", label: "run box history", defaultOn: true },
        { id: "emoji", label: "recent emoji", defaultOn: true },
        { id: "shots", label: "screenshot stack (the list, not the files)", defaultOn: true },
        { id: "received", label: "received files stack (the list, not the files)", defaultOn: true },
        { id: "xray", label: "x-ray's seen destinations", defaultOn: true },
        { id: "radar", label: "radar's unnamed-device history", defaultOn: true },
        { id: "clipboard", label: "clipboard history (cliphist wipe)", defaultOn: false },
        { id: "system", label: "system recent files (gtk and kde lists)", defaultOn: false }
    ]

    FileView {
        id: file
        path: `${Quickshell.env("HOME")}/.local/state/mochi/recents.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text()) ?? {};
                root.searches = d.searches ?? [];
                root.runs = d.run ?? [];
                root.filesClearedAt = d.filesClearedAt ?? "";
            } catch (e) {}
        }
    }
    // ---- system recent files (~/.local/share/recently-used.xbel), newest first. Read-only here. ----
    property var xbel: []          // { path, name, dir, ext, modified, apps: [exec basenames] }
    readonly property var recentFiles: noRecentsHide ? [] : xbel.filter(f => !filesClearedAt || f.modified > filesClearedAt)
    readonly property bool noRecentsHide: MochiConfig.noRecents
    FileView {
        id: xbelFile
        path: `${Quickshell.env("HOME")}/.local/share/recently-used.xbel`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const t = xbelFile.text();
            const re = /<bookmark href="file:\/\/([^"]+)"[^>]*?modified="([^"]+)"[^>]*>([\s\S]*?)<\/bookmark>/g;
            const are = /<bookmark:application name="[^"]*" exec="([^"]*)"/g;
            const home = Quickshell.env("HOME");
            const found = [];
            let m;
            while ((m = re.exec(t)) !== null) {
                let path;
                try { path = decodeURIComponent(m[1]); } catch (e) { continue; }
                const apps = [];
                let a;
                are.lastIndex = 0;
                while ((a = are.exec(m[3])) !== null) {
                    const ex = a[1].replace(/&apos;/g, "'").replace(/&quot;/g, '"').replace(/&amp;/g, "&").replace(/^'|'$/g, "").trim();
                    const parts = ex.split(/\s+/);
                    let bin = parts[0].split("/").pop();
                    if (bin === "flatpak" && parts[1] === "run") bin = parts.slice(2).find(x => !x.startsWith("-")) ?? bin;
                    apps.push(bin);
                }
                const name = path.split("/").pop();
                found.push({ path: path, name: name, dir: path.slice(0, path.length - name.length - 1).replace(home, "~"),
                             ext: name.includes(".") ? name.split(".").pop().slice(0, 3).toLowerCase() : "··",
                             modified: m[2], apps: apps });
            }
            found.sort((x, y) => y.modified.localeCompare(x.modified));
            root.xbel = found.slice(0, 200);
        }
    }
    // up to n recent files opened by this desktop entry; matched only on the exact program name
    // (or flatpak id), so a file is never shown under the wrong app
    function filesFor(entry, n) {
        if (!entry || noRecentsHide) return [];
        const cmd = (entry.command ?? [])[0] ?? "";
        let bin = cmd.split("/").pop();
        if (bin === "flatpak") bin = (entry.command ?? []).slice(2).find(x => !x.startsWith("-")) ?? "";
        if (!bin || ["sh", "bash", "env", "python", "python3"].includes(bin)) return [];
        return recentFiles.filter(f => f.apps.includes(bin)).slice(0, n ?? 5);
    }

    function save() {
        file.setText(JSON.stringify({ searches: searches, run: runs, filesClearedAt: filesClearedAt }, null, 1));
    }
    function addSearch(q) {
        q = (q ?? "").trim();
        if (!keep || q.length < 2) return;
        searches = [q].concat(searches.filter(s => s !== q)).slice(0, 8);
        save();
    }
    function addRun(cmd) {
        cmd = (cmd ?? "").trim();
        if (!keep || cmd.length === 0) return;
        runs = [cmd].concat(runs.filter(s => s !== cmd)).slice(0, 30);
        save();
    }
    // ids from `lists`
    function clear(ids) {
        const helper = [];
        for (const id of ids) {
            if (id === "files") { filesClearedAt = new Date().toISOString(); }
            else if (id === "searches") { searches = []; }
            else if (id === "run") { runs = []; }
            else if (id === "shots") { MochiShots.forget(); }
            else if (id === "received") { Quickshell.execDetached(["qs", "ipc", "-c", "ii", "call", "mochiLink", "clearReceived"]); }
            else helper.push(id);              // emoji xray radar clipboard system: files the helper owns
        }
        if (ids.some(i => ["files", "searches", "run"].includes(i))) save();
        if (helper.length) Quickshell.execDetached(["mochi-config", "clear"].concat(helper));
    }
    IpcHandler {
        target: "mochiRecents"
        function ask(): void { root.askOpen = true; }
        function clear(ids: string): string { root.clear(ids.split(/[ ,]+/).filter(x => x)); return "ok"; }
    }
}
