pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.modules.mochi
import qs.modules.mochi.xray

// F12 / F16 cards, top-right of the focused monitor. Exists only while there is something to
// show. Only the cards take clicks. Held opens show a 30 s countdown (no answer = denied).
Scope {
    LazyLoader {
        active: MochiGuard.asks.length > 0 || (MochiGuard.alerts.length > 0 && MochiGuard.cardMode !== "quiet")
        component: PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            WlrLayershell.namespace: "quickshell:mochiGuard"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; right: true }
            margins { top: 70; right: 24 }
            implicitWidth: 440
            implicitHeight: col.implicitHeight + 10
            color: "transparent"

            function ago(t) {
                const d = new Date(t * 1000);
                return Qt.locale("en_GB").toString(d, "h:mm ap").toLowerCase();
            }
            function title(a) {
                switch (a.kind) {
                case "trap": return `caught! ${a.prog} opened ${a.file}`;
                case "door": return `someone knocked on the fake door`;
                case "sense-file": return `${a.name} opened ${a.where} for the first time`;
                case "sense-dest": return `${a.name} talked to ${a.dest} for the first time`;
                case "sense-child": return `${a.name} started ${a.child} for the first time`;
                }
                return "mochi noticed something";
            }
            function sub(a) {
                switch (a.kind) {
                case "trap": return `${ago(a.time)} · started by ${a.parent}`;
                case "door": return `knocked from ${a.from} · ${ago(a.time)} · port ${a.port}`;
                case "sense-file": return `${ago(a.time)} · let through (nobody to ask)`;
                case "sense-dest": return `${ago(a.time)} · port ${a.port}`;
                case "sense-child": return `${ago(a.time)}`;
                }
                return "";
            }

            Column {
                id: col
                width: parent.width
                spacing: 10

                // held opens first (F16)
                Repeater {
                    model: MochiGuard.asks
                    delegate: Rectangle {
                        id: ask
                        required property var modelData
                        width: col.width
                        height: askCol.implicitHeight + 28
                        radius: 22
                        color: Mochi.paper
                        border.width: 3; border.color: Mochi.alert
                        ColumnLayout {
                            id: askCol
                            x: 16; y: 14; width: parent.width - 32
                            spacing: 6
                            Text {
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                text: `${ask.modelData.dojo ? "[dojo] " : ""}${ask.modelData.name} has never opened ${ask.modelData.where} before`
                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold
                            }
                            Text {
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                text: `frozen · nothing was read yet · ${Math.max(0, Math.ceil(ask.modelData.deadline - Date.now() / 1000))}s, then denied\n${ask.modelData.path}${ask.modelData.parent ? " · started by " + ask.modelData.parent : ""}`
                                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                            }
                            Row {
                                spacing: 8
                                OsButton { text: "allow once"; fill: Mochi.mint; onClicked: MochiGuard.answer(ask.modelData.id, "once") }
                                OsButton { text: "always allow"; onClicked: MochiGuard.answer(ask.modelData.id, "always") }
                                OsButton { text: "kill it"; fill: "#ffb3a7"; onClicked: MochiGuard.answer(ask.modelData.id, "kill") }
                            }
                        }
                    }
                }

                // catches and flags (F12)
                Repeater {
                    model: MochiGuard.cardMode === "quiet" ? [] : MochiGuard.alerts
                    delegate: Rectangle {
                        id: al
                        required property var modelData
                        readonly property bool red: modelData.kind === "trap" || modelData.kind === "door"
                        width: col.width
                        height: alCol.implicitHeight + 28
                        radius: 22
                        color: Mochi.paper
                        border.width: 3; border.color: red ? Mochi.alert : Mochi.ink
                        ColumnLayout {
                            id: alCol
                            x: 16; y: 14; width: parent.width - 32
                            spacing: 6
                            Text {
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                text: (al.modelData.dojo ? "[dojo] " : "") + win.title(al.modelData)
                                color: al.red ? Mochi.alert : Mochi.ink
                                font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold
                            }
                            Text {
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                text: win.sub(al.modelData) + (al.modelData.frozen ? " · frozen" : "")
                                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                            }
                            Row {
                                spacing: 8
                                OsButton {
                                    visible: (al.modelData.pid ?? 0) > 0
                                    text: al.modelData.frozen ? "let it go" : (al.modelData.kind === "trap" ? "freeze it" : "freeze app")
                                    fill: al.modelData.frozen ? Mochi.mint : "#ffb3a7"
                                    onClicked: al.modelData.frozen ? MochiGuard.thaw(al.modelData.pid) : MochiGuard.freeze(al.modelData.pid)
                                }
                                OsButton {
                                    visible: al.modelData.kind !== "door"
                                    text: "see in x-ray"
                                    onClicked: MochiXrayState.peek(15)
                                }
                                OsButton {
                                    visible: al.modelData.kind === "door"
                                    text: "show on radar"
                                    onClicked: MochiOs.open("radar", al.modelData.from)
                                }
                                OsButton { text: "ok"; onClicked: MochiGuard.dismiss(al.modelData) }
                            }
                        }
                    }
                }
            }
        }
    }
}
