pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.modules.common
import qs.modules.mochi

// K01/K11 workspace dots: current = ink pill, has windows = filled,
// urgent = ink ring, empty = faint. Shows at least 4, more if occupied.
MouseArea {
    id: root
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(root.QsWindow.window?.screen)
    readonly property int activeId: monitor?.activeWorkspace?.id ?? 1
    readonly property var workspaces: Hyprland.workspaces.values.filter(w => w.id > 0)
    readonly property int maxShown: Config.options.bar.workspaces.shown
    readonly property int count: Math.min(maxShown, Math.max(4, activeId,
        ...workspaces.map(w => w.id)))

    implicitWidth: row.implicitWidth + 16
    implicitHeight: 40
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor

    onPressed: mouse => {
        if (mouse.button === Qt.RightButton)
            GlobalStates.overviewOpen = !GlobalStates.overviewOpen;
    }
    onWheel: event => {
        if (event.angleDelta.y < 0)
            Hyprland.dispatch(`hl.dsp.focus({workspace = "r+1"})`);
        else if (event.angleDelta.y > 0)
            Hyprland.dispatch(`hl.dsp.focus({workspace = "r-1"})`);
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Repeater {
            model: root.count
            delegate: Item {
                id: dot
                required property int index
                readonly property int wsId: index + 1
                readonly property var ws: root.workspaces.find(w => w.id === wsId)
                readonly property bool current: wsId === root.activeId
                readonly property bool occupied: (ws?.toplevels?.values?.length ?? 0) > 0
                readonly property bool urgent: ws?.urgent ?? false

                implicitWidth: current ? 26 : 10
                implicitHeight: 24 // bigger hit area than the 10px dot
                Behavior on implicitWidth { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.implicitWidth
                    height: 10
                    radius: 5
                    color: dot.current ? Mochi.ink
                        : dot.urgent ? "transparent"
                        : dot.occupied ? Mochi.disabled
                        : Mochi.line
                    border.width: (!dot.current && dot.urgent) ? 2 : 0
                    border.color: Mochi.ink
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch(`hl.dsp.focus({workspace = ${dot.wsId}})`)
                }
            }
        }
    }
}
