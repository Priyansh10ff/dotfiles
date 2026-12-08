pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.modules.mochi

// F17: on the "hoodie" workspace, a dark tint over the wallpaper and the status chips at the
// top; the first-run notice; the "close the lab?" prompt. Nothing exists elsewhere.
Scope {
    Variants {
        model: Quickshell.screens
        delegate: Scope {
            id: scope
            required property var modelData
            readonly property var mon: HyprlandData.monitors.find(m => m.name === modelData.name) ?? null
            readonly property bool show: MochiConfig.hoodie && (mon?.activeWorkspace?.name ?? "") === "hoodie"

            LazyLoader { // dark tint: above the wallpaper, below windows
                active: scope.show
                component: PanelWindow {
                    screen: scope.modelData
                    WlrLayershell.namespace: "mochi-hoodie-tint"
                    WlrLayershell.layer: WlrLayer.Background
                    exclusionMode: ExclusionMode.Ignore
                    anchors { top: true; bottom: true; left: true; right: true }
                    mask: Region {}
                    color: "#2b2230"
                    Text {
                        anchors { left: parent.left; bottom: parent.bottom; margins: 40 }
                        text: "for practice labs, ctfs and systems you have permission to test"
                        color: "#8a7a86"; font.family: Mochi.font; font.pixelSize: 15
                    }
                }
            }
            LazyLoader { // chips
                active: scope.show || (MochiHoodie.noticeOpen && scope.modelData.name === Hyprland.focusedMonitor?.name)
                    || (MochiHoodie.confirm !== "" && scope.modelData.name === Hyprland.focusedMonitor?.name)
                component: PanelWindow {
                    id: win
                    screen: scope.modelData
                    WlrLayershell.namespace: "quickshell:mochiHoodie"
                    WlrLayershell.layer: WlrLayer.Top
                    WlrLayershell.keyboardFocus: MochiHoodie.noticeOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Ignore
                    anchors { top: true; left: true; right: true }
                    margins.top: 12
                    implicitHeight: col.implicitHeight + 20
                    color: "transparent"
                    mask: Region { item: col }
                    readonly property var st: MochiHoodie.st

                    ColumnLayout {
                        id: col
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 10
                        // first run
                        Rectangle {
                            visible: MochiHoodie.noticeOpen
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 560; implicitHeight: noticeCol.implicitHeight + 32
                            radius: 24; color: Mochi.paper; border.width: 3; border.color: Mochi.ink
                            focus: MochiHoodie.noticeOpen
                            Keys.onEscapePressed: MochiHoodie.noticeOpen = false
                            ColumnLayout {
                                id: noticeCol
                                x: 18; y: 16; width: parent.width - 36
                                spacing: 8
                                Text { text: "hoodie mode"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 22; font.weight: Font.DemiBold }
                                Text {
                                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                                    text: "a sealed lab with a few security tools, for your own systems, practice labs and CTFs only. it can't see your real files, and its traffic leaves only through the route you pick (tor by default, with a kill switch). the first start downloads a small arch image."
                                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15
                                }
                                Row { spacing: 8
                                    OsButton { text: "i accept: for my own systems, practice labs and ctfs"; fill: Mochi.mint; onClicked: MochiHoodie.accept() }
                                    OsButton { text: "not now"; onClicked: MochiHoodie.noticeOpen = false } }
                            }
                        }
                        // status chips (F17)
                        Flow {
                            visible: scope.show
                            Layout.alignment: Qt.AlignHCenter
                            Layout.maximumWidth: win.width - 80
                            spacing: 8
                            Repeater {
                                model: [
                                    { t: MochiHoodie.starting ? "starting the lab…" : win.st.up ? "isolated box" : "lab stopped", c: Mochi.mint },
                                    { t: `route: ${win.st.route}${win.st.route === "tor" ? (win.st.torUp ? "" : " (down)") : " (plain internet)"}`, c: win.st.route === "tor" ? Mochi.sky : Mochi.butter, a: "route" },
                                    { t: "vpn: add your VPN config here", c: Mochi.paper, a: "vpn" },
                                    { t: `mac address: ${win.st.mac}${win.st.mac === "real" ? " (switch: reconnects wi-fi)" : ""}`, c: win.st.mac === "random" ? Mochi.mint : Mochi.paper, a: "mac" },
                                    { t: `kill switch: ${win.st.route === "tor" ? "on" : "off"}`, c: win.st.route === "tor" ? Mochi.mint : "#ffb3a7" },
                                    { t: "your files: hidden", c: Mochi.mint },
                                    { t: "destroy lab", c: "#ffb3a7", a: "destroy" }
                                ]
                                delegate: OsButton {
                                    required property var modelData
                                    text: modelData.t; fill: modelData.c; size: 13
                                    onClicked: {
                                        switch (modelData.a) {
                                        case "route": MochiHoodie.confirm = win.st.route === "tor" ? "direct" : "tor"; break;
                                        case "mac": MochiHoodie.confirm = "mac"; break;
                                        case "destroy": MochiHoodie.confirm = "destroy"; break;
                                        case "vpn": Quickshell.execDetached(["xdg-open", `${Quickshell.env("HOME")}/.local/lib/mochi/hoodie/VPN.md`]); break;
                                        }
                                    }
                                }
                            }
                        }
                        Text {
                            visible: scope.show && MochiHoodie.error !== ""
                            Layout.alignment: Qt.AlignHCenter
                            text: MochiHoodie.error; color: Mochi.alert; font.family: Mochi.font; font.pixelSize: 13
                        }
                        // confirmations
                        Rectangle {
                            visible: MochiHoodie.confirm !== ""
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 520; implicitHeight: confCol.implicitHeight + 28
                            radius: 22; color: Mochi.paper; border.width: 3; border.color: Mochi.ink
                            ColumnLayout {
                                id: confCol
                                x: 16; y: 14; width: parent.width - 32
                                spacing: 8
                                Text {
                                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                                    text: ({
                                        direct: "switch the lab to direct? its traffic then goes straight to the internet from your real address, with no kill switch.",
                                        tor: "switch the lab back to tor? the lab restarts with only the tor route.",
                                        mac: win.st.mac === "real" ? "use a random wi-fi mac address? wi-fi reconnects now (a few seconds offline)." : "go back to the real mac address? wi-fi reconnects now.",
                                        destroy: "destroy the lab? the containers and everything in the lab home are deleted. ~/lab-share stays.",
                                        closed: "you closed the last lab window. destroy the lab, or keep it running?"
                                    })[MochiHoodie.confirm] ?? ""
                                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15
                                }
                                Row { spacing: 8
                                    OsButton {
                                        text: ({ direct: "use direct", tor: "use tor", mac: "switch", destroy: "destroy", closed: "destroy lab" })[MochiHoodie.confirm] ?? "ok"
                                        fill: "#ffb3a7"
                                        onClicked: {
                                            const c = MochiHoodie.confirm;
                                            if (c === "direct" || c === "tor") MochiHoodie.setRoute(c);
                                            else if (c === "mac") MochiHoodie.setMac(win.st.mac === "real");
                                            else MochiHoodie.destroy();
                                        }
                                    }
                                    OsButton { text: MochiHoodie.confirm === "closed" ? "keep running" : "cancel"; onClicked: MochiHoodie.confirm = "" } }
                            }
                        }
                    }
                }
            }
        }
    }
}
