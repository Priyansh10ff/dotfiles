pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.modules.mochi

// MOCHI-OS #23 X-ray overlay (board F09). Exists only while MochiXrayState.open (LazyLoader).
// One click-through overlay layer per monitor: dough tint, the active workspace's windows as
// dashed outlines labelled with app, process tree and memory, and on the right edge one card
// per network destination with a dotted wire from its window. Unexpected destinations (raw IP,
// unusual port, new for that app) are peach with a dashed alert wire. Tiny mochis ride the wires
// of connections that moved bytes in the last second.
Scope {
    LazyLoader {
        active: MochiXrayState.open
        component: Variants {
            model: Quickshell.screens
            delegate: PanelWindow {
                id: win
                required property var modelData
                screen: modelData
                WlrLayershell.namespace: "mochi-xray"
                WlrLayershell.layer: WlrLayer.Overlay
                // takes the keyboard while open so Esc can close it (one press opens, Esc closes)
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
                exclusionMode: ExclusionMode.Ignore
                anchors { top: true; bottom: true; left: true; right: true }
                color: "transparent"
                mask: Region {}
                Item {
                    anchors.fill: parent
                    focus: true
                    Keys.onEscapePressed: MochiXrayState.hide()
                }

                readonly property real u: Math.min(width / 2048, height / 1280) * 1.0  // 1 at his 2048x1280 logical
                readonly property var mon: HyprlandData.monitors.find(m => m.name === modelData.name) ?? null
                readonly property var wins: {
                    if (!mon) return [];
                    const ws = mon.activeWorkspace?.id;
                    return HyprlandData.windowList
                        .filter(w => w.workspace?.id === ws && w.mapped !== false && !w.hidden && w.size[0] > 40)
                        .sort((a, b) => b.focusHistoryID - a.focusHistoryID)       // focused one drawn last (on top)
                        .map(w => ({ pid: w.pid, cls: w["class"] ?? "", x: w.at[0] - mon.x, y: w.at[1] - mon.y, w: w.size[0], h: w.size[1] }));
                }
                readonly property var info: MochiXrayState.data.windows ?? {}
                readonly property var cardRight: 28 * u
                readonly property real cardW: 300 * u
                readonly property real cardH: 58 * u
                readonly property real cardGap: 12 * u
                readonly property int maxCards: Math.max(1, Math.floor((height - 200 * u) / (cardH + cardGap)))
                readonly property var dests: {
                    const pids = wins.map(w => w.pid);
                    return (MochiXrayState.data.dests ?? []).filter(d => pids.includes(d.pid))
                        .sort((a, b) => (b.unexpected.length > 0) - (a.unexpected.length > 0));   // alerts first
                }
                readonly property var shown: dests.slice(0, maxCards)
                readonly property real cardX: width - cardW - cardRight
                readonly property real cardsTop: Math.max(70 * u, (height - shown.length * (cardH + cardGap)) / 2)

                function fmtMem(b) {
                    if (!b) return "";
                    const mb = b / 1048576;
                    return mb >= 1024 ? `${(mb / 1024).toFixed(1)} gb` : `${Math.round(mb)} mb`;
                }
                function appName(w) {
                    const e = DesktopEntries.heuristicLookup(w.cls);
                    return ((e?.name ?? w.cls) || "window").toLowerCase();
                }
                readonly property real labelW: 250 * u
                function winOf(pid) { return wins.find(w => w.pid === pid); }

                // clock for the travelling mochis (30 fps; only exists while open)
                property real t: 0
                Timer { interval: 33; repeat: true; running: true; onTriggered: win.t = (win.t + 0.033 / 1.6) % 1 }

                Item {
                id: body
                anchors.fill: parent
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: 140 } }

                // see-through tint with the board's dot texture
                Rectangle { anchors.fill: parent; color: Mochi.dough; opacity: 0.82 }
                Canvas {
                    anchors.fill: parent; opacity: 0.6
                    onPaint: {
                        const c = getContext("2d");
                        c.fillStyle = "rgba(120,80,60,0.10)";
                        const step = 8 * win.u;
                        for (let y = step / 2; y < height; y += step)
                            for (let x = step / 2; x < width; x += step) c.fillRect(x, y, 1.4, 1.4);
                    }
                }

                // windows: dashed outlines
                Repeater {
                    model: win.wins
                    delegate: Item {
                        id: wbox
                        required property var modelData
                        readonly property var inf: win.info[String(modelData.pid)]
                        x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
                        Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 18 * win.u; color: Qt.rgba(1, 0.98, 0.96, 0.55) }
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: Mochi.ink; strokeWidth: 3; fillColor: "transparent"
                                strokeStyle: ShapePath.DashLine; dashPattern: [4, 3]
                                PathRectangle { x: 1.5; y: 1.5; width: wbox.width - 3; height: wbox.height - 3; radius: 18 * win.u }
                            }
                        }
                        // label card
                        Rectangle {
                            x: 18 * win.u; y: 18 * win.u
                            width: Math.min(wbox.width - 36 * win.u, win.labelW)
                            height: labelCol.implicitHeight + 20 * win.u
                            radius: 14 * win.u
                            color: Mochi.paper
                            border.width: 3; border.color: Mochi.ink
                            Column {
                                id: labelCol
                                x: 14 * win.u; y: 10 * win.u
                                spacing: 2 * win.u
                                Text {
                                    width: win.labelW - 28 * win.u; elide: Text.ElideRight
                                    text: `<b>${win.appName(wbox.modelData)}</b>${wbox.inf ? " · " + win.fmtMem(wbox.inf.mem) : ""}`
                                    textFormat: Text.StyledText
                                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17 * win.u
                                }
                                Repeater {
                                    model: wbox.inf?.tree ?? []
                                    delegate: Text {
                                        required property var modelData
                                        width: win.labelW - 28 * win.u; elide: Text.ElideRight
                                        text: `└ ${modelData[0]}${modelData[1] > 1 ? " ×" + modelData[1] : ""}`
                                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 * win.u
                                    }
                                }
                            }
                        }
                    }
                }

                // wires (under the cards)
                Repeater {
                    model: win.shown
                    delegate: Item {
                        id: wire
                        required property var modelData
                        required property int index
                        anchors.fill: parent
                        readonly property var w: win.winOf(modelData.pid)
                        readonly property bool alert: modelData.unexpected.length > 0
                        // from the window's label card (right edge, spread down it) to the card's left middle
                        readonly property int nth: win.shown.slice(0, index).filter(d => d.pid === modelData.pid).length
                        readonly property real x0: w ? Math.min(w.x + 18 * win.u + Math.min(w.w - 36 * win.u, win.labelW), win.cardX - 60 * win.u) : 0
                        readonly property real y0: w ? w.y + 18 * win.u + 22 * win.u + (nth % 6) * 14 * win.u : 0
                        readonly property real x3: win.cardX
                        readonly property real y3: win.cardsTop + index * (win.cardH + win.cardGap) + win.cardH / 2
                        readonly property real x1: x0 + (x3 - x0) * 0.5
                        readonly property real x2: x0 + (x3 - x0) * 0.5
                        visible: w !== undefined
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: wire.alert ? Mochi.alert : Mochi.ink
                                strokeWidth: wire.alert ? 3 : 2.5
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                strokeStyle: ShapePath.DashLine
                                dashPattern: wire.alert ? [3, 2] : [0.01, 2.4]
                                startX: wire.x0; startY: wire.y0
                                PathCubic { x: wire.x3; y: wire.y3; control1X: wire.x1; control1Y: wire.y0; control2X: wire.x2; control2Y: wire.y3 }
                            }
                        }
                        Rectangle { // socket dot on the window edge
                            x: wire.x0 - 5; y: wire.y0 - 5; width: 10; height: 10; radius: 5
                            color: wire.alert ? Mochi.alert : Mochi.ink
                        }
                        // packet mochis
                        Repeater {
                            model: wire.modelData.active ? 2 : 0
                            delegate: MochiSvg {
                                required property int index
                                readonly property real tt: (win.t + index * 0.5 + wire.index * 0.13) % 1
                                readonly property real mt: 1 - tt
                                width: 22 * win.u; height: 18 * win.u
                                x: mt * mt * mt * wire.x0 + 3 * mt * mt * tt * wire.x1 + 3 * mt * tt * tt * wire.x2 + tt * tt * tt * wire.x3 - width / 2
                                y: mt * mt * mt * wire.y0 + 3 * mt * mt * tt * wire.y0 + 3 * mt * tt * tt * wire.y3 + tt * tt * tt * wire.y3 - height * 0.8
                                svg: `<svg xmlns="http://www.w3.org/2000/svg" width="44" height="36" viewBox="0 0 44 36"><path d="M4 32 C 2 14 12 4 22 4 C 32 4 42 14 40 32 C 30 35 14 35 4 32 Z" fill="${wire.alert ? "#ffb3a7" : "#fffaf5"}" stroke="#4a3530" stroke-width="3.5"/><circle cx="16" cy="20" r="2.4" fill="#4a3530"/><circle cx="28" cy="20" r="2.4" fill="#4a3530"/></svg>`
                            }
                        }
                    }
                }

                // destination cards
                Repeater {
                    model: win.shown
                    delegate: Rectangle {
                        id: card
                        required property var modelData
                        required property int index
                        readonly property bool alert: modelData.unexpected.length > 0
                        readonly property bool raw: modelData.unexpected.includes("raw ip")
                        x: win.cardX
                        y: win.cardsTop + index * (win.cardH + win.cardGap)
                        width: win.cardW; height: win.cardH
                        radius: 16 * win.u
                        color: alert ? "#ffb3a7" : Mochi.mint
                        border.width: 3; border.color: Mochi.ink
                        Column {
                            anchors { left: parent.left; leftMargin: 14 * win.u; right: parent.right; rightMargin: 12 * win.u; verticalCenter: parent.verticalCenter }
                            spacing: 1
                            Text {
                                width: parent.width; elide: Text.ElideMiddle
                                text: card.raw ? `[unknown server] ${card.modelData.ip}` : card.modelData.key.replace(/:\d+$/, "")
                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16 * win.u; font.weight: Font.DemiBold
                            }
                            Text {
                                width: parent.width; elide: Text.ElideRight
                                readonly property int p: card.modelData.port
                                readonly property string proto: p === 443 ? "https" : p === 80 ? "http" : p === 53 ? "dns" : p === 22 ? "ssh" : `port ${p}`
                                readonly property string why: card.modelData.unexpected.includes("new") ? " · new for this app" : ""
                                text: `${card.modelData.country} · ${proto}${why}`
                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 * win.u
                            }
                        }
                    }
                }
                Text { // overflow
                    visible: win.dests.length > win.shown.length
                    x: win.cardX; y: win.cardsTop + win.shown.length * (win.cardH + win.cardGap)
                    text: `+${win.dests.length - win.shown.length} more`
                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 * win.u
                }

                // bottom chip
                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 26 * win.u }
                    width: chipText.implicitWidth + 36 * win.u; height: 40 * win.u; radius: height / 2
                    color: Mochi.ink
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: MochiXrayState.helperFailed ? "x-ray helper stopped · outlines only"
                            : win.wins.length === 0 ? "no windows here · esc to close"
                            : "esc or super + alt + x and the desktop is back to normal"
                        color: Mochi.paper; font.family: Mochi.font; font.pixelSize: 15 * win.u; font.weight: Font.Medium
                    }
                }
                }
            }
        }
    }
}
