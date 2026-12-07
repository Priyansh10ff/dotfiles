pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.mochi

// K03 volume / brightness pop-up: shows for 1.5s, above the taskbar.
// Replaces end-4's OnScreenDisplay; keeps its IPC target and shortcuts.
Scope {
    id: root
    property string kind: "volume"

    readonly property var monitor: Brightness.getMonitorForScreen(Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null)
    readonly property real value: kind === "volume" ? (Audio.sink?.audio?.volume ?? 0) : (monitor?.brightness ?? 0)
    readonly property bool muted: kind === "volume" && (Audio.sink?.audio?.muted ?? false)

    function trigger(k) {
        root.kind = k;
        GlobalStates.osdVolumeOpen = true;
        hideTimer.restart();
    }
    Timer {
        id: hideTimer
        interval: 1500
        onTriggered: GlobalStates.osdVolumeOpen = false
    }
    Connections {
        target: Brightness
        function onBrightnessChanged() { root.trigger("brightness"); }
    }
    Connections {
        target: Audio.sink?.audio ?? null
        function onVolumeChanged() { if (Audio.ready) root.trigger("volume"); }
        function onMutedChanged() { if (Audio.ready) root.trigger("volume"); }
    }

    PanelWindow {
        visible: GlobalStates.osdVolumeOpen && !GlobalStates.screenLocked && !MochiConfig.island // A03: the island shows it instead
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
        WlrLayershell.namespace: "quickshell:onScreenDisplay"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        anchors { bottom: true }
        margins { bottom: 130 }
        implicitWidth: 380
        implicitHeight: card.implicitHeight
        mask: Region {}

        MochiCard {
            id: card
            anchors.fill: parent
            radius: 26
            shadow: 6
            implicitHeight: 34 + 36 + Mochi.border * 2 + shadow
            RowLayout {
                anchors { fill: parent; leftMargin: 22 + Mochi.border; rightMargin: 22 + Mochi.border }
                spacing: 16
                MochiSvg {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    svg: root.kind === "brightness"
                        ? MochiArt.svg(24, 24, `<g fill="none" stroke="#4a3530" stroke-width="2.2" stroke-linecap="round"><circle cx="12" cy="12" r="3.5"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M4.9 19.1L7 17M17 7l2.1-2.1"/></g>`)
                        : root.muted
                        ? MochiArt.svg(24, 24, `<g fill="none" stroke="#4a3530" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 9v6h4l5 4V5L8 9H4z"/><path d="M16 9l5 6M21 9l-5 6"/></g>`)
                        : MochiArt.svg(24, 24, `<g fill="none" stroke="#4a3530" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 9v6h4l5 4V5L8 9H4z"/><path d="M16 9a4 4 0 0 1 0 6"/><path d="M18.5 6.5a7.5 7.5 0 0 1 0 11"/></g>`)
                }
                MochiBar {
                    Layout.fillWidth: true
                    barHeight: 18
                    interactive: false
                    value: root.muted ? 0 : root.value
                    fill: root.kind === "brightness" ? Mochi.butter : Mochi.accent
                }
                Text {
                    Layout.preferredWidth: 34
                    horizontalAlignment: Text.AlignRight
                    text: root.muted ? "off" : Math.round(root.value * 100)
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 20; font.weight: Font.DemiBold
                }
            }
        }
    }

    IpcHandler {
        target: "osdVolume"
        function trigger(): void { root.trigger("volume") }
        function hide(): void { GlobalStates.osdVolumeOpen = false }
        function toggle(): void { GlobalStates.osdVolumeOpen = !GlobalStates.osdVolumeOpen }
    }
    GlobalShortcut {
        name: "osdVolumeTrigger"
        description: "Triggers volume OSD on press"
        onPressed: root.trigger("volume")
    }
    GlobalShortcut {
        name: "osdVolumeHide"
        description: "Hides volume OSD on press"
        onPressed: GlobalStates.osdVolumeOpen = false
    }
}
