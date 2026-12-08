pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.mochi

// A03 dynamic island: the dashboard handle grows from the top edge for live events
// (MochiIslandState), then shrinks back to the small accent tab. Sizes from the A03 board.
// `blocked` (a window's title-bar buttons would be under it) and the pause rule keep it
// as the small tab; the volume flash still shows while paused (it's what you asked for).
Item {
    id: root
    property bool blocked: false
    property bool shownOnScreen: true
    readonly property string rawState: MochiIslandState.state
    readonly property string state: rawState === "osd" ? "osd"
        : (blocked || MochiConfig.paused) ? "rest" : rawState
    readonly property bool resting: state === "rest"
    readonly property bool animate: shownOnScreen && !MochiConfig.paused
    signal stopClicked()

    readonly property var widths: ({ rest: 220, music: 330, charge: 280, rec: 240, download: 330, osd: 280,
        hello: Math.max(240, helloLabel.implicitWidth + 90) })
    width: widths[state] ?? 220
    height: resting ? 13 : 47        // 3px of it sits above the screen edge (no top border)
    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }

    Rectangle {
        anchors.fill: parent
        bottomLeftRadius: root.resting ? 10 : 22
        bottomRightRadius: root.resting ? 10 : 22
        color: root.resting ? Mochi.accent : Mochi.paper
        border.width: Mochi.border
        border.color: Mochi.ink
        Behavior on color { ColorAnimation { duration: 180 } }
    }

    component Label: Text {
        color: Mochi.ink
        font.family: Mochi.font
        font.pixelSize: 14
        font.weight: Font.Medium
        elide: Text.ElideRight
    }

    // content, faded in once the island has grown
    Item {
        id: content
        anchors { fill: parent; topMargin: 3; leftMargin: 16; rightMargin: 16 }
        opacity: root.resting || root.height < 40 ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 140 } }

        // music: spinning disc, title, 5 bars
        RowLayout {
            anchors.centerIn: parent
            width: parent.width
            spacing: 10
            visible: root.state === "music"
            Rectangle {
                id: disc
                implicitWidth: 26; implicitHeight: 26; radius: 13
                color: Mochi.ink
                Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: 5; color: Mochi.accent }
                Rectangle { x: 6; y: 6; width: 4; height: 4; radius: 2; color: Mochi.inkSoft }
                RotationAnimation on rotation {
                    running: root.animate && root.state === "music"
                    from: 0; to: 360; duration: 4000; loops: Animation.Infinite
                }
            }
            Label {
                Layout.fillWidth: true
                text: MochiIslandState.musicTitle
                horizontalAlignment: Text.AlignHCenter
            }
            Row {
                spacing: 3
                Layout.alignment: Qt.AlignVCenter
                Repeater {
                    model: [{ c: "#ffb3a7", d: 0 }, { c: "#ffe8a3", d: 200 }, { c: "#cfe8d4", d: 450 }, { c: "#cfe3f5", d: 100 }, { c: "#ffb3a7", d: 300 }]
                    delegate: Rectangle {
                        id: bar
                        required property var modelData
                        width: 5; height: 20; radius: 3
                        color: modelData.c
                        transform: Scale { id: bs; origin.y: 20; yScale: 0.3 }
                        SequentialAnimation {
                            running: root.animate && root.state === "music"
                            loops: Animation.Infinite
                            PauseAnimation { duration: bar.modelData.d }
                            NumberAnimation { target: bs; property: "yScale"; to: 1; duration: 450; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bs; property: "yScale"; to: 0.3; duration: 450; easing.type: Easing.InOutSine }
                            onRunningChanged: if (!running) bs.yScale = 0.3
                        }
                    }
                }
            }
        }

        // unlock hello (windows cover the desktop mochi): a small mochi face and the greeting
        RowLayout {
            anchors.centerIn: parent
            spacing: 10
            visible: root.state === "hello"
            MochiSvg { Layout.preferredWidth: 30; Layout.preferredHeight: 26; svg: MochiArt.awake }
            Label { id: helloLabel; text: MochiWake.greeting }
        }

        // charging: bolt, "82% · charging", mini battery
        RowLayout {
            anchors.centerIn: parent
            spacing: 10
            visible: root.state === "charge"
            MochiSvg {
                Layout.preferredWidth: 16; Layout.preferredHeight: 20
                svg: `<svg xmlns="http://www.w3.org/2000/svg" width="16" height="20" viewBox="0 0 16 20"><path d="M10 1 L2 11 H8 L6 19 L14 8 H8 Z" fill="none" stroke="#4a3530" stroke-width="2" stroke-linejoin="round"/></svg>`
            }
            Label { text: `${MochiIslandState.batteryPercent}% · charging` }
            Rectangle {
                implicitWidth: 30; implicitHeight: 14; radius: 5
                color: Mochi.paper
                border.width: 2; border.color: Mochi.ink
                Rectangle {
                    x: 3; y: 3; height: parent.height - 6; radius: 2
                    width: (parent.width - 6) * Math.max(0.08, MochiIslandState.batteryPercent / 100)
                    color: Mochi.mint
                }
            }
        }

        // recording: blinking dot, elapsed, stop button
        RowLayout {
            anchors.centerIn: parent
            spacing: 10
            visible: root.state === "rec"
            Rectangle {
                implicitWidth: 14; implicitHeight: 14; radius: 7
                color: "#d9604f"
                SequentialAnimation on opacity {
                    running: root.animate && root.state === "rec"
                    loops: Animation.Infinite
                    PropertyAction { value: 1 }
                    PauseAnimation { duration: 720 }
                    PropertyAction { value: 0.15 }
                    PauseAnimation { duration: 480 }
                    onRunningChanged: if (!running) parent.opacity = 1
                }
            }
            Label {
                id: recTime
                property real now: Date.now()
                text: {
                    const s = Math.max(0, Math.floor((now - MochiIslandState.recordingSince) / 1000));
                    return `rec ${String(Math.floor(s / 60)).padStart(2, "0")}:${String(s % 60).padStart(2, "0")}`;
                }
                Timer { interval: 1000; repeat: true; running: root.state === "rec" && root.shownOnScreen; onTriggered: recTime.now = Date.now() }
            }
            Rectangle {
                id: stop
                implicitWidth: 24; implicitHeight: 24; radius: 8
                color: stopMouse.containsMouse ? Mochi.line : Mochi.paper
                border.width: 2; border.color: Mochi.ink
                Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: 2; color: Mochi.ink }
                MouseArea {
                    id: stopMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.stopClicked()
                }
            }
        }

        // download: "downloading · name" (browsers don't expose a total, so no fake progress)
        Label {
            anchors.centerIn: parent
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: root.state === "download"
            text: {
                const d = MochiIslandState.downloads;
                return d.length === 0 ? "" : d.length === 1 ? `downloading · ${d[0]}` : `downloading · ${d[0]} +${d.length - 1}`;
            }
        }

        // volume / brightness
        RowLayout {
            anchors.centerIn: parent
            spacing: 12
            visible: root.state === "osd"
            MochiSvg {
                Layout.preferredWidth: 20; Layout.preferredHeight: 20
                svg: MochiIslandState.osdKind === "brightness"
                    ? `<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 20 20"><circle cx="10" cy="10" r="4" fill="none" stroke="#4a3530" stroke-width="2"/><path d="M10 1v2.5M10 16.5V19M1 10h2.5M16.5 10H19M3.6 3.6l1.8 1.8M14.6 14.6l1.8 1.8M3.6 16.4l1.8-1.8M14.6 5.4l1.8-1.8" stroke="#4a3530" stroke-width="2" stroke-linecap="round"/></svg>`
                    : `<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 20 20"><path d="M3 7.5h3l4-3.5v12l-4-3.5H3z" fill="none" stroke="#4a3530" stroke-width="2" stroke-linejoin="round"/>${MochiIslandState.osdMuted ? `<path d="M13.5 7.5l4 5M17.5 7.5l-4 5" stroke="#4a3530" stroke-width="2" stroke-linecap="round"/>` : `<path d="M13.5 7a4 4 0 0 1 0 6" fill="none" stroke="#4a3530" stroke-width="2" stroke-linecap="round"/>`}</svg>`
            }
            Rectangle {
                implicitWidth: 130; implicitHeight: 12; radius: 6
                color: Mochi.paper
                border.width: 2; border.color: Mochi.ink
                Rectangle {
                    x: 2; y: 2; height: parent.height - 4; radius: 4
                    width: Math.max(0, (parent.width - 4) * Math.min(1, MochiIslandState.osdValue))
                    color: MochiIslandState.osdMuted ? Mochi.disabled : Mochi.accent
                    Behavior on width { NumberAnimation { duration: 90 } }
                }
            }
            Label {
                Layout.preferredWidth: 30
                text: MochiIslandState.osdMuted ? "off" : `${Math.round(MochiIslandState.osdValue * 100)}`
            }
        }
    }
}
