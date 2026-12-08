import QtQuick
import qs.modules.mochi.menu
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.modules.mochi

// Overlay holding a PickerCard near the top of the focused screen; click outside or Esc closes.
PanelWindow {
    id: w
    property alias title: pc.title
    property alias hint: pc.hint
    property alias options: pc.options
    property alias enabledAll: pc.enabledAll
    signal picked(string id)
    signal cancel()
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.namespace: "quickshell:mochiPicker"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    MouseArea { anchors.fill: parent; onClicked: w.cancel() }
    PickerCard {
        id: pc
        x: (w.width - width) / 2
        y: 70
        width: implicitWidth; height: implicitHeight
        onPicked: id => w.picked(id)
        onCancel: w.cancel()
        Component.onCompleted: forceActiveFocus()
    }
}
