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
import qs.modules.common.functions
import qs.modules.mochi

// K06 power menu: "tussi jaa rahe ho? tussi na jao!" (with emoji) and a waving mochi.
// Replaces end-4's SessionScreen; same IPC target ("session") and shortcuts,
// so Ctrl+Alt+Delete still opens it. Adds "boot to windows" (one-shot UEFI BootNext).
Scope {
    id: root

    readonly property var actions: [
        { label: "lock", sub: "super + l", fill: Mochi.paper, subColor: Mochi.inkSoft, run: () => Session.lock(),
          icon: `<g fill="none" stroke="#4a3530" stroke-width="2.2" stroke-linecap="round"><rect x="5" y="11" width="14" height="10" rx="3"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/></g>` },
        { label: "sleep", sub: "suspend", fill: Mochi.sky, subColor: Mochi.ink, run: () => Session.suspend(),
          icon: `<path d="M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z" fill="none" stroke="#4a3530" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>` },
        { label: "restart", sub: "reboot", fill: Mochi.butter, subColor: Mochi.ink, run: () => Session.reboot(),
          icon: `<g fill="none" stroke="#4a3530" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 12a8 8 0 1 1-2.3-5.6"/><path d="M20 4v5h-5"/></g>` },
        { label: "shut down", sub: "power off", fill: Mochi.accent, subColor: Mochi.ink, run: () => Session.poweroff(),
          icon: `<g fill="none" stroke="#4a3530" stroke-width="2.4" stroke-linecap="round"><path d="M12 3v8"/><path d="M6.3 7.3a8 8 0 1 0 11.4 0"/></g>` },
        { label: "log out", sub: "to login", fill: Mochi.paper, subColor: Mochi.inkSoft, run: () => Session.logout(),
          icon: `<g fill="none" stroke="#4a3530" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M15 4h3a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-3"/><path d="M10 17l-5-5 5-5"/><path d="M5 12h11"/></g>` },
        { label: "windows", sub: "boot to windows", fill: Mochi.mint, subColor: Mochi.ink,
          run: () => Quickshell.execDetached([`${Quickshell.env("HOME")}/.local/bin/mochi-boot-windows`]),
          icon: `<g fill="none" stroke="#4a3530" stroke-width="2.2" stroke-linejoin="round"><rect x="4" y="4" width="7" height="7" rx="1.5"/><rect x="13" y="4" width="7" height="7" rx="1.5"/><rect x="4" y="13" width="7" height="7" rx="1.5"/><rect x="13" y="13" width="7" height="7" rx="1.5"/></g>` },
    ]

    function close() { GlobalStates.sessionOpen = false; }
    function run(i) { const a = root.actions[i]; root.close(); a.run(); }

    Connections {
        target: GlobalStates
        function onScreenLockedChanged() { if (GlobalStates.screenLocked) root.close(); }
    }

    Loader {
        active: GlobalStates.sessionOpen
        sourceComponent: PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:session"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            property int sel: 0

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(74 / 255, 53 / 255, 48 / 255, 0.28)
                MouseArea { anchors.fill: parent; onClicked: root.close() }
            }

            MochiCard {
                id: card
                width: Math.min(1000, win.width - 80)
                x: (win.width - width) / 2
                y: (win.height - height) / 2 - 40
                radius: 36
                shadow: 10
                implicitHeight: col.implicitHeight + 72 + Mochi.border * 2 + shadow
                focus: true
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) root.close();
                    else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) win.sel = (win.sel + 1) % root.actions.length;
                    else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) win.sel = (win.sel + root.actions.length - 1) % root.actions.length;
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) root.run(win.sel);
                    else return;
                    event.accepted = true;
                }
                MouseArea { anchors.fill: parent } // swallow clicks

                ColumnLayout {
                    id: col
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 40; topMargin: 36 + Mochi.border }
                    spacing: 22

                    MochiSvg {
                        id: waver
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 160
                        Layout.preferredHeight: 130
                        svg: MochiArt.waving
                        transformOrigin: Item.Bottom
                        // a small, calm wave
                        SequentialAnimation on rotation {
                            loops: Animation.Infinite
                            NumberAnimation { from: -3; to: 3; duration: 700; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 3; to: -3; duration: 700; easing.type: Easing.InOutSine }
                        }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "tussi jaa rahe ho? 🥺 tussi na jao! 😭💔"
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 34; font.weight: Font.DemiBold
                    }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: root.actions.length
                        columnSpacing: 16
                        Repeater {
                            model: root.actions
                            delegate: Item {
                                id: tile
                                required property var modelData
                                required property int index
                                readonly property bool down: tileMouse.pressed
                                Layout.fillWidth: true
                                implicitHeight: 130 + 5
                                Rectangle { // hard shadow
                                    y: 5; width: parent.width; height: 130; radius: 26
                                    color: Mochi.ink
                                }
                                Rectangle {
                                    y: tile.down ? 5 : 0
                                    width: parent.width; height: 130; radius: 26
                                    color: tile.modelData.fill
                                    border.width: win.sel === tile.index ? Mochi.border + 2 : Mochi.border
                                    border.color: Mochi.ink
                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 10
                                        MochiSvg {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: 34; height: 34
                                            svg: MochiArt.svg(24, 24, tile.modelData.icon)
                                        }
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: tile.modelData.label
                                            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold
                                        }
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: tile.modelData.sub
                                            color: tile.modelData.subColor; font.family: Mochi.font; font.pixelSize: 12
                                        }
                                    }
                                }
                                MouseArea {
                                    id: tileMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: win.sel = tile.index
                                    onClicked: root.run(tile.index)
                                }
                            }
                        }
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 12
                        Rectangle {
                            implicitWidth: kbd.implicitWidth + 24
                            implicitHeight: kbd.implicitHeight + 12
                            radius: 14
                            color: Mochi.dough
                            Text {
                                id: kbd
                                anchors.centerIn: parent
                                text: "ctrl + alt + delete"
                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14
                            }
                        }
                        Text {
                            text: "opens this · esc to cancel · ←→ enter to pick"
                            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "session"
        function toggle(): void { GlobalStates.sessionOpen = !GlobalStates.sessionOpen }
        function close(): void { GlobalStates.sessionOpen = false }
        function open(): void { GlobalStates.sessionOpen = true }
    }
    GlobalShortcut {
        name: "sessionToggle"
        description: "Toggles session screen on press"
        onPressed: GlobalStates.sessionOpen = !GlobalStates.sessionOpen
    }
    GlobalShortcut {
        name: "sessionOpen"
        description: "Opens session screen on press"
        onPressed: GlobalStates.sessionOpen = true
    }
    GlobalShortcut {
        name: "sessionClose"
        description: "Closes session screen on press"
        onPressed: GlobalStates.sessionOpen = false
    }
}
