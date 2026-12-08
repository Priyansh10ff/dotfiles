pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.ii.bar
import qs.modules.mochi
import qs.modules.mochi.menu

// K01 taskbar pill: launcher (arch logo) · workspace dots | apps | status · tray · clock
Item {
    id: root
    implicitWidth: pill.width
    implicitHeight: pill.height + Mochi.shadowSmall
    // Keeps an auto-hidden bar up while a tray menu is open
    readonly property bool holdOpen: (tray.activeMenu?.visible ?? false) || tray.trayOverflowOpen

    // Hard shadow, no blur
    Rectangle {
        x: 0
        y: Mochi.shadowSmall
        width: pill.width
        height: pill.height
        radius: pill.radius
        color: Mochi.ink
    }

    Rectangle {
        id: pill
        width: row.implicitWidth + 24 + Mochi.border * 2
        height: 64
        radius: 32
        color: Mochi.paper
        border.width: Mochi.border
        border.color: Mochi.ink

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 6

            // Launcher
            MouseArea {
                id: launcher
                implicitWidth: 46
                implicitHeight: 46
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                // MOCHI-WIN #7: right-click = the quick admin menu (Super+Shift+X)
                onClicked: m => {
                    if (m.button === Qt.RightButton && MochiConfig.rightClickMenus) MochiWinKeys.adminMenu({ corner: "above" });
                    else GlobalStates.overviewOpen = !GlobalStates.overviewOpen;
                }
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    // ink while the launcher is open (K02)
                    color: GlobalStates.overviewOpen ? Mochi.ink : Mochi.accent
                    border.width: Mochi.border
                    border.color: Mochi.ink
                    // N02: the system's Arch logo (was "m")
                    MochiArchLogo {
                        anchors.centerIn: parent
                        implicitSize: 24
                    }
                }
                MochiTooltip {
                    text: "launcher"
                    extraVisibleCondition: launcher.containsMouse
                }
            }

            MochiWorkspaceDots {}

            MochiDivider {}

            // Pinned apps, then running apps that are not pinned
            Repeater {
                model: TaskbarApps.apps
                delegate: Loader {
                    id: appLoader
                    required property var modelData
                    required property int index
                    readonly property bool isSeparator: modelData.appId === "SEPARATOR"
                    // Separator only when unpinned apps follow it
                    visible: !isSeparator || index < TaskbarApps.apps.length - 1
                    sourceComponent: isSeparator ? separatorComp : tileComp
                    Component { id: separatorComp; MochiDivider {} }
                    Component { id: tileComp; MochiAppTile { app: appLoader.modelData } }
                }
            }

            MochiDivider {}

            // Status: wifi · vol 60 · 82%  (opens quick settings)
            MouseArea {
                id: status
                implicitWidth: statusText.implicitWidth + 16
                implicitHeight: 40
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton
                onClicked: {
                    MochiState.notificationCenterOpen = false;
                    GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen;
                }
                onWheel: event => {
                    const step = event.angleDelta.y > 0 ? 0.05 : -0.05;
                    if (Audio.sink?.audio)
                        Audio.sink.audio.volume = Math.max(0, Math.min(1, Audio.sink.audio.volume + step));
                }
                Text {
                    id: statusText
                    anchors.centerIn: parent
                    color: Mochi.inkSoft
                    font.family: Mochi.font
                    font.pixelSize: 15
                    font.weight: Font.Medium
                    text: {
                        const parts = [];
                        parts.push(Network.ethernet ? "ethernet"
                            : (Network.wifiEnabled && Network.wifiStatus === "connected") ? "wifi"
                            : "offline");
                        parts.push((Audio.sink?.audio?.muted ?? false) ? "muted"
                            : `vol ${Math.round((Audio.sink?.audio?.volume ?? 0) * 100)}`);
                        if (Battery.available)
                            parts.push(`${Math.round(Battery.percentage * 100)}%`);
                        return parts.join(" · ");
                    }
                }
            }

            SysTray {
                id: tray
                visible: TrayService.pinnedItems.length + TrayService.unpinnedItems.length > 0
                Layout.fillHeight: false
                Layout.preferredHeight: 40
                invertSide: true
                showSeparator: false
            }

            // Clock (butter pill), opens notifications / quick settings
            MouseArea {
                id: clock
                implicitWidth: clockText.implicitWidth + 32
                implicitHeight: 38
                cursorShape: Qt.PointingHandCursor
                // Mochi: the clock opens the notification centre (K04); the status line opens quick settings
                onClicked: {
                    GlobalStates.sidebarRightOpen = false;
                    MochiState.notificationCenterOpen = !MochiState.notificationCenterOpen;
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 20
                    color: MochiState.notificationCenterOpen ? Mochi.ink : Mochi.butter
                    Text {
                        id: clockText
                        anchors.centerIn: parent
                        // K04: unread count after the time
                        text: DateTime.time + (Notifications.unread > 0 ? ` · ${Notifications.unread}` : "")
                        color: MochiState.notificationCenterOpen ? Mochi.paper : Mochi.ink
                        font.family: Mochi.font
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
