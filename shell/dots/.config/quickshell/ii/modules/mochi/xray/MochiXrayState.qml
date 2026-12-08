pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.services
import qs.modules.mochi

// MOCHI-OS #23 X-ray: Super+Alt+X opens it, Esc or the same keys close it, or
// `qs ipc -c ii call mochiXray toggle`. While open, ~/.local/bin/mochi-xray prints one JSON
// line a second (window memory + process trees, network destinations); it is not running at
// all while closed. A helper crash just leaves the outlines without wires.
Singleton {
    id: root
    property bool open: false
    property var data: ({ windows: {}, dests: [] })
    property bool helperFailed: false

    function show(): string {
        if (!MochiConfig.xray) return "off (xray is false in config.json)";
        if (MochiConfig.locked) return "not while locked";
        HyprlandData.updateAll();
        data = ({ windows: {}, dests: [] });
        helperFailed = false;
        open = true;
        safety.restart();
        return "open";
    }
    function hide(): string { open = false; safety.stop(); safety.interval = 600000; return "closed"; }
    // from a button (trap/sense cards): open for a few seconds, no key to hold
    function peek(sec) { const r = show(); if (open) { safety.interval = sec * 1000; safety.restart(); } return r; }
    function toggle(): string { return open ? hide() : show(); }

    // never stay open forever if it's forgotten (10 min)
    Timer { id: safety; interval: 600000; onTriggered: { root.hide(); interval = 600000; } }
    Connections {
        target: MochiConfig
        function onLockedChanged() { if (MochiConfig.locked) root.hide(); }
        function onXrayChanged() { if (!MochiConfig.xray) root.hide(); }
    }

    Process {
        id: helper
        running: root.open
        command: [`${Quickshell.env("HOME")}/.local/bin/mochi-xray`]
        stdout: SplitParser {
            onRead: line => { try { root.data = JSON.parse(line); } catch (e) {} }
        }
        onExited: (code, status) => { if (root.open) root.helperFailed = true; }
    }

    GlobalShortcut {
        name: "mochiXray"
        description: "Mochi X-ray: press to see what windows run and where they connect; Esc or press again to close (Super+Alt+X)"
        onPressed: root.toggle()
    }
    IpcHandler {
        target: "mochiXray"
        function toggle(): string { return root.toggle(); }
        function open(): string { return root.show(); }
        function close(): string { return root.hide(); }
        function status(): string { return JSON.stringify({ open: root.open, helperFailed: root.helperFailed, dests: root.data.dests?.length ?? 0 }); }
    }
}
