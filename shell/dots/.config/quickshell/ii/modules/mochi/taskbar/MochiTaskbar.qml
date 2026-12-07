pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.mochi

// Mochi taskbar (K01): a centred pill, 64px high, 22px from the bottom.
// Replaces end-4's Bar; keeps its auto-hide, show-on-Super and bar IPC/shortcuts.
Scope {
    id: taskbar
    readonly property int bottomGap: 22

    Variants {
        model: {
            const screens = Quickshell.screens;
            const list = Config.options.bar.screenList;
            if (!list || list.length === 0)
                return screens;
            return screens.filter(screen => list.includes(screen.name));
        }
        LazyLoader {
            id: loader
            active: GlobalStates.barOpen && !GlobalStates.screenLocked
            required property ShellScreen modelData
            component: PanelWindow {
                id: win
                screen: loader.modelData

                readonly property bool autoHide: Config.options.bar.autoHide.enable
                property bool superShow: false
                // Stay up while a tray menu or the tray overflow is open, or the pointer is on the bar
                readonly property bool mustShow: hover.containsMouse || superShow || content.holdOpen || MochiWake.taskbarPeek // A06 slides up once
                readonly property bool shown: !autoHide || mustShow

                Timer {
                    id: showTimer
                    interval: Config.options.bar.autoHide.showWhenPressingSuper.delay ?? 100
                    onTriggered: win.superShow = true
                }
                Connections {
                    target: GlobalStates
                    function onSuperDownChanged() {
                        if (!Config.options.bar.autoHide.showWhenPressingSuper.enable) return;
                        if (GlobalStates.superDown) showTimer.restart();
                        else { showTimer.stop(); win.superShow = false; }
                    }
                }

                WlrLayershell.namespace: "quickshell:bar"
                exclusionMode: ExclusionMode.Ignore
                exclusiveZone: (autoHide && (!mustShow || !Config.options.bar.autoHide.pushWindows))
                    ? 0 : implicitHeight
                anchors { bottom: true; left: true; right: true }
                implicitHeight: 64 + taskbar.bottomGap // the shadow sits inside the bottom gap
                color: "transparent"
                mask: Region { item: maskItem }

                Component.onCompleted: GlobalFocusGrab.addPersistent(win)
                Component.onDestruction: GlobalFocusGrab.removePersistent(win)

                // Input region: while shown, the pill plus the gap below it down to the screen edge
                // (so a pointer resting on the edge keeps it up instead of flickering);
                // while hidden, a thin strip along the bottom edge. Uses the final pill
                // position, not the animated one, so the region never lags the pointer.
                Item {
                    id: maskItem
                    x: win.shown ? content.visualX : 0
                    y: win.shown ? 0 : win.height - Config.options.bar.autoHide.hoverRegionWidth
                    width: win.shown ? content.visualWidth : win.width
                    height: win.shown ? win.height : Config.options.bar.autoHide.hoverRegionWidth
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton

                    MochiTaskbarContent {
                        id: content
                        // Centre from the window's own width (not anchors), clamp on screen,
                        // and shrink the pill if it ever gets wider than the screen.
                        readonly property real sideGap: 16
                        readonly property real fit: hover.width > 0
                            ? Math.min(1, (hover.width - sideGap * 2) / Math.max(1, implicitWidth)) : 1
                        readonly property real visualWidth: implicitWidth * fit
                        readonly property real visualX: Math.round((hover.width - visualWidth) / 2)
                        width: implicitWidth
                        height: implicitHeight
                        scale: fit
                        transformOrigin: Item.Bottom
                        x: Math.round((hover.width - implicitWidth) / 2)
                        y: win.shown ? 0 : win.height + 2
                        Behavior on y {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "bar"
        function toggle(): void { GlobalStates.barOpen = !GlobalStates.barOpen }
        function close(): void { GlobalStates.barOpen = false }
        function open(): void { GlobalStates.barOpen = true }
    }
    GlobalShortcut {
        name: "barToggle"
        description: "Toggles bar on press"
        onPressed: GlobalStates.barOpen = !GlobalStates.barOpen
    }
    GlobalShortcut {
        name: "barOpen"
        description: "Opens bar on press"
        onPressed: GlobalStates.barOpen = true
    }
    GlobalShortcut {
        name: "barClose"
        description: "Closes bar on press"
        onPressed: GlobalStates.barOpen = false
    }
}
