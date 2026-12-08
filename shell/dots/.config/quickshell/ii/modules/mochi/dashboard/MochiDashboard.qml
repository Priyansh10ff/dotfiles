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
import qs.modules.mochi.link
import qs.modules.mochi.demos

// N01 top-centre dashboard. An accent handle sits at the top centre; hovering it drops the
// (A03: the handle is the dynamic island, MochiIsland, which grows for live events)
// box down (home · media · performance · weather). It leaves ~300ms after the pointer leaves,
// on Esc, or on Super+H. Overlay layer, exclusiveZone 0, input mask = handle only while closed.
Scope {
    id: dash
    property bool open: false
    // Opened from the keyboard: stay until the pointer has been in and left again (or Esc)
    property bool keyboardOpened: false
    property bool pointerSeen: false
    // Pinned (IPC, for screenshots/tests): stays open, never grabs the keyboard
    property bool pinned: false
    property int tab: 0                         // remembered while the shell runs
    readonly property var tabs: ["home", "media", "performance", "weather"].concat(MochiConfig.link ? ["friends"] : []).concat(["demos"])   // MOCHI-OS-4: demos

    readonly property int boxWidth: 900
    readonly property int boxHeight: 470
    readonly property int topGap: 12

    function show(fromKeyboard) {
        dash.keyboardOpened = fromKeyboard;
        dash.pointerSeen = false;
        dash.open = true;
    }
    function hide() { dash.open = false; dash.keyboardOpened = false; dash.pinned = false; }
    function toggle() { if (dash.open) dash.hide(); else dash.show(true); }
    function step(d) { dash.tab = (dash.tab + d + dash.tabs.length) % dash.tabs.length; }

    Variants {
        model: {
            const screens = Quickshell.screens;
            const list = Config.options.bar.screenList;
            if (!list || list.length === 0) return screens;
            return screens.filter(screen => list.includes(screen.name));
        }
        LazyLoader {
            id: loader
            active: !GlobalStates.screenLocked
            required property ShellScreen modelData
            component: PanelWindow {
                id: win
                screen: loader.modelData
                readonly property bool focusedScreen: Hyprland.focusedMonitor?.name === screen?.name
                readonly property bool shown: dash.open && focusedScreen

                WlrLayershell.namespace: "quickshell:mochiDashboard"
                WlrLayershell.layer: WlrLayer.Overlay
                // Keyboard only when opened with the shortcut; a hover never steals typing
                WlrLayershell.keyboardFocus: shown && dash.keyboardOpened ? WlrKeyboardFocus.Exclusive
                    : shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
                exclusionMode: ExclusionMode.Ignore
                exclusiveZone: 0
                anchors { top: true; left: true; right: true }
                implicitHeight: 60 + dash.boxHeight + 8 + 6
                color: "transparent"

                mask: Region {
                    item: win.shown ? boxMask : zoneMask
                    Region { item: handleMask }
                }
                Item { id: zoneMask; x: (win.width - 400) / 2; y: 0; width: 400; height: 6 }
                Item { id: handleMask; x: handle.x; y: 0; width: handle.width; height: Math.max(10, handle.height - 3) }
                Item { id: boxMask; x: box.x; y: 0; width: box.width; height: box.y + box.height + 8 }

                // A03: keep the island small where it would cover a window's title-bar buttons
                // (hyprbars buttons sit at the top-right of each window, bar height 44)
                readonly property int activeWs: Hyprland.monitorFor(screen)?.activeWorkspace?.id ?? -1
                readonly property bool islandBlocked: {
                    const half = 170, ox = screen?.x ?? 0, oy = screen?.y ?? 0;
                    const cx = ox + width / 2;
                    return HyprlandData.windowList.some(w => w.workspace?.id === activeWs && !w.hidden
                        && w.at[0] + w.size[0] - 150 < cx + half && w.at[0] + w.size[0] > cx - half
                        && w.at[1] < oy + 47);
                }

                Timer {
                    id: leaveTimer
                    interval: 300
                    onTriggered: if (!dash.pinned && !hover.containsMouse && !(dash.keyboardOpened && !dash.pointerSeen)) dash.hide()
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onContainsMouseChanged: {
                        if (containsMouse) {
                            leaveTimer.stop();
                            dash.pointerSeen = true;
                            if (!dash.open) dash.show(false);
                        } else {
                            leaveTimer.restart();
                        }
                    }

                    // Handle = A03 dynamic island, hanging from the top edge (no top border)
                    MochiIsland {
                        id: handle
                        x: (win.width - width) / 2
                        y: -3
                        z: 2 // stays above the dropped box so its stop button can be clicked
                        blocked: win.islandBlocked
                        shownOnScreen: win.focusedScreen
                        onStopClicked: MochiIslandState.stopRecording()
                    }

                    // The box (hard shadow + paper card)
                    Item {
                        id: box
                        width: dash.boxWidth
                        height: dash.boxHeight
                        x: (win.width - width) / 2
                        y: win.shown ? (handle.height > 20 ? handle.height + 6 : dash.topGap) : -(height + 30)
                        visible: y > -(height + 29)
                        Behavior on y {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                        focus: win.shown
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Escape) dash.hide();
                            else if (event.key === Qt.Key_Left) dash.step(-1);
                            else if (event.key === Qt.Key_Right) dash.step(1);
                            else return;
                            event.accepted = true;
                        }

                        Rectangle {
                            y: 8; width: parent.width; height: parent.height
                            radius: 30; color: Mochi.ink
                        }
                        Rectangle {
                            id: face
                            anchors.fill: parent
                            radius: 30
                            color: Mochi.paper
                            border.width: Mochi.border; border.color: Mochi.ink
                            MouseArea { anchors.fill: parent; onClicked: box.forceActiveFocus() }

                            ColumnLayout {
                                anchors { fill: parent; margins: 20 + Mochi.border }
                                spacing: 16

                                // Segmented tab bar
                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: tabRow.implicitWidth + 10
                                    implicitHeight: tabRow.implicitHeight + 10
                                    radius: 22
                                    color: Mochi.dough
                                    WheelHandler {
                                        onWheel: event => dash.step(event.angleDelta.y < 0 ? 1 : -1)
                                    }
                                    Row {
                                        id: tabRow
                                        anchors.centerIn: parent
                                        spacing: 6
                                        Repeater {
                                            model: dash.tabs
                                            delegate: Rectangle {
                                                id: tabPill
                                                required property string modelData
                                                required property int index
                                                readonly property bool active: dash.tab === index
                                                width: tabText.implicitWidth + 32
                                                height: 34
                                                radius: 17
                                                color: active ? Mochi.ink : tabMouse.containsMouse ? "#f0dfd2" : "transparent"
                                                Text {
                                                    id: tabText
                                                    anchors.centerIn: parent
                                                    text: tabPill.modelData
                                                    color: tabPill.active ? Mochi.paper : Mochi.ink
                                                    font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.DemiBold
                                                }
                                                MouseArea {
                                                    id: tabMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: dash.tab = tabPill.index
                                                }
                                            }
                                        }
                                    }
                                }

                                // Tab pages: only the visible one is loaded (so nothing polls in the background)
                                Loader {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    active: win.shown || box.visible
                                    sourceComponent: ({ home: homeTab, media: mediaTab, performance: perfTab, weather: weatherTab, friends: friendsTab, demos: demosTab })[dash.tabs[dash.tab]] ?? homeTab
                                }
                            }
                        }
                    }
                }

                Component { id: homeTab; DashHome {} }
                Component { id: mediaTab; DashMedia { live: win.shown } }
                Component { id: perfTab; DashPerformance { live: win.shown } }
                Component { id: weatherTab; DashWeather {} }
                Component { id: friendsTab; FriendsTab {} }
                Component { id: demosTab; DemosPage {} }
            }
        }
    }

    IpcHandler {
        target: "mochiDashboard"
        function toggle(): void { dash.toggle() }
        function open(): void { dash.show(true) }
        function close(): void { dash.hide() }
        function pin(): void { dash.show(false); dash.pinned = true; }
        function current(): string { return dash.open ? dash.tabs[dash.tab] : "closed" }
        function tab(name: string): void {
            const i = dash.tabs.indexOf(name);
            if (i >= 0) dash.tab = i;
        }
    }
    GlobalShortcut {
        name: "mochiDashboardToggle"
        description: "Mochi dashboard (Super+H)"
        onPressed: dash.toggle()
    }
}
