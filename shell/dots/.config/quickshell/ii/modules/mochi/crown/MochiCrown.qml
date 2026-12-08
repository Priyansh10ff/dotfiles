pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.mochi

// MOCHI-OS #8 sudo crown: true while something is running with admin (root) rights from one
// of your windows (sudo, pkexec, su, doas), or a polkit prompt is open. The watcher is
// ~/.local/bin/mochi-crown (user service mochi-crown); it tags those windows "mochi-sudo"
// (gold border via custom/rules.lua) and writes $XDG_RUNTIME_DIR/mochi/crown.json.
// If the watcher isn't running, only the polkit prompt lights the crown.
Singleton {
    id: root
    property var state: ({ active: false, procs: 0, windows: [] })
    readonly property bool helperActive: MochiConfig.sudoCrown && (state.active ?? false)
    readonly property bool polkit: MochiConfig.sudoCrown && (PolkitService.active ?? false)
    readonly property bool active: helperActive || polkit
    readonly property var windows: helperActive ? (state.windows ?? []) : []
    // classes (lowercase) of windows holding admin rights, for the taskbar badge
    readonly property var classes: windows.map(w => (w["class"] ?? "").toLowerCase())

    FileView {
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/mochi/crown.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.state = JSON.parse(text()); } catch (e) {} }
        onLoadFailed: root.state = ({ active: false, procs: 0, windows: [] })
    }

    IpcHandler {
        target: "mochiCrown"
        function status(): string { return JSON.stringify({ active: root.active, polkit: root.polkit, windows: root.windows }); }
    }
}
