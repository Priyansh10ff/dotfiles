pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.mochi.menu
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.mochi
import qs.modules.mochi.settings
import qs.modules.mochi.taskmgr

// MOCHI-WIN: Windows-style keys handled by the shell.
//   #5 Super+Z layout picker  ·  #10 Super+P display picker
//   #7 the admin menu (Arch logo right-click, Super+Shift+X), the desktop menu, the taskbar tile menu
Singleton {
    id: root
    property bool layoutOpen: false
    property bool displaysOpen: false

    // ---------------- #7 menus ----------------
    function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]); }
    function adminMenu(opts) {
        MochiMenu.open([
            { header: "quick admin" },
            { label: "terminal", action: () => sh("kitty --directory \"$HOME\"") },
            { label: "terminal as admin", hint: "sudo -i", action: () => Quickshell.execDetached(["kitty", "--title", "admin terminal", "sudo", "-i"]) },
            { label: "task manager", hint: "ctrl+shift+esc", action: () => MochiTaskManagerState.show("apps"), disabled: !MochiConfig.taskManager },
            { label: "mochi settings", hint: "super+i", action: () => MochiSettingsState.show() },
            { label: "network", action: () => sh("kcmshell6 kcm_networkmanagement || kitty nmtui") },
            { label: "disk usage", action: () => Quickshell.execDetached(["kitty", "--hold", "--title", "disk usage", "sh", "-c", "df -h -x tmpfs -x devtmpfs -x efivarfs; echo; echo 'biggest folders in your home:'; du -xh --max-depth=1 \"$HOME\" 2>/dev/null | sort -rh | head -15"]) },
            { sep: true },
            { label: "lock", action: () => sh("loginctl lock-session") },
            { label: "sleep", action: () => sh("systemctl suspend") },
            { label: "restart", confirm: "click again to restart", action: () => sh("systemctl reboot") },
            { label: "shut down", confirm: "click again to shut down", action: () => sh("systemctl poweroff") }
        ], opts);
    }
    function desktopMenu() {
        MochiMenu.open([
            { label: "change wallpaper", action: () => GlobalStates.wallpaperSelectorOpen = true },
            { label: "display settings", hint: "super+p", action: () => root.displaysOpen = true },
            { label: "mochi settings", hint: "super+i", action: () => MochiSettingsState.show() },
            { sep: true },
            { label: "open terminal here", action: () => sh("d=\"$(xdg-user-dir DESKTOP 2>/dev/null)\"; [ -d \"$d\" ] || d=\"$HOME\"; kitty --directory \"$d\"") },
            { label: "open files", hint: "super+e", action: () => sh("dolphin --new-window \"$HOME\"") }
        ]);
    }
    function tileMenu(app, entry) {
        const id = entry?.id ?? app.appId;
        const pinned = TaskbarApps.isPinned(app.toplevels[0]?.appId ?? id) || app.pinned;
        const items = [{ header: (entry?.name ?? app.appId).toLowerCase() }];
        items.push({ label: "new window", action: () => entry?.execute(), disabled: !entry });
        items.push({ label: pinned ? "unpin from taskbar" : "pin to taskbar", action: () => {
            const pid = Config.options.dock.pinnedApps.find(i => i.toLowerCase() === app.appId) ?? entry?.id ?? app.appId;
            TaskbarApps.togglePin(pid);
        } });
        if (MochiConfig.bubble) items.push({ label: "open in a bubble", action: () => MochiOs.open("bubble", { app: id }) });
        if (app.toplevels.length) items.push({ label: app.toplevels.length > 1 ? `close all ${app.toplevels.length} windows` : "close window",
                                               action: () => { for (const t of app.toplevels) t.close(); } });
        const files = MochiRecents.filesFor(entry, 5);
        if (files.length) {
            items.push({ sep: true });
            items.push({ header: "recent" });
            for (const f of files) items.push({ label: f.name, action: () => Quickshell.execDetached(["xdg-open", f.path]) });
        }
        MochiMenu.open(items, { corner: "above" });
    }

    // ---------------- #10 displays ----------------
    property var monitors: []
    Process {
        id: monProc
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector { onStreamFinished: { try { root.monitors = JSON.parse(text); } catch (e) { root.monitors = []; } } }
    }
    onDisplaysOpenChanged: if (displaysOpen) monProc.running = true
    readonly property var internal: monitors.find(m => /^(eDP|LVDS|DSI)/.test(m.name)) ?? monitors[0] ?? null
    readonly property var external: monitors.find(m => m !== internal) ?? null
    // Applied live with Hyprland's monitor rules (until the next Hyprland reload). Nothing is
    // done without a second screen, so the laptop screen can never be switched off alone.
    function display(mode) {
        if (!internal || !external) return;
        const i = internal.name, x = external.name;
        const on = n => `hl.monitor({ output = "${n}", mode = "preferred", position = "auto", scale = "auto" })`;
        let lua;
        if (mode === "pc") lua = `${on(i)}; hl.monitor({ output = "${x}", disabled = true })`;
        else if (mode === "duplicate") lua = `${on(i)}; hl.monitor({ output = "${x}", mode = "preferred", position = "auto", scale = "auto", mirror = "${i}" })`;
        else if (mode === "extend") lua = `${on(i)}; hl.monitor({ output = "${x}", mode = "preferred", position = "auto-right", scale = "auto" })`;
        else if (mode === "second") lua = `${on(x)}; hl.monitor({ output = "${i}", disabled = true })`;
        else return;
        Hyprland.dispatch(`function() ${lua} end`);
        displaysOpen = false;
    }

    // ---------------- #5 layouts ----------------
    function layout(name) {
        layoutOpen = false;
        Hyprland.dispatch(`function() mochi_layout("${name}") end`);
    }

    // ---------------- shortcuts ----------------
    GlobalShortcut { name: "mochiAdminMenu"; description: "Mochi: quick admin menu"; onPressed: if (MochiConfig.rightClickMenus) root.adminMenu() }
    GlobalShortcut { name: "mochiLayoutPicker"; description: "Mochi: snap layouts"; onPressed: if (MochiConfig.layoutPicker) root.layoutOpen = !root.layoutOpen }
    GlobalShortcut { name: "mochiDisplays"; description: "Mochi: display picker"; onPressed: root.displaysOpen = !root.displaysOpen }
    IpcHandler {
        target: "mochiWin"
        function adminMenu(): void { root.adminMenu(); }
        function desktopMenu(): void { root.desktopMenu(); }
        function layoutPicker(): void { root.layoutOpen = true; }
        function displays(): void { root.displaysOpen = true; }
        function close(): void { root.layoutOpen = false; root.displaysOpen = false; MochiMenu.close(); }
    }
}
