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

// K04 notification centre: header + "clear all", this week's mini calendar,
// today's notifications, and a do-not-disturb line. Opens from the taskbar clock.
Scope {
    id: root

    function ago(t) {
        const s = Math.max(0, (DateTime.clock.date.getTime() - t) / 1000);
        if (s < 60) return "now";
        if (s < 3600) return `${Math.floor(s / 60)} min ago`;
        if (s < 86400) return `${Math.floor(s / 3600)} h ago`;
        return `${Math.floor(s / 86400)} d ago`;
    }

    PanelWindow {
        id: win
        visible: MochiState.notificationCenterOpen
        WlrLayershell.namespace: "quickshell:notificationCenter"
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        // N02: bottom-right, above the taskbar, same footprint as quick settings
        anchors { right: true; bottom: true }
        margins { right: 40; bottom: 104 }
        implicitWidth: 400
        implicitHeight: 560

        onVisibleChanged: {
            if (visible) {
                GlobalStates.sidebarRightOpen = false; // N02: one panel at a time
                Notifications.markAllRead();
                GlobalFocusGrab.addDismissable(win);
                card.forceActiveFocus();
            } else {
                GlobalFocusGrab.removeDismissable(win);
            }
        }
        Connections {
            target: GlobalFocusGrab
            function onDismissed() { MochiState.notificationCenterOpen = false; }
        }

        MochiCard {
            id: card
            anchors.fill: parent
            radius: 30
            focus: true
            Keys.onEscapePressed: MochiState.notificationCenterOpen = false

            ColumnLayout {
                anchors { fill: parent; margins: 22 + Mochi.border }
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "notifications"
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 24; font.weight: Font.DemiBold
                    }
                    Rectangle {
                        implicitWidth: clearText.implicitWidth + 32
                        implicitHeight: 38
                        radius: 19
                        color: clearMouse.pressed ? Mochi.dough : Mochi.paper
                        border.width: Mochi.border; border.color: Mochi.ink
                        opacity: Notifications.list.length ? 1 : 0.5
                        Text {
                            id: clearText
                            anchors.centerIn: parent
                            text: "clear all"
                            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.DemiBold
                        }
                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifications.discardAllNotifications()
                        }
                    }
                }

                Text {
                    text: Notifications.list.length ? "today" : "all caught up"
                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.Medium
                }

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 10
                    model: [...Notifications.list].reverse()
                    delegate: Rectangle {
                        id: item
                        required property var modelData
                        width: list.width
                        implicitHeight: itemCol.implicitHeight + 28
                        radius: 20
                        color: modelData.urgency === "critical" ? Mochi.butter : itemMouse.containsMouse ? "#f0dfd2" : Mochi.dough
                        border.width: Mochi.border; border.color: Mochi.ink
                        ColumnLayout {
                            id: itemCol
                            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 16; rightMargin: 16; topMargin: 14 }
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    Layout.fillWidth: true
                                    text: (item.modelData.appName || item.modelData.summary || "notification").toLowerCase()
                                    elide: Text.ElideRight
                                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold
                                }
                                Text {
                                    text: root.ago(item.modelData.time)
                                    color: item.modelData.urgency === "critical" ? "#6b5446" : Mochi.inkSoft
                                    font.family: Mochi.font; font.pixelSize: 13
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: item.modelData.appName && item.modelData.summary
                                    ? `${item.modelData.summary}${item.modelData.body ? " · " + item.modelData.body : ""}`
                                    : item.modelData.body
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14
                            }
                        }
                        MouseArea {
                            id: itemMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            // left: run the default action (if any) and dismiss; middle/right: dismiss
                            onClicked: e => {
                                const id = item.modelData.notificationId;
                                const hasDefault = item.modelData.actions.some(a => a.identifier === "default");
                                if (e.button === Qt.LeftButton && hasDefault) Notifications.attemptInvokeAction(id, "default");
                                else Notifications.discardNotification(id);
                            }
                        }
                    }
                }

                // Mini calendar (N02: at the bottom, month name on top): this week, Monday first, today in ink
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: weekGrid.implicitHeight + monthLabel.implicitHeight + 34
                    radius: 20
                    color: Mochi.dough
                    Text {
                        id: monthLabel
                        x: 14; y: 12
                        text: Qt.locale("en_GB").toString(DateTime.clock.date, "MMMM").toLowerCase()
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold
                    }
                    GridLayout {
                        id: weekGrid
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 }
                        columns: 7
                        rowSpacing: 6
                        columnSpacing: 4
                        Repeater {
                            model: ["m", "t", "w", "t", "f", "s", "s"]
                            delegate: Text {
                                required property string modelData
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                            }
                        }
                        Repeater {
                            model: 7
                            delegate: Item {
                                id: day
                                required property int index
                                readonly property date today: DateTime.clock.date
                                readonly property int offset: index - ((today.getDay() + 6) % 7)
                                readonly property date d: new Date(today.getFullYear(), today.getMonth(), today.getDate() + offset)
                                Layout.fillWidth: true
                                implicitHeight: 26
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 26; height: 26; radius: 13
                                    color: day.offset === 0 ? Mochi.ink : "transparent"
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: day.d.getDate()
                                    color: day.offset === 0 ? Mochi.paper : Mochi.ink
                                    font.family: Mochi.font; font.pixelSize: 13
                                    font.weight: day.offset === 0 ? Font.DemiBold : Font.Normal
                                }
                            }
                        }
                    }
                }

                // Do-not-disturb line
                RowLayout {
                    spacing: 10
                    Rectangle {
                        implicitWidth: 12; implicitHeight: 12; radius: 6
                        color: Notifications.silent ? Mochi.accent : Mochi.mint
                        border.width: Mochi.border; border.color: Mochi.ink
                    }
                    Text {
                        text: `do not disturb is ${Notifications.silent ? "on" : "off"}`
                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Notifications.silent = !Notifications.silent
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "notificationCenter"
        function toggle(): void { MochiState.notificationCenterOpen = !MochiState.notificationCenterOpen }
        function open(): void { MochiState.notificationCenterOpen = true }
        function close(): void { MochiState.notificationCenterOpen = false }
    }
    GlobalShortcut {
        name: "notificationCenterToggle"
        description: "Toggles the Mochi notification centre"
        onPressed: MochiState.notificationCenterOpen = !MochiState.notificationCenterOpen
    }
}
