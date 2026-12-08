pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.mochi.menu
import Quickshell
import Quickshell.Io

// MOCHI-WIN #7: the one Mochi right-click menu. Items:
//   { label, hint?, action: fn, disabled?, confirm?: "click again to ...", danger? }
//   { header: "recent files" }   { sep: true }
// open(items) puts it at the mouse pointer; open(items, { x, y }) at a global point.
Singleton {
    id: root
    property bool shown: false
    property var items: []
    property real px: 0
    property real py: 0
    property string corner: "cursor"   // "cursor" | "above" (the menu's bottom-left sits at px,py)
    function open(list, opts) {
        items = list;
        corner = opts?.corner ?? "cursor";
        if (opts && opts.x !== undefined) { px = opts.x; py = opts.y; shown = true; return; }
        cursor.running = true;
    }
    function close() { shown = false; }
    Process {
        id: cursor
        command: ["hyprctl", "cursorpos", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const c = JSON.parse(text); root.px = c.x; root.py = c.y; } catch (e) {}
                root.shown = true;
            }
        }
    }
}
