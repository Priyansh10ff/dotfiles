pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.modules.common
import qs.services
import qs.modules.mochi
import qs.modules.mochi.crown
import qs.modules.mochi.menu

// K11 taskbar icon, scaled to fit the 64px pill: 40px tile, 3px ink border.
// focused = mint + wide ink bar, open = sky + dot, pinned only = butter, badge = accent count.
MouseArea {
    id: root
    required property var app            // TaskbarApps entry: appId, toplevels, pinned
    property int lastFocused: -1

    // TaskbarApps lowercases ids; recover the real one so desktop entry and icon lookups match
    readonly property string realId: app.toplevels[0]?.appId
        ?? Config.options.dock.pinnedApps.find(id => id.toLowerCase() === app.appId)
        ?? app.appId
    readonly property var entry: DesktopEntries.byId(realId) ?? DesktopEntries.heuristicLookup(realId)
    readonly property bool open: app.toplevels.length > 0
    readonly property bool focused: open
        && (ToplevelManager.activeToplevel?.activated ?? false)
        && (ToplevelManager.activeToplevel?.appId ?? "").toLowerCase() === app.appId
    readonly property string name: (entry?.name ?? app.appId).toLowerCase()
    // Badge counts only notifications that arrived since this app was last focused
    // (or since the shell started), so it clears as soon as you look at the app.
    property double seenAt: Date.now()
    onFocusedChanged: if (focused) seenAt = Date.now()
    readonly property int badge: {
        if (focused) return 0;
        const names = [entry?.name, app.appId, entry?.id].filter(n => n).map(n => n.toLowerCase());
        return Notifications.list.filter(n => n.time > seenAt
            && names.includes((n.appName ?? "").toLowerCase())).length;
    }

    implicitWidth: 40
    implicitHeight: 52
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton) {           // MOCHI-WIN #7: the tile menu (was: straight to a bubble)
            if (MochiConfig.rightClickMenus) MochiWinKeys.tileMenu(root.app, root.entry);
            else if (MochiConfig.bubble) MochiOs.open("bubble", { app: root.entry?.id ?? root.realId });
            return;
        }
        if (mouse.button === Qt.MiddleButton || !root.open) {
            root.entry?.execute();
            return;
        }
        root.lastFocused = (root.lastFocused + 1) % app.toplevels.length;
        const toplevel = app.toplevels[root.lastFocused];
        // Minimized windows live on the special workspace (hyprbars minimize button):
        // bring them back to the current workspace instead of opening the special one.
        const client = HyprlandData.clientForToplevel(toplevel);
        if (client && (client.workspace?.name ?? "").startsWith("special:")) {
            const ws = Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1;
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = "${ws}", window = "address:${client.address}" })`);
            Hyprland.dispatch(`hl.dsp.focus({ window = "address:${client.address}" })`);
            return;
        }
        toplevel.activate();
    }

    Rectangle {
        id: tile
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0
        width: 40
        height: 40
        radius: 12
        border.width: Mochi.border
        border.color: Mochi.ink
        color: root.focused ? Mochi.mint : root.open ? Mochi.sky : Mochi.butter

        IconImage {
            anchors.centerIn: parent
            implicitSize: 24
            source: Quickshell.iconPath(AppSearch.guessIcon(root.realId), "image-missing")
        }
    }

    // Focused = wide bar, open = dot, pinned only = nothing
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: tile.bottom
        anchors.topMargin: 4
        visible: root.open
        width: root.focused ? 18 : 5
        height: 5
        radius: 2.5
        color: Mochi.ink
        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        visible: root.badge > 0
        x: tile.x + tile.width - width + 8
        y: tile.y - 8
        width: Math.max(20, badgeText.implicitWidth + 10)
        height: 20
        radius: 10
        color: Mochi.accent
        border.width: Mochi.border
        border.color: Mochi.ink
        Text {
            id: badgeText
            anchors.centerIn: parent
            text: root.badge > 9 ? "9+" : root.badge
            color: Mochi.ink
            font.family: Mochi.font
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
    }

    // OS-1 #8: a little gold crown on apps running something with admin rights
    MochiSvg {
        visible: MochiCrown.classes.includes(root.app.appId)
        x: tile.x - 7; y: tile.y - 9
        width: 22; height: 18
        rotation: -18
        svg: `<svg xmlns="http://www.w3.org/2000/svg" width="44" height="36" viewBox="0 0 44 36"><path d="M5 31 L4 7 L14 17 L22 3 L30 17 L40 7 L39 31 Q22 35 5 31 Z" fill="#f2c14e" stroke="#4a3530" stroke-width="4" stroke-linejoin="round"/></svg>`
    }

    MochiTooltip {
        text: root.name + (MochiConfig.bubble ? " · right-click: bubble" : "")
        extraVisibleCondition: root.containsMouse
    }
}
