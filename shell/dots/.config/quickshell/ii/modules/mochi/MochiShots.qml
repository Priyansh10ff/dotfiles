pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi

// A08 camera screenshot: state for the flash / fly / stack (UI in shots/MochiShotsUi.qml).
// end-4's region "copy" command is kept as it is; hook() only adds a `tee` of the cropped
// PNG into ~/.cache/mochi/shots and an IPC ping when the command has finished, so the
// clipboard copy (and end-4's optional save directory) work exactly as before.
Singleton {
    id: root
    readonly property string dir: `${Quickshell.env("HOME")}/.cache/mochi/shots`
    readonly property string saveDir: `${Quickshell.env("HOME")}/Pictures/Screenshots`
    readonly property string shutter: "/usr/share/sounds/freedesktop/stereo/camera-shutter.oga"

    property var shots: []            // newest first, at most 5: { path, w, h }
    property var flashRect: null      // { screen, x, y, w, h } of the last capture (logical px)
    property int flashSerial: 0       // bumps on every capture: the UI starts the flash
    property int flySerial: 0         // bumps when the file is ready: the UI flies it to the stack
    property bool hasEditor: false
    property bool hasShutter: false

    function q(s) { return `'${String(s).replace(/'/g, "'\\''")}'`; }

    function hook(command, screen, x, y, w, h) {
        if (!MochiConfig.cameraScreenshot || !Array.isArray(command) || command.length < 3) return command;
        const path = `${dir}/shot-${Date.now()}.png`;
        const body = String(command[2]);
        const i = body.indexOf(" - | ");          // end of `magick … -crop … -` (cropToStdout)
        if (i < 0) return command;                // unknown shape: leave end-4's command alone
        const hooked = `mkdir -p ${q(dir)} && ` + body.slice(0, i) + ` - | tee ${q(path)} | ` + body.slice(i + 5)
            + `; qs ipc -c ii call mochiShots added ${q(path)} >/dev/null 2>&1`;
        flashRect = { screen: screen?.name ?? "", x: x, y: y, w: w, h: h };
        flashSerial++;
        if (hasShutter) Quickshell.execDetached(["pw-play", "--volume", "0.6", shutter]);
        return [command[0], command[1], hooked];
    }

    function added(path) {
        if (!String(path).startsWith(dir + "/shot-")) return;
        const r = flashRect ?? { w: 16, h: 10 };
        shots = [{ path: path, w: r.w, h: r.h }].concat(shots.filter(s => s.path !== path)).slice(0, 5);
        flySerial++;
        cleanup.running = true;
    }

    function copy(path) { Quickshell.execDetached(["sh", "-c", `wl-copy --type image/png < ${q(path)}`]); }
    function save(path) {
        const name = `screenshot-${Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH.mm.ss")}.png`;
        Quickshell.execDetached(["sh", "-c", `mkdir -p ${q(saveDir)} && cp ${q(path)} ${q(saveDir + "/" + name)}`]);
    }
    function edit(path) { Quickshell.execDetached(["swappy", "-f", path]); }
    function openFolder() { Quickshell.execDetached(["xdg-open", dir]); }
    function forget() { shots = []; }   // MOCHI-WIN recents: the list only; temp files go with the daily cleanup
    function clear() {
        const paths = shots.map(s => q(s.path)).join(" ");
        shots = [];
        if (paths.length) Quickshell.execDetached(["sh", "-c", `rm -f -- ${paths}`]);
    }

    // own files only, older than a day
    Process {
        id: cleanup
        command: ["find", root.dir, "-maxdepth", "1", "-name", "shot-*.png", "-mmin", "+1440", "-delete"]
    }
    Process {
        running: true
        command: ["sh", "-c", `command -v swappy >/dev/null && echo e; [ -f ${root.q(root.shutter)} ] && command -v pw-play >/dev/null && echo s; true`]
        stdout: StdioCollector {
            id: probe
            onStreamFinished: { root.hasEditor = probe.text.includes("e"); root.hasShutter = probe.text.includes("s"); }
        }
    }
    Component.onCompleted: cleanup.running = true

    IpcHandler {
        target: "mochiShots"
        function added(path: string): void { root.added(path) }
        function count(): int { return root.shots.length }
    }
}
