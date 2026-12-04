pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.mochi

// K04 toast: pops in near the top-left with a surprised mochi face.
// Replaces end-4's NotificationPopup; uses the same popup list and timeouts.
Scope {
    PanelWindow {
        id: win
        visible: Notifications.popupList.length > 0 && !GlobalStates.screenLocked
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
        WlrLayershell.namespace: "quickshell:notificationPopup"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        anchors { top: true; left: true }
        margins { top: 60; left: 80 }
        implicitWidth: 420
        implicitHeight: Math.max(1, stack.implicitHeight)
        mask: Region { item: stack }

        ColumnLayout {
            id: stack
            width: parent.width
            spacing: 14
            Repeater {
                // newest first, at most three
                model: [...Notifications.popupList].reverse().slice(0, 3)
                delegate: MochiCard {
                    id: toast
                    required property var modelData
                    readonly property var primaryAction: modelData.actions.find(a => a.identifier === "default") ?? modelData.actions[0]
                    Layout.fillWidth: true
                    radius: 24
                    shadow: 6
                    implicitHeight: row.implicitHeight + 32 + Mochi.border * 2 + shadow

                    RowLayout {
                        id: row
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Mochi.border; leftMargin: 18 + Mochi.border; rightMargin: 18 + Mochi.border; topMargin: 16 + Mochi.border }
                        spacing: 14
                        MochiSvg {
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: 56
                            Layout.preferredHeight: 48
                            svg: MochiArt.toastFace
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    Layout.fillWidth: true
                                    text: (toast.modelData.appName || "notification").toLowerCase()
                                    elide: Text.ElideRight
                                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold
                                }
                                Text {
                                    text: "now"
                                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: toast.modelData.summary && toast.modelData.body
                                    ? `<b>${toast.modelData.summary}</b><br>${toast.modelData.body}`
                                    : (toast.modelData.summary || toast.modelData.body)
                                textFormat: Text.StyledText
                                wrapMode: Text.Wrap
                                maximumLineCount: 4
                                elide: Text.ElideRight
                                lineHeight: 1.2
                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15
                            }
                            RowLayout {
                                Layout.topMargin: 6
                                spacing: 8
                                SmallPill {
                                    visible: toast.primaryAction !== undefined
                                    text: (toast.primaryAction?.text || "open").toLowerCase()
                                    fill: Mochi.accent
                                    onClicked: Notifications.attemptInvokeAction(toast.modelData.notificationId, toast.primaryAction.identifier)
                                }
                                SmallPill {
                                    text: "dismiss"
                                    fill: Mochi.paper
                                    onClicked: Notifications.discardNotification(toast.modelData.notificationId)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component SmallPill: Rectangle {
        id: pill
        property string text
        property color fill
        signal clicked()
        implicitWidth: label.implicitWidth + 28 + Mochi.border * 2
        implicitHeight: 32
        radius: 16
        color: pillMouse.pressed ? Qt.darker(fill, 1.06) : fill
        border.width: Mochi.border; border.color: Mochi.ink
        Text {
            id: label
            anchors.centerIn: parent
            text: pill.text
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13; font.weight: Font.DemiBold
        }
        MouseArea {
            id: pillMouse
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }
}
