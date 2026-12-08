pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.mochi.menu
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.modules.mochi

// MOCHI-WIN: draws MochiMenu (#7: paper card, ink border, hard shadow, hover = accent pill), the
// "clear all recents" dialog (#2), the snap layout picker (#5) and the display picker (#10); all
// unloaded while closed.
Scope {
    LazyLoader {
        active: MochiMenu.shown
        component: PanelWindow {
            id: win
            readonly property var mon: Hyprland.monitors.values.find(m => m.focused) ?? Hyprland.focusedMonitor
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            WlrLayershell.namespace: "quickshell:mochiMenu"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            property int sel: -1
            property int armed: -1                     // item waiting for its confirm click
            readonly property var items: MochiMenu.items
            function activatable(i) { const it = items[i]; return it && !it.sep && !it.header && !it.disabled; }
            function step(d) {
                let i = sel;
                for (let n = 0; n < items.length; n++) {
                    i = (i + d + items.length) % items.length;
                    if (activatable(i)) { sel = i; return; }
                }
            }
            function run(i) {
                const it = items[i];
                if (!activatable(i)) return;
                if (it.confirm && armed !== i) { armed = i; sel = i; return; }
                MochiMenu.close();
                try { it.action?.(); } catch (e) { console.warn("[MochiMenu]", e); }
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onPressed: MochiMenu.close()
            }
            Item {
                id: box
                focus: true
                readonly property real lx: MochiMenu.px - (win.screen?.x ?? 0)
                readonly property real ly: MochiMenu.py - (win.screen?.y ?? 0)
                x: Math.max(8, Math.min(win.width - width - 8, lx))
                y: MochiMenu.corner === "above" ? Math.max(8, ly - height)
                   : Math.max(8, Math.min(win.height - height - 8, ly))
                width: Math.max(230, col.implicitWidth + 16)
                height: col.implicitHeight + 16 + Mochi.shadowSmall
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Escape) MochiMenu.close();
                    else if (e.key === Qt.Key_Down) win.step(1);
                    else if (e.key === Qt.Key_Up) win.step(-1);
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.run(win.sel);
                    e.accepted = true;
                }
                Rectangle { y: Mochi.shadowSmall; width: parent.width; height: parent.height - Mochi.shadowSmall; radius: 22; color: Mochi.ink }
                Rectangle {
                    width: parent.width; height: parent.height - Mochi.shadowSmall
                    radius: 22; color: Mochi.paper
                    border.width: Mochi.border; border.color: Mochi.ink
                    MouseArea { anchors.fill: parent }
                }
                ColumnLayout {
                    id: col
                    x: 8; y: 8
                    width: parent.width - 16
                    spacing: 2
                    Repeater {
                        model: win.items
                        delegate: Item {
                            id: row
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            implicitWidth: Math.max(label.implicitWidth + hint.implicitWidth + 52, 200)
                            implicitHeight: modelData.sep ? 12 : modelData.header ? 28 : 38
                            Rectangle {
                                visible: !!row.modelData.sep
                                anchors.centerIn: parent
                                width: parent.width - 20; height: 2; radius: 1
                                color: Mochi.ink; opacity: 0.18
                            }
                            Rectangle {
                                visible: !row.modelData.sep && !row.modelData.header
                                anchors.fill: parent
                                radius: height / 2
                                color: win.armed === row.index ? Mochi.butter
                                     : (win.sel === row.index && win.activatable(row.index)) ? Mochi.accent : "transparent"
                            }
                            Text {
                                id: label
                                visible: !row.modelData.sep
                                anchors { left: parent.left; leftMargin: row.modelData.header ? 12 : 16; verticalCenter: parent.verticalCenter }
                                text: win.armed === row.index ? (row.modelData.confirm ?? "") : (row.modelData.header ?? row.modelData.label ?? "")
                                color: row.modelData.disabled || row.modelData.header ? Mochi.inkSoft : Mochi.ink
                                font.family: Mochi.font
                                font.pixelSize: row.modelData.header ? 13 : 15
                                font.weight: row.modelData.header ? Font.Medium : (win.armed === row.index ? Font.DemiBold : Font.Normal)
                                elide: Text.ElideMiddle
                                width: Math.min(implicitWidth, 360)
                            }
                            Text {
                                id: hint
                                visible: !!row.modelData.hint && !row.modelData.sep
                                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                                text: row.modelData.hint ?? ""
                                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: win.activatable(row.index)
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: win.sel = row.index
                                onClicked: win.run(row.index)
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- "clear all recents": tick boxes first, then clear ----
    LazyLoader {
        active: MochiRecents.askOpen
        component: PanelWindow {
            id: dlg
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            WlrLayershell.namespace: "quickshell:mochiClearRecents"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            property var ticked: MochiRecents.lists.reduce((o, l) => { o[l.id] = l.defaultOn; return o; }, ({}))
            property string done: ""
            Rectangle { anchors.fill: parent; color: Mochi.ink; opacity: 0.25 }
            MouseArea { anchors.fill: parent; onClicked: MochiRecents.askOpen = false }
            Item {
                anchors.centerIn: parent
                width: 520; height: card.height + Mochi.shadowLarge
                focus: true
                Keys.onEscapePressed: MochiRecents.askOpen = false
                Rectangle { y: Mochi.shadowLarge; width: parent.width; height: card.height; radius: Mochi.radiusCard; color: Mochi.ink }
                Rectangle {
                    id: card
                    width: parent.width; height: dcol.implicitHeight + 56
                    radius: Mochi.radiusCard; color: Mochi.paper
                    border.width: Mochi.border; border.color: Mochi.ink
                    MouseArea { anchors.fill: parent }
                    ColumnLayout {
                        id: dcol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 28 }
                        spacing: 6
                        Text { text: "clear recents"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 24; font.weight: Font.DemiBold }
                        Text {
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                            text: "tick what to forget. files themselves are never deleted. the memory book, wardrobe, friends, named devices and sixth sense are not recents and stay."
                            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
                        }
                        Item { implicitHeight: 6 }
                        Repeater {
                            model: MochiRecents.lists
                            delegate: RowLayout {
                                id: tick
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 12
                                MochiCheckBox {
                                    checked: dlg.ticked[tick.modelData.id] ?? false
                                    onToggled: { const t = Object.assign({}, dlg.ticked); t[tick.modelData.id] = !t[tick.modelData.id]; dlg.ticked = t; }
                                }
                                Text { text: tick.modelData.label; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; Layout.fillWidth: true }
                            }
                        }
                        Item { implicitHeight: 8 }
                        RowLayout {
                            spacing: 12
                            MochiButton { text: "clear ticked"; onClicked: { MochiRecents.clear(Object.keys(dlg.ticked).filter(k => dlg.ticked[k])); dlg.done = "cleared"; closeLater.start(); } }
                            MochiButton { text: "cancel"; kind: "secondary"; onClicked: MochiRecents.askOpen = false }
                            Text { text: dlg.done; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 }
                        }
                    }
                }
            }
            Timer { id: closeLater; interval: 900; onTriggered: MochiRecents.askOpen = false }
        }
    }

    // ---- #5 snap layouts (Super+Z) ----
    LazyLoader {
        active: MochiWinKeys.layoutOpen
        component: PickerWindow {
            title: "snap layouts"
            hint: "1 - 4 or click · esc closes · arranges this workspace's windows, most recent first"
            onCancel: MochiWinKeys.layoutOpen = false
            options: [
                { id: "halves", label: "halves", key: Qt.Key_1, cells: [[0, 0, .5, 1], [.5, 0, .5, 1]] },
                { id: "bigTwo", label: "one big + two", key: Qt.Key_2, cells: [[0, 0, .6, 1], [.6, 0, .4, .5], [.6, .5, .4, .5]] },
                { id: "columns", label: "three columns", key: Qt.Key_3, cells: [[0, 0, 1 / 3, 1], [1 / 3, 0, 1 / 3, 1], [2 / 3, 0, 1 / 3, 1]] },
                { id: "quarters", label: "four quarters", key: Qt.Key_4, cells: [[0, 0, .5, .5], [.5, 0, .5, .5], [0, .5, .5, .5], [.5, .5, .5, .5]] }
            ]
            onPicked: id => MochiWinKeys.layout(id)
        }
    }

    // ---- #10 displays (Super+P) ----
    LazyLoader {
        active: MochiWinKeys.displaysOpen
        component: PickerWindow {
            title: "displays"
            hint: MochiWinKeys.external ? `${MochiWinKeys.internal?.name} + ${MochiWinKeys.external.name} · 1 - 4 or click · esc closes`
                                        : "no second screen connected · esc closes"
            enabledAll: MochiWinKeys.external !== null
            onCancel: MochiWinKeys.displaysOpen = false
            options: [
                { id: "pc", label: "pc screen only", key: Qt.Key_1, screens: [1, 0] },
                { id: "duplicate", label: "duplicate", key: Qt.Key_2, screens: [1, 1], same: true },
                { id: "extend", label: "extend", key: Qt.Key_3, screens: [1, 1] },
                { id: "second", label: "second screen only", key: Qt.Key_4, screens: [0, 1] }
            ]
            onPicked: id => MochiWinKeys.display(id)
        }
    }
}
