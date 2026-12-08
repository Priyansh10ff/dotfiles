import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.mochi
import qs.modules.mochi.demos

// MOCHI-OS-4: `qs ipc call mochiDemos open qr|photo|shouts|globe` and `... photo <path>`
// (the file manager's "what does this photo reveal?"). Opens the dashboard on the demos tab.
Scope {
    id: ipc
    function showDash() { Quickshell.execDetached(["sh", "-c", "qs ipc -c ii call mochiDashboard open && qs ipc -c ii call mochiDashboard tab demos"]); }
    IpcHandler {
        target: "mochiDemos"
        function open(name: string): void {
            if (["qr", "photo", "shouts", "globe"].includes(name)) MochiDemos.open = name;
            ipc.showDash();
        }
        function photo(path: string): void {
            if (!MochiConfig.demoPhoto) Quickshell.execDetached(["mochi-config", "set", "demos.photo", "true"]);   // asked for by name: switch it on
            MochiDemos.open = "photo";
            MochiDemos.readPhoto(path);
            ipc.showDash();
        }
        function close(): void { MochiDemos.open = ""; }
        function state(): string { return JSON.stringify({ open: MochiDemos.open, live: MochiDemos.live, shouts: MochiDemos.shouts?.mode ?? "", qr: MochiDemos.qrUrl, photo: MochiDemos.photo }); }
    }
}
