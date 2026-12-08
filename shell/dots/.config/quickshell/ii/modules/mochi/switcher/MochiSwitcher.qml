pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.mochi

// K05 Alt+Tab switcher: 4-up window thumbnails (app, title, desk), most recently used first.
// Hyprland (custom/keybinds.lua) sends: ALT+Tab -> altTabNext, ALT+SHIFT+Tab -> altTabPrev,
// Alt release -> altTabCommit. While open: Q closes the selected window, Esc cancels.
Scope {
    id: root
    property bool open: false
    property int sel: 0
    property var windows: [] // snapshot of Hyprland clients, MRU order

    function snapshot() {
        root.windows = HyprlandData.windowList
            .filter(w => w.mapped && !w.hidden && (w.workspace?.id ?? 0) !== 0)
            .slice()
            .sort((a, b) => a.focusHistoryID - b.focusHistoryID);
    }
    function step(d) {
        if (!root.open) {
            root.snapshot();
            if (root.windows.length === 0) return;
            // first press selects the previously used window, like Windows
            root.sel = root.windows.length > 1 ? (d > 0 ? 1 : root.windows.length - 1) : 0;
            root.open = true;
            // Alt was already let go (a quick Alt+Tab): switch straight away, like Windows
            if (Date.now() - root.releasedAt < 400) root.commit();
            return;
        }
        const n = root.windows.length;
        if (n > 0) root.sel = (root.sel + d + n) % n;
    }
    property double releasedAt: 0
    property double closedAt: 0
    property var pending: null
    function commit() {
        if (!root.open) {                       // release came before the open (quick Alt+Tab)
            if (Date.now() - root.closedAt > 300) root.releasedAt = Date.now();
            return;
        }
        root.closedAt = Date.now();
        const w = root.windows[root.sel];
        root.open = false;
        if (!w) return;
        // focus only once the switcher has let go of the keyboard, or Hyprland ignores it
        root.pending = w;
        focusLater.restart();
    }
    Timer {
        id: focusLater
        interval: 60
        onTriggered: {
            const w = root.pending;
            root.pending = null;
            if (!w) return;
            if ((w.workspace?.name ?? "").startsWith("special:")) {
                // minimized: bring it back to the current workspace
                const ws = Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1;
                Hyprland.dispatch(`hl.dsp.window.move({ workspace = "${ws}", window = "address:${w.address}" })`);
            }
            Hyprland.dispatch(`hl.dsp.focus({ window = "address:${w.address}" })`);
        }
    }
    function closeSelected() {
        const w = root.windows[root.sel];
        if (!w) return;
        Hyprland.dispatch(`hl.dsp.window.close({ window = "address:${w.address}" })`);
        const rest = root.windows.slice();
        rest.splice(root.sel, 1);
        root.windows = rest;
        if (rest.length === 0) { root.open = false; return; }
        root.sel = Math.min(root.sel, rest.length - 1);
    }
    function toplevelFor(address) {
        return ToplevelManager.toplevels.values.find(t => `0x${t.HyprlandToplevel?.address}` === address) ?? null;
    }
    function deskName(w) {
        const n = w.workspace?.name ?? "";
        if (n.startsWith("special:")) return "minimized";
        return `desk ${w.workspace?.id ?? "?"}`;
    }

    Loader {
        active: root.open
        sourceComponent: PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:mochiSwitcher"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            readonly property real s: width / 1440

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(74 / 255, 53 / 255, 48 / 255, 0.22)
                MouseArea { anchors.fill: parent; onClicked: root.open = false }
            }

            MochiCard {
                id: card
                width: Math.min(1140 * win.s, win.width - 80)
                x: (win.width - width) / 2
                y: Math.max(40, (win.height - height) / 2 - 40)
                radius: 32
                shadow: 10
                implicitHeight: col.implicitHeight + 56 + Mochi.border * 2 + shadow
                focus: true
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) root.open = false;
                    else if (event.key === Qt.Key_Q) root.closeSelected();
                    else if (event.key === Qt.Key_Right) root.step(1);
                    else if (event.key === Qt.Key_Left) root.step(-1);
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.commit();
                    else return;
                    event.accepted = true;
                }
                // Backup for the Hyprland release bind: Alt released while we have focus
                Keys.onReleased: event => {
                    if (event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr || !(event.modifiers & Qt.AltModifier)) {
                        root.commit(); event.accepted = true;
                    }
                }
                Component.onCompleted: forceActiveFocus()
                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    id: col
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 28 + Mochi.border }
                    spacing: 20
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: "switch window"
                            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 22; font.weight: Font.DemiBold
                        }
                        Text {
                            text: "hold alt · tab to move · release to switch · q closes"
                            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
                        }
                    }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 4
                        columnSpacing: 18
                        rowSpacing: 18
                        Repeater {
                            model: root.windows
                            delegate: Item {
                                id: tile
                                required property var modelData
                                required property int index
                                readonly property bool selected: root.sel === index
                                readonly property var entry: DesktopEntries.heuristicLookup(modelData.class)
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: face.height + (selected ? 6 : 0)

                                Rectangle { // hard shadow on the selected tile only (K05)
                                    visible: tile.selected
                                    y: 6; width: parent.width; height: face.height; radius: 24
                                    color: Mochi.ink
                                }
                                Rectangle {
                                    id: face
                                    width: parent.width
                                    height: tileCol.implicitHeight + 24
                                    radius: 24
                                    color: tile.selected ? Mochi.accent : (tileMouse.containsMouse ? Mochi.dough : Mochi.paper)
                                    border.width: Mochi.border; border.color: Mochi.ink
                                    ColumnLayout {
                                        id: tileCol
                                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                                        spacing: 6
                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 150 * win.s
                                            radius: 14
                                            color: Mochi.paper
                                            border.width: Mochi.border; border.color: Mochi.ink
                                            clip: true
                                            ClippingRectangle {
                                                anchors { fill: parent; margins: Mochi.border }
                                                radius: 11
                                                color: "transparent"
                                                ScreencopyView {
                                                    id: shot
                                                    anchors.fill: parent
                                                    captureSource: root.open ? root.toplevelFor(tile.modelData.address) : null
                                                    live: false
                                                }
                                                IconImage {
                                                    visible: !shot.hasContent
                                                    anchors.centerIn: parent
                                                    implicitSize: 56
                                                    source: Quickshell.iconPath(AppSearch.guessIcon(tile.modelData.class), "image-missing")
                                                }
                                            }
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Layout.topMargin: 4
                                            spacing: 8
                                            IconImage {
                                                implicitSize: 20
                                                source: Quickshell.iconPath(AppSearch.guessIcon(tile.modelData.class), "image-missing")
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: (tile.entry?.name ?? tile.modelData.class).toLowerCase()
                                                elide: Text.ElideRight
                                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold
                                            }
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: `${tile.modelData.title} · ${root.deskName(tile.modelData)}`
                                            elide: Text.ElideMiddle
                                            color: tile.selected ? Mochi.ink : Mochi.inkSoft
                                            font.family: Mochi.font; font.pixelSize: 13
                                        }
                                    }
                                }
                                MouseArea {
                                    id: tileMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { root.sel = tile.index; root.commit(); }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    GlobalShortcut {
        name: "altTabNext"
        description: "Mochi switcher: next window (Alt+Tab)"
        onPressed: root.step(1)
    }
    GlobalShortcut {
        name: "altTabPrev"
        description: "Mochi switcher: previous window (Alt+Shift+Tab)"
        onPressed: root.step(-1)
    }
    GlobalShortcut {
        name: "altTabCommit"
        description: "Mochi switcher: switch on Alt release"
        // a release bind can arrive as "pressed" or "released" depending on Hyprland; take either
        onPressed: root.commit()
        onReleased: root.commit()
    }
    GlobalShortcut {
        name: "altTabTabUp"
        description: "Mochi switcher: Tab released after Alt"
        onPressed: if (root.open) root.commit()
        onReleased: if (root.open) root.commit()
    }
    IpcHandler {
        target: "altTab"
        function next(): void { root.step(1) }
        function prev(): void { root.step(-1) }
        function commit(): void { root.commit() }
        function cancel(): void { root.open = false }
        function isOpen(): bool { return root.open }
        function selected(): string { return root.windows[root.sel]?.title ?? "" }
    }
}
