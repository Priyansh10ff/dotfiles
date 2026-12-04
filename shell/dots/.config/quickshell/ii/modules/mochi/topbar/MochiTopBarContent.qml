pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.mochi

// Top bar pill: app · window title | media | cpu · ram, gpu chip.
// Behaviour follows end-4's bar: window title opens the left sidebar, media opens the
// media controls (middle-click play/pause, scroll next/previous), resources show details on hover.
Item {
    id: root
    property real maxWidth: 1600
    readonly property bool resourcesHovered: res.containsMouse
    readonly property real resourcesX: res.x + row.x
    readonly property real resourcesWidth: res.width
    readonly property bool mediaMenuOpen: GlobalStates.mediaControlsOpen && MochiState.mediaControlsAtTop

    readonly property Toplevel activeWindow: ToplevelManager.activeToplevel
    readonly property MprisPlayer player: MprisController.activePlayer
    readonly property bool hasMedia: player !== null && (player.trackTitle ?? "") !== ""

    width: Math.min(maxWidth, row.implicitWidth + 36 + Mochi.border * 2)
    implicitHeight: 48

    Rectangle { // hard shadow, no blur
        y: Mochi.shadowSmall
        width: parent.width; height: parent.height
        radius: height / 2
        color: Mochi.ink
    }
    Rectangle {
        id: face
        anchors.fill: parent
        radius: height / 2
        color: Mochi.paper
        border.width: Mochi.border
        border.color: Mochi.ink
    }

    RowLayout {
        id: row
        anchors { verticalCenter: parent.verticalCenter; horizontalCenter: parent.horizontalCenter }
        width: Math.min(implicitWidth, root.width - 36 - Mochi.border * 2)
        spacing: 14

        // ---- left: active window ----
        MouseArea {
            id: winTitle
            Layout.fillWidth: true
            Layout.maximumWidth: 460
            implicitWidth: Math.min(460, titleText.implicitWidth)
            implicitHeight: 36
            cursorShape: Qt.PointingHandCursor
            onClicked: GlobalStates.sidebarLeftOpen = !GlobalStates.sidebarLeftOpen
            onWheel: event => {
                if (event.angleDelta.y > 0) Brightness.increaseBrightness();
                else Brightness.decreaseBrightness();
            }
            Text {
                id: titleText
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                elide: Text.ElideRight
                textFormat: Text.PlainText
                font.family: Mochi.font; font.pixelSize: 15
                color: Mochi.ink
                text: {
                    const w = root.activeWindow;
                    if (!w || !w.activated) return `desk ${Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1}`;
                    const entry = DesktopEntries.heuristicLookup(w.appId);
                    const app = (entry?.name ?? w.appId ?? "").toLowerCase();
                    const title = (w.title ?? "").toLowerCase();
                    return title && title !== app ? `${app} · ${title}` : app;
                }
            }
        }

        // ---- centre: media (hidden when nothing is playing) ----
        Rectangle {
            visible: root.hasMedia
            implicitWidth: 2; implicitHeight: 22; radius: 1
            color: Mochi.line
        }
        RowLayout {
            visible: root.hasMedia
            spacing: 8
            Layout.maximumWidth: 380
            Rectangle {
                implicitWidth: 32; implicitHeight: 32; radius: 16
                color: playMouse.pressed ? "#f39a8c" : Mochi.accent
                border.width: Mochi.border; border.color: Mochi.ink
                MochiSvg {
                    anchors.centerIn: parent
                    width: 14; height: 14
                    svg: root.player?.isPlaying
                        ? MochiArt.svg(14, 14, `<rect x="2" y="1" width="3.6" height="12" rx="1.2" fill="${Mochi.ink}"/><rect x="8.4" y="1" width="3.6" height="12" rx="1.2" fill="${Mochi.ink}"/>`)
                        : MochiArt.svg(14, 14, `<path d="M3 1.5 L12.5 7 L3 12.5 Z" fill="${Mochi.ink}" stroke="${Mochi.ink}" stroke-width="1.5" stroke-linejoin="round"/>`)
                }
                MouseArea {
                    id: playMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.player?.togglePlaying()
                }
            }
            MouseArea {
                Layout.fillWidth: true
                Layout.maximumWidth: 340
                implicitWidth: Math.min(340, mediaText.implicitWidth)
                implicitHeight: 36
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton | Qt.BackButton | Qt.ForwardButton
                onPressed: event => {
                    if (event.button === Qt.MiddleButton) root.player?.togglePlaying();
                    else if (event.button === Qt.BackButton) root.player?.previous();
                    else if (event.button === Qt.ForwardButton || event.button === Qt.RightButton) root.player?.next();
                    else {
                        MochiState.mediaControlsAtTop = true;
                        GlobalStates.mediaControlsOpen = !GlobalStates.mediaControlsOpen;
                    }
                }
                onWheel: event => {
                    if (event.angleDelta.y < 0) root.player?.next();
                    else root.player?.previous();
                }
                Text {
                    id: mediaText
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.Medium
                    color: Mochi.ink
                    text: {
                        const t = StringUtils.cleanMusicTitle(root.player?.trackTitle) || "";
                        const a = root.player?.trackArtist || "";
                        return (a ? `${t} · ${a}` : t).toLowerCase();
                    }
                }
            }
        }

        // ---- right: resources + gpu ----
        Rectangle {
            implicitWidth: 2; implicitHeight: 22; radius: 1
            color: Mochi.line
        }
        MouseArea {
            id: res
            implicitWidth: resText.implicitWidth
            implicitHeight: 36
            hoverEnabled: true
            Text {
                id: resText
                anchors.verticalCenter: parent.verticalCenter
                font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.Medium
                color: Mochi.inkSoft
                text: `cpu ${Math.round(ResourceUsage.cpuUsage * 100)}% · ram ${Math.round(ResourceUsage.memoryUsedPercentage * 100)}%`
            }
        }
        Rectangle {
            implicitWidth: gpuText.implicitWidth + 24
            implicitHeight: 30
            radius: 15
            color: MochiMood.gpuAwake ? Mochi.accent : Mochi.mint
            border.width: Mochi.border; border.color: Mochi.ink
            Text {
                id: gpuText
                anchors.centerIn: parent
                font.family: Mochi.font; font.pixelSize: 13; font.weight: Font.DemiBold
                color: Mochi.ink
                text: MochiMood.gpuAwake ? "gpu awake" : "gpu asleep"
            }
        }
    }
}
