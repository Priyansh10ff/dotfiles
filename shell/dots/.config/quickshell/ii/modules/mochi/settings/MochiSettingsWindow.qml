pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.mochi
import qs.modules.mochi.settings

// MOCHI-WIN #3: mochi settings (Super+I). A real window (it shows in the taskbar and Alt+Tab),
// generated from settings-schema.json. Unloaded while closed.
Scope {
    LazyLoader {
        active: MochiSettingsState.open
        component: FloatingWindow {
            id: win
            title: "mochi settings"
            implicitWidth: 1180
            implicitHeight: 800
            color: Mochi.dough
            onVisibleChanged: if (!visible) MochiSettingsState.open = false
            SettingsView { anchors.fill: parent }
        }
    }
}
