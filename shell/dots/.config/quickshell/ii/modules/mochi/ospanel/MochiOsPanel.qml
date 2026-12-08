pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.modules.mochi
import qs.modules.mochi.radar
import qs.modules.mochi.guard
import qs.modules.mochi.bubble
import qs.modules.mochi.taste
import qs.modules.mochi.dojo

// The centred Mochi OS panel on the focused monitor. Esc or a click outside closes it.
Scope {
    LazyLoader {
        active: MochiOs.page !== ""
        component: PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            WlrLayershell.namespace: "quickshell:mochiOs"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            readonly property real u: Math.min(width / 2048, height / 1280)

            Rectangle { anchors.fill: parent; color: Mochi.ink; opacity: 0.25 }
            MouseArea { anchors.fill: parent; onClicked: MochiOs.close() }

            Rectangle {
                id: card
                anchors.centerIn: parent
                width: Math.min(parent.width - 80, 1180 * win.u)
                height: Math.min(parent.height - 80, 800 * win.u)
                radius: Mochi.radiusCard
                color: Mochi.paper
                border.width: Mochi.border; border.color: Mochi.ink
                MouseArea { anchors.fill: parent }       // eat clicks
                focus: true
                Keys.onEscapePressed: MochiOs.close()
                Text {
                    anchors { right: parent.right; top: parent.top; margins: 18 }
                    text: "esc"
                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                }
                Loader {
                    anchors { fill: parent; margins: 26 }
                    sourceComponent: ({ radar: radarPage, sense: sensePage, trap: trapPage, bubble: bubblePage,
                                        glass: glassPage, taste: tastePage, dojo: dojoPage })[MochiOs.page] ?? null
                }
            }
            Component { id: radarPage; RadarPage { u: win.u } }
            Component { id: sensePage; SensePage { u: win.u } }
            Component { id: trapPage; TrapPage { u: win.u } }
            Component { id: bubblePage; BubblePage { u: win.u } }
            Component { id: glassPage; GlassPage { u: win.u } }
            Component { id: tastePage; TastePage { u: win.u } }
            Component { id: dojoPage; DojoPage { u: win.u } }
        }
    }
}
