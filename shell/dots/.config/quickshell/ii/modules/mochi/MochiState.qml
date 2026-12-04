pragma Singleton
import QtQuick
import Quickshell

// Mochi-only UI state (kept out of end-4's GlobalStates).
Singleton {
    property bool notificationCenterOpen: false
    // Set by the top bar when it opens end-4's media controls, so they drop down under it
    property bool mediaControlsAtTop: false
}
