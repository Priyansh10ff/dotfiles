pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

// MOCHI-SAVER: the screensaver layer. Everything visual sits in this LazyLoader, which is
// only active while MochiSaverState.running, so at rest it costs nothing (no window, no
// timers). One full-screen see-through overlay per monitor, exclusiveZone 0, no blur
// (its own namespace, outside end-4's "quickshell:.*" blur rule).
//
// While it runs it takes the pointer (full input region) and the keyboard (exclusive), so
// the key, click or mouse move that wakes it never reaches the apps underneath. Any input
// stops it; Esc and `qs ipc -c ii call mochiSaver stop` always do.
Scope {
    id: root

    LazyLoader {
        id: loader
        active: MochiSaverState.running
        onActiveChanged: if (active) check.restart()

        Variants {
            model: Quickshell.screens
            delegate: PanelWindow {
                id: win
                required property ShellScreen modelData
                screen: modelData
                color: "transparent"
                WlrLayershell.namespace: "mochi-saver"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
                exclusionMode: ExclusionMode.Ignore
                exclusiveZone: 0
                anchors { top: true; bottom: true; left: true; right: true }

                function wake(why) { MochiSaverState.stop(why); }

                SaverStage {
                    id: stage
                    anchors.fill: parent
                    screenName: win.modelData.name
                }

                MouseArea { // swallows every click / move / wheel; stops on the first real one
                    anchors.fill: parent
                    z: 1000
                    hoverEnabled: true
                    acceptedButtons: Qt.AllButtons
                    property point first: Qt.point(-1, -1)
                    readonly property real armedAt: Date.now() + 700
                    onPressed: win.wake("click")
                    onWheel: win.wake("wheel")
                    onPositionChanged: mouse => {
                        // The pointer "enters" the new layer (sometimes with a second, settled
                        // position) without moving: for 0.7s only track it, then real motion counts.
                        if (first.x < 0 || Date.now() < armedAt) { first = Qt.point(mouse.x, mouse.y); return; }
                        if (Math.abs(mouse.x - first.x) + Math.abs(mouse.y - first.y) > 6) win.wake("mouse");
                    }
                }
                Item {
                    anchors.fill: parent
                    focus: true
                    Keys.onPressed: event => {
                        event.accepted = true;
                        win.wake(event.key === Qt.Key_Escape ? "esc" : "key");
                    }
                    Keys.onReleased: event => { event.accepted = true; }
                }
            }
        }
    }

    // if the layer failed to build (QML error), don't leave the saver "running"
    Timer {
        id: check
        interval: 1500
        onTriggered: if (MochiSaverState.running && !MochiSaverState.leaving && !loader.item) MochiSaverState.fail("layer did not load");
    }
}
