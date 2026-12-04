pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.mochi

// Mochi top bar: end-4's top bar content (window title, media, resources) restyled as a pill.
// Hidden until the pointer touches the top edge, then slides down; never reserves space.
// Only shows what the bottom pill doesn't have.
Scope {
    id: topbar
    readonly property int topGap: 12
    readonly property int pillHeight: 48
    readonly property int edgeStrip: 3

    Connections {
        target: GlobalStates
        function onMediaControlsOpenChanged() {
            if (!GlobalStates.mediaControlsOpen) MochiState.mediaControlsAtTop = false;
        }
    }

    Variants {
        model: {
            const screens = Quickshell.screens;
            const list = Config.options.bar.screenList;
            if (!list || list.length === 0) return screens;
            return screens.filter(screen => list.includes(screen.name));
        }
        LazyLoader {
            id: loader
            active: GlobalStates.barOpen && !GlobalStates.screenLocked
            required property ShellScreen modelData
            component: PanelWindow {
                id: win
                screen: loader.modelData

                // Pointer on the pill (or its hover card) keeps it up; leaving hides it after a short delay
                property bool hovering: false
                readonly property bool shown: hovering || hideDelay.running || pill.mediaMenuOpen

                Timer { id: hideDelay; interval: 450 }

                WlrLayershell.namespace: "quickshell:mochiTopBar"
                WlrLayershell.layer: WlrLayer.Top
                exclusionMode: ExclusionMode.Ignore
                exclusiveZone: 0
                anchors { top: true; left: true; right: true }
                implicitHeight: 260 // room for the resources card; the input mask keeps the rest click-through
                color: "transparent"
                mask: Region {
                    item: win.shown ? shownMask : stripMask
                    Region { item: cardMask }
                }

                // Hidden: a thin strip along the top edge. Shown: the pill plus the gap above it.
                Item { id: stripMask; x: 0; y: 0; width: win.width; height: topbar.edgeStrip }
                Item {
                    id: shownMask
                    x: pill.x; y: 0
                    width: pill.width
                    height: topbar.topGap + topbar.pillHeight + Mochi.shadowSmall
                }

                Item {
                    id: cardMask
                    x: resCard.x; y: resCard.y
                    width: resCard.visible ? resCard.width : 0
                    height: resCard.visible ? resCard.height : 0
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onContainsMouseChanged: {
                        if (containsMouse) { win.hovering = true; hideDelay.stop(); }
                        else { win.hovering = false; hideDelay.restart(); }
                    }

                MochiTopBarContent {
                    id: pill
                    x: Math.round((win.width - width) / 2)
                    y: win.shown ? topbar.topGap : -(height + topbar.topGap + 4)
                    height: topbar.pillHeight
                    maxWidth: win.width - 32
                    Behavior on y {
                        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                    }
                }

                // Resources card (end-4 showed a resources pop-up on hover)
                MochiCard {
                    id: resCard
                    visible: win.shown && pill.resourcesHovered
                    width: 260
                    implicitHeight: resCol.implicitHeight + 32 + Mochi.border * 2 + shadow
                    x: Math.min(win.width - width - 16, pill.x + pill.resourcesX + pill.resourcesWidth / 2 - width / 2)
                    y: topbar.topGap + topbar.pillHeight + Mochi.shadowSmall + 8
                    radius: 22
                    shadow: Mochi.shadowSmall
                    ColumnLayout {
                        id: resCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 + Mochi.border }
                        spacing: 8
                        Repeater {
                            model: [
                                ["cpu", `${Math.round(ResourceUsage.cpuUsage * 100)}%`, ResourceUsage.cpuUsage],
                                ["memory", `${ResourceUsage.kbToGbString(ResourceUsage.memoryUsed)} of ${ResourceUsage.maxAvailableMemoryString}`, ResourceUsage.memoryUsedPercentage],
                                ["swap", `${ResourceUsage.kbToGbString(ResourceUsage.swapUsed)} of ${ResourceUsage.maxAvailableSwapString}`, ResourceUsage.swapUsedPercentage],
                            ]
                            delegate: ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData[0]
                                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.DemiBold
                                    }
                                    Text {
                                        text: modelData[1]
                                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                                    }
                                }
                                MochiBar {
                                    Layout.fillWidth: true
                                    value: modelData[2]
                                    barHeight: 16
                                    interactive: false
                                }
                            }
                        }
                        Text {
                            text: MochiMood.gpuAwake ? "nvidia gpu is awake" : "nvidia gpu is asleep"
                            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                        }
                    }
                }
                }
            }
        }
    }
}
