pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common.widgets
import qs.modules.mochi
import qs.modules.mochi.taskmgr
import qs.modules.mochi.dashboard

// MOCHI-WIN #4: task manager (Ctrl+Shift+Esc). apps and processes · performance · startup.
Scope {
    LazyLoader {
        active: MochiTaskManagerState.open
        component: FloatingWindow {
            id: win
            title: "mochi task manager"
            implicitWidth: 1180
            implicitHeight: 800
            color: Mochi.dough
            onVisibleChanged: if (!visible) MochiTaskManagerState.open = false
            TaskManagerView { anchors.fill: parent }
        }
    }
}
