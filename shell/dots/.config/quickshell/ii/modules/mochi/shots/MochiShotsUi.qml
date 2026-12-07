pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.modules.mochi

// A08 camera screenshot UI: 150ms white flash over the captured area, the shot flying to the
// bottom-right, and the stack (last 5 shots, copy / save / edit / clear, drag a shot out).
// The stack shows for 20s after a shot, then tucks into a small tab; hovering the tab reopens it.
Scope {
    id: root
    readonly property ShellScreen screen: Quickshell.screens.find(s => s.name === (MochiShots.flashRect?.screen ?? Hyprland.focusedMonitor?.name)) ?? Quickshell.screens[0]
    readonly property real u: (screen?.height ?? 1280) / 1280
    property bool open: false        // full stack (else the tucked tab)
    readonly property bool any: MochiShots.shots.length > 0

    Connections {
        target: MochiShots
        function onFlySerialChanged() { root.open = true; tuckTimer.restart(); }
        function onShotsChanged() { if (MochiShots.shots.length === 0) root.open = false; }
    }
    Timer { id: tuckTimer; interval: 20000; onTriggered: if (!stackHover.hovered) root.open = false }

    // ---------- flash + fly (full-screen, click-through, only while it plays) ----------
    PanelWindow {
        id: fx
        screen: root.screen
        WlrLayershell.namespace: "quickshell:mochiShotFx"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        mask: Region {}
        visible: flashAnim.running || flyAnim.running

        readonly property var r: MochiShots.flashRect ?? ({ x: 0, y: 0, w: 1, h: 1 })
        Rectangle {
            id: flash
            x: fx.r.x; y: fx.r.y; width: fx.r.w; height: fx.r.h
            color: "#ffffff"
            opacity: 0
        }
        Connections {
            target: MochiShots
            function onFlashSerialChanged() { flashAnim.restart(); }
            function onFlySerialChanged() {
                flying.source = "file://" + MochiShots.shots[0].path;
                flyAnim.restart();
            }
        }
        SequentialAnimation {
            id: flashAnim
            PropertyAction { target: flash; property: "opacity"; value: 0.95 }
            PauseAnimation { duration: 60 }
            NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 90 } // 150ms total
            PauseAnimation { duration: 400 } // keep the window while the file is written
        }
        Image {
            id: flying
            asynchronous: false
            cache: false
            fillMode: Image.PreserveAspectFit
            sourceSize.width: 600
            opacity: 0
            // card border like the stack's front card
            Rectangle { anchors.fill: parent; color: "transparent"; border.width: 3; border.color: Mochi.ink; radius: 8 }
        }
        ParallelAnimation {
            id: flyAnim
            readonly property real tx: fx.width - (24 + 300) * root.u + 50 * root.u
            readonly property real ty: fx.height - (150 + 300) * root.u + 52 * root.u
            PropertyAction { target: flying; property: "opacity"; value: 1 }
            NumberAnimation { target: flying; property: "x"; from: fx.r.x; to: flyAnim.tx; duration: 520; easing.type: Easing.InOutCubic }
            NumberAnimation { target: flying; property: "y"; from: fx.r.y; to: flyAnim.ty; duration: 520; easing.type: Easing.InBack; easing.overshoot: 0.8 }
            NumberAnimation { target: flying; property: "width"; from: fx.r.w; to: 200 * root.u; duration: 520; easing.type: Easing.InOutCubic }
            NumberAnimation { target: flying; property: "height"; from: fx.r.h; to: 125 * root.u; duration: 520; easing.type: Easing.InOutCubic }
            NumberAnimation { target: flying; property: "rotation"; from: 0; to: -4; duration: 520 }
            SequentialAnimation {
                PauseAnimation { duration: 440 }
                NumberAnimation { target: flying; property: "opacity"; to: 0; duration: 80 }
            }
        }
    }

    // ---------- the stack ----------
    PanelWindow {
        id: stack
        screen: root.screen
        WlrLayershell.namespace: "quickshell:mochiShots"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        anchors { bottom: true; right: true }
        margins { right: root.open ? 24 * root.u : 0; bottom: 150 * root.u }
        implicitWidth: root.open ? 300 * root.u : 34 * root.u
        implicitHeight: root.open ? 300 * root.u : 90 * root.u
        color: "transparent"
        visible: root.any && !MochiConfig.locked && !(MochiConfig.fullscreen && !root.open)

        HoverHandler {
            id: stackHover
            onHoveredChanged: {
                if (hovered) { root.open = true; tuckTimer.stop(); }
                else { tuckTimer.interval = 3000; tuckTimer.restart(); }
            }
        }
        Connections {
            target: MochiShots
            function onFlySerialChanged() { tuckTimer.interval = 20000; }
        }

        // tucked tab on the right edge: count + small camera
        Rectangle {
            visible: !root.open
            anchors.fill: parent
            anchors.rightMargin: -14
            topLeftRadius: 14; bottomLeftRadius: 14
            color: Mochi.paper
            border.width: Mochi.border; border.color: Mochi.ink
            Column {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: -6
                spacing: 6 * root.u
                MochiSvg {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 18 * root.u; height: 14 * root.u
                    svg: `<svg xmlns="http://www.w3.org/2000/svg" width="36" height="28" viewBox="0 0 36 28"><rect x="2" y="6" width="32" height="20" rx="5" fill="#cfe3f5" stroke="#4a3530" stroke-width="3"/><rect x="12" y="2" width="12" height="6" rx="2" fill="#cfe3f5" stroke="#4a3530" stroke-width="3"/><circle cx="18" cy="16" r="5.5" fill="#fffaf5" stroke="#4a3530" stroke-width="3"/></svg>`
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MochiShots.shots.length
                    color: Mochi.ink
                    font.family: Mochi.font; font.pixelSize: 14 * root.u; font.weight: Font.DemiBold
                }
            }
        }

        // open stack: card with title, rotated thumbnails, badge, buttons
        Item {
            visible: root.open
            anchors.fill: parent
            Rectangle { // hard shadow
                y: 6 * root.u; width: parent.width; height: parent.height - 6 * root.u
                radius: 24 * root.u; color: Mochi.ink
            }
            Rectangle {
                width: parent.width; height: parent.height - 6 * root.u
                radius: 24 * root.u
                color: Mochi.paper
                border.width: Mochi.border; border.color: Mochi.ink

                Text {
                    x: 18 * root.u; y: 14 * root.u
                    text: "the stack"
                    color: Mochi.ink
                    font.family: Mochi.font; font.pixelSize: 16 * root.u; font.weight: Font.Bold
                }
                Rectangle { // count badge
                    x: parent.width - width - 14 * root.u; y: 12 * root.u
                    width: 26 * root.u; height: width; radius: width / 2
                    color: Mochi.accent
                    border.width: 2; border.color: Mochi.ink
                    Text {
                        anchors.centerIn: parent
                        text: MochiShots.shots.length
                        color: Mochi.ink
                        font.family: Mochi.font; font.pixelSize: 13 * root.u; font.weight: Font.Bold
                    }
                }

                // thumbnails: older ones behind, slightly rotated (newest in front)
                Item {
                    id: pile
                    x: 50 * root.u; y: 52 * root.u
                    width: 200 * root.u; height: 140 * root.u
                    readonly property var rot: [-1.5, 5, -6, 3.5, -3]
                    readonly property var dx: [0, 10, -10, 6, -6]
                    readonly property var backs: ["#fffaf5", "#ffe8a3", "#cfe8d4", "#cfe3f5", "#ffd9d2"]
                    Repeater {
                        model: MochiShots.shots
                        delegate: Item {
                            id: card
                            required property var modelData
                            required property int index
                            z: 10 - index
                            width: pile.width; height: 125 * root.u
                            x: pile.dx[index] * root.u
                            y: index * -3 * root.u
                            rotation: pile.rot[index]
                            Rectangle { y: 4 * root.u; width: parent.width; height: parent.height; radius: 10 * root.u; color: Mochi.ink }
                            Rectangle {
                                anchors.fill: parent
                                radius: 10 * root.u
                                color: card.index === 0 ? Mochi.paper : pile.backs[card.index]
                                border.width: Mochi.border; border.color: Mochi.ink
                                clip: true
                                Image {
                                    anchors.fill: parent
                                    anchors.margins: 5 * root.u
                                    visible: card.index === 0
                                    source: card.index === 0 ? "file://" + card.modelData.path : ""
                                    fillMode: Image.PreserveAspectFit
                                    sourceSize.width: 400
                                    asynchronous: true
                                    cache: false
                                }
                            }
                            // drag the front shot out as a file (text/uri-list)
                            Item {
                                id: dragProxy
                                visible: false
                                Drag.active: card.index === 0 && dragArea.drag.active
                                Drag.dragType: Drag.Automatic
                                Drag.supportedActions: Qt.CopyAction
                                Drag.mimeData: ({ "text/uri-list": "file://" + card.modelData.path + "\r\n" })
                                Drag.imageSource: "file://" + card.modelData.path
                            }
                            MouseArea {
                                id: dragArea
                                anchors.fill: parent
                                enabled: card.index === 0
                                cursorShape: Qt.OpenHandCursor
                                drag.target: dragProxy
                                onClicked: MochiShots.copy(card.modelData.path)
                            }
                        }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height - height - 18 * root.u
                    spacing: 6 * root.u
                    Repeater {
                        model: [
                            { label: "copy", main: true, act: () => MochiShots.copy(MochiShots.shots[0].path) },
                            { label: "save", act: () => MochiShots.save(MochiShots.shots[0].path) },
                            { label: "edit", hide: !MochiShots.hasEditor, act: () => MochiShots.edit(MochiShots.shots[0].path) },
                            { label: "folder", act: () => MochiShots.openFolder() }, // drag-out fallback
                            { label: "clear", act: () => MochiShots.clear() }
                        ]
                        delegate: Rectangle {
                            id: btn
                            required property var modelData
                            visible: !modelData.hide
                            width: label.implicitWidth + 22 * root.u
                            height: 30 * root.u
                            radius: height / 2
                            property bool done: false
                            color: modelData.main ? Mochi.accent : (btnMouse.containsMouse ? Mochi.line : Mochi.paper)
                            border.width: 2; border.color: Mochi.ink
                            Text {
                                id: label
                                anchors.centerIn: parent
                                text: btn.done ? (btn.modelData.label === "copy" ? "copied" : btn.modelData.label === "save" ? "saved" : btn.modelData.label) : btn.modelData.label
                                color: Mochi.ink
                                font.family: Mochi.font; font.pixelSize: 13 * root.u; font.weight: Font.DemiBold
                            }
                            MouseArea {
                                id: btnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { btn.modelData.act(); btn.done = true; doneTimer.restart(); }
                            }
                            Timer { id: doneTimer; interval: 1400; onTriggered: btn.done = false }
                        }
                    }
                }
            }
        }
    }
}
