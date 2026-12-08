pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

// MOCHI-OS batch 2: one centred panel for the bigger views (radar, sixth sense, bubble,
// glass pipe, tasting room, dojo). page "" = closed (the window is unloaded).
Singleton {
    id: root
    property string page: ""
    property var arg: null
    readonly property var pages: ["radar", "sense", "bubble", "glass", "taste", "dojo", "trap"]
    function open(p, a) { if (!pages.includes(p)) return false; arg = a ?? null; page = p; return true; }
    function close() { page = ""; arg = null; }
    function toggle(p) { if (page === p) close(); else open(p); }

    IpcHandler {
        target: "mochiOs"
        function open(page: string): string { return root.open(page) ? "open" : `pages: ${root.pages.join(", ")}`; }
        function openWith(page: string, arg: string): string { return root.open(page, arg) ? "open" : "unknown page"; }
        function close(): void { root.close(); }
        function current(): string { return root.page || "closed"; }
    }
}
