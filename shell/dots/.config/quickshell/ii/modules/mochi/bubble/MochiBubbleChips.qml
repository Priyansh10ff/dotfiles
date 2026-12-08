pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.modules.mochi

// #28: a small "bubble" chip on each bubbled window of the visible workspace (click: its
// permission panel), and a card when a bubble's app closes: pop or keep. Loaded only while a
// bubble is running or waiting for that answer.
Scope {
    LazyLoader {
        active: MochiConfig.bubble && (MochiBubbles.running.length > 0 || MochiBubbles.ended.length > 0)
        component: Variants {
            model: Quickshell.screens
            delegate: PanelWindow {
                id: win
                required property var modelData
                screen: modelData
                WlrLayershell.namespace: "quickshell:mochiBubble"
                WlrLayershell.layer: WlrLayer.Top
                exclusionMode: ExclusionMode.Ignore
                anchors { top: true; bottom: true; left: true; right: true }
                color: "transparent"
                mask: Region { item: chipsLayer; Region { item: endCard } }
                readonly property var mon: HyprlandData.monitors.find(m => m.name === modelData.name) ?? null
                readonly property var chips: {
                    if (!mon) return [];
                    const out = [];
                    for (const r of MochiBubbles.running)
                        for (const a of r.windows ?? []) {
                            const w = HyprlandData.windowList.find(x => x.address === a);
                            if (w && w.workspace?.id === mon.activeWorkspace?.id)
                                out.push({ name: r.name, x: w.at[0] - mon.x + 14, y: w.at[1] - mon.y - 14 });
                        }
                    return out;
                }
                Item {
                    id: chipsLayer
                    anchors.fill: parent
                    Repeater {
                        model: win.chips
                        delegate: Rectangle {
                            required property var modelData
                            x: modelData.x; y: Math.max(4, modelData.y)
                            width: t.implicitWidth + 24; height: 26; radius: 13
                            color: Mochi.sky; border.width: 2.5; border.color: Mochi.ink
                            Text { id: t; anchors.centerIn: parent; text: "bubble"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MochiOs.open("bubble", parent.modelData.name) }
                        }
                    }
                }
                Rectangle {
                    id: endCard
                    readonly property var r: MochiBubbles.ended[0] ?? null
                    visible: r !== null && win.modelData.name === (Hyprland.focusedMonitor?.name ?? "")
                    anchors { right: parent.right; bottom: parent.bottom; margins: 28 }
                    width: 420; height: visible ? endCol.implicitHeight + 28 : 0
                    radius: 22; color: Mochi.paper; border.width: 3; border.color: Mochi.ink
                    ColumnLayout {
                        id: endCol
                        x: 16; y: 14; width: parent.width - 32
                        spacing: 6
                        Text {
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                            text: endCard.r ? (endCard.r.failed ? `${endCard.r.title} didn't start in its bubble` : `${endCard.r.title} closed. pop the bubble?`) : ""
                            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                            text: endCard.r?.failed ? (endCard.r.hint ? `it probably needs: ${endCard.r.hint}` : "some apps need a hole or two. open its panel to allow network or a folder.")
                                : "pop throws away everything it did inside (its home and any glass pipe captures). keep saves it for next time."
                            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                        }
                        Row {
                            spacing: 8
                            OsButton { text: "pop"; fill: Mochi.sky; onClicked: MochiBubbles.pop(endCard.r.name) }
                            OsButton { text: "keep for next time"; onClicked: MochiBubbles.keep(endCard.r.name) }
                            OsButton { visible: endCard.r?.failed ?? false; text: "holes"; onClicked: { MochiOs.open("bubble", endCard.r.name); MochiBubbles.keep(endCard.r.name); } }
                        }
                    }
                }
            }
        }
    }
}
