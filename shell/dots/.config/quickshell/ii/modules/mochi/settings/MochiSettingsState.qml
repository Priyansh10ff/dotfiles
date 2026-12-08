pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.modules.mochi

// MOCHI-WIN #3: open/close state of mochi settings (Super+I), the schema, and the writer.
// Values come from MochiConfig (config.json, watched); writes go through `mochi-config set`
// (atomic), and a local copy keeps the switch where it was clicked until the file comes back.
Singleton {
    id: root
    property bool open: false
    property string page: "look"
    property var schema: []
    property var pending: ({})
    property string appsFilter: ""     // the launcher's "uninstall" opens the apps page filtered to that app
    readonly property var groups: ["look", "mascot", "taskbar and dashboard", "screensaver", "windows-style keys",
        "security", "friends and link", "phone", "demos", "notifications", "privacy and recents", "apps", "app styling", "about"]

    function show(p, filter) { if (p) page = p; appsFilter = filter ?? ""; open = true; }
    function toggle() { open = !open; }
    function value(item) {
        if (item.key in pending) return pending[item.key];
        return MochiConfig.get(item.key, item.default);
    }
    function set(item, v) {
        const p = Object.assign({}, pending); p[item.key] = v; pending = p;
        Quickshell.execDetached(["mochi-config", "set", item.key, JSON.stringify(v)]);
        clearPending.restart();
    }
    function reset(item) {
        const p = Object.assign({}, pending); p[item.key] = item.default; pending = p;
        Quickshell.execDetached(["mochi-config", "unset", item.key]);
        clearPending.restart();
    }
    Timer { id: clearPending; interval: 2500; onTriggered: root.pending = ({}) }

    // MOCHI-STYLE: the two app-styling switches take effect right away (fonts: gsettings +
    // kdeglobals; shapes: render.py regenerates gtk.css). Only on a change, never at start.
    readonly property bool styleFredoka: MochiConfig.get("appStyle.fredoka", true) !== false
    readonly property bool styleShapes: MochiConfig.get("appStyle.shapes", true) !== false
    property bool styleReady: false
    Timer { running: true; interval: 3000; onTriggered: root.styleReady = true }
    onStyleFredokaChanged: if (styleReady) Quickshell.execDetached(["mochi-style-apps", "--fonts"])
    onStyleShapesChanged: if (styleReady) Quickshell.execDetached(["python3", `${Quickshell.env("HOME")}/.local/share/mochi/render.py`])

    FileView {
        path: Qt.resolvedUrl("settings-schema.json")
        onLoaded: { try { root.schema = JSON.parse(text()); } catch (e) { console.warn("[MochiSettings] bad schema", e); } }
    }
    GlobalShortcut { name: "mochiSettings"; description: "Mochi: settings"; onPressed: root.toggle() }
    IpcHandler {
        target: "mochiSettings"
        function open(page: string): void { root.show(page); }
        function close(): void { root.open = false; }
        function toggle(): void { root.toggle(); }
    }
}
