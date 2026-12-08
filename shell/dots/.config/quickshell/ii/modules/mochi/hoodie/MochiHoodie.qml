pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.services
import qs.modules.mochi

// MOCHI-OS #26 hoodie mode. Super+Shift+H: (first time: the notice) go to the "hoodie" workspace,
// start the lab (~/.local/bin/mochi-hoodie), open a kitty attached to it. Leaving the workspace
// keeps it running; "destroy lab" removes the pod and the lab home.
Singleton {
    id: root
    readonly property string bin: `${Quickshell.env("HOME")}/.local/bin/mochi-hoodie`
    property bool accepted: false
    property bool noticeOpen: false
    property var st: ({ up: false, built: false, route: "tor", torUp: false, mac: "real" })
    property bool starting: false
    property string error: ""
    property string confirm: ""                  // "", "direct", "mac", "destroy", "closed"
    readonly property bool here: (Hyprland.focusedWorkspace?.name ?? "") === "hoodie"
    readonly property bool up: st.up || starting
    readonly property var labWindows: HyprlandData.windowList.filter(w => w["class"] === "mochi-lab")
    property int lastLabCount: 0
    onLabWindowsChanged: {
        if (labWindows.length === 0 && lastLabCount > 0 && st.up) confirm = "closed";
        lastLabCount = labWindows.length;
    }

    FileView {
        id: acceptFile
        path: `${Quickshell.env("HOME")}/.local/state/mochi/hoodie-accepted`
        printErrors: false
        onLoaded: root.accepted = text().trim().length > 0
    }
    Process { id: statusProc; command: [root.bin, "status"]
        stdout: StdioCollector { onStreamFinished: { try { root.st = JSON.parse(text); } catch (e) {} } } }
    function refresh() { if (!statusProc.running) statusProc.running = true; }
    Timer { interval: 10000; repeat: true; running: root.st.up && root.here; onTriggered: root.refresh() }
    Component.onCompleted: refresh()

    Process {
        id: upProc
        stdout: StdioCollector { onStreamFinished: { try { root.st = JSON.parse(text.trim().split("\n").pop()); } catch (e) {} } }
        stderr: StdioCollector { id: upErr }
        onExited: code => {
            root.starting = false;
            if (code !== 0) { root.error = upErr.text.trim().split("\n").slice(-2).join(" "); return; }
            root.error = "";
            if (root.labWindows.length === 0) root.openTerminal();
        }
    }
    Process { id: cmdProc; onExited: root.refresh() }

    function toggle() {
        if (!MochiConfig.hoodie) return "off (hoodie in config.json)";
        if (!accepted) { noticeOpen = true; return "notice"; }
        if (here) { Hyprland.dispatch(`hl.dsp.focus({ workspace = "previous" })`); return "left"; }
        enter();
        return "entered";
    }
    function accept() {
        acceptFile.setText(`accepted ${new Date().toISOString()}: for your own systems, practice labs and CTFs\n`);
        accepted = true;
        noticeOpen = false;
        enter();
    }
    function enter() {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = "name:hoodie" })`);
        if (!st.up) start(st.route || "tor");
        else if (labWindows.length === 0) openTerminal();
    }
    function start(route) {
        if (upProc.running) return;
        starting = true;
        error = "";
        upProc.command = [bin, "up", route];
        upProc.running = true;
    }
    function openTerminal() {
        Hyprland.dispatch(`hl.dsp.exec_cmd("kitty --class mochi-lab --title 'lab · terminal' -e ${bin} shell", { workspace = "name:hoodie" })`);
    }
    function setRoute(r) { confirm = ""; start(r); }
    function setMac(on) { confirm = ""; cmdProc.command = [bin, "mac", on ? "on" : "off"]; cmdProc.running = true; }
    function destroy() {
        confirm = "";
        for (const w of labWindows) Hyprland.dispatch(`hl.dsp.window.close({ window = "address:${w.address}" })`);
        lastLabCount = 0;
        cmdProc.command = [bin, "destroy"];
        cmdProc.running = true;
        st = Object.assign({}, st, { up: false });
    }

    GlobalShortcut {
        name: "mochiHoodie"
        description: "Mochi hoodie mode: the lab workspace (Super+Shift+H)"
        onPressed: root.toggle()
    }
    IpcHandler {
        target: "mochiHoodie"
        function toggle(): string { return root.toggle(); }
        function status(): string { return JSON.stringify({ accepted: root.accepted, here: root.here, st: root.st, starting: root.starting, error: root.error }); }
        function destroy(): void { root.destroy(); }
    }
}
