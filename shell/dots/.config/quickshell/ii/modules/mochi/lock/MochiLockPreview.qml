import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.modules.common.panels.lock
import qs.modules.mochi.lock

// Screenshot helper: shows the Mochi lock surface in a plain overlay window,
// without locking the session, grabbing the keyboard or taking clicks.
//   qs -c ii ipc call mochiLockPreview open / close
Scope {
    id: root
    property bool shown: false
    LockContext { id: dummyContext }
    LazyLoader {
        active: root.shown
        PanelWindow {
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell:mochiLockPreview"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            // click-through: its LockContext is real, so the → button / Enter would run PAM
            // (3 failures lock the account for 10 min via faillock)
            mask: Region {}
            MochiLockSurface { anchors.fill: parent; context: dummyContext }
        }
    }
    IpcHandler {
        target: "mochiLockPreview"
        function open(): void { root.shown = true }
        function close(): void { root.shown = false }
    }
}
