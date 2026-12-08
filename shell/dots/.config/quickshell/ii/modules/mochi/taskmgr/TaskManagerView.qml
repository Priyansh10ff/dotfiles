pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common.widgets
import qs.modules.mochi
import qs.modules.mochi.taskmgr
import qs.modules.mochi.dashboard

// MOCHI-WIN: contents of the TaskManagerView window (kept apart so it can be screenshotted offscreen)
Item {
    id: view
    Rectangle { anchors.fill: parent; color: Mochi.dough }
    readonly property var s: MochiTaskManagerState.sample
    property string sortKey: "cpu"
    property bool sortDesc: true
    property string query: ""
    property real now: Date.now()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: view.now = Date.now() }
    function human(b) {
        const u = ["B", "KB", "MB", "GB", "TB"]; let i = 0;
        while (b >= 1024 && i < 4) { b /= 1024; i++; }
        return (i ? b.toFixed(b < 10 ? 1 : 0) : Math.round(b)) + " " + u[i];
    }
    readonly property var rows: {
        const q = query.trim().toLowerCase();
        const order = { app: 0, background: 1, system: 2 };
        const k = sortKey, dir = sortDesc ? -1 : 1;
        return MochiTaskManagerState.groups
            .filter(g => !q || g.name.toLowerCase().includes(q) || (g.title ?? "").toLowerCase().includes(q) || (g.cmd ?? "").toLowerCase().includes(q))
            .sort((a, b) => (order[a.kind] - order[b.kind]) || (k === "name" ? dir * a.name.localeCompare(b.name) : dir * (a[k] - b[k])));
    }

    Item {
        anchors { fill: parent; margins: 24 }
        focus: true
        Keys.onEscapePressed: MochiTaskManagerState.open = false
        Keys.onPressed: e => { if (e.text && /^\w$/.test(e.text) && !search.activeFocus && MochiTaskManagerState.tab === "apps") { search.forceActiveFocus(); search.text += e.text; e.accepted = true; } }
        ColumnLayout {
            anchors.fill: parent
            spacing: 16
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                MochiSvg { Layout.preferredWidth: 46; Layout.preferredHeight: 40; svg: MochiArt.awake }
                Text { text: "task manager"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 28; font.weight: Font.DemiBold }
                Item { implicitWidth: 18 }
                MochiPills {
                    options: ["apps", "performance", "startup"]
                    labels: ({ apps: "apps and processes" })
                    current: MochiTaskManagerState.tab
                    onPicked: o => MochiTaskManagerState.tab = o
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    visible: MochiTaskManagerState.tab === "apps"
                    implicitWidth: 260; implicitHeight: 40; radius: 20
                    color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
                    TextInput {
                        id: search
                        anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                        verticalAlignment: Text.AlignVCenter
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15
                        onTextChanged: view.query = text
                        Text { visible: !search.text; anchors.verticalCenter: parent.verticalCenter; text: "search"; color: Mochi.inkSoft; font: search.font }
                    }
                }
            }
            // ---- the card ----
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Rectangle { anchors.fill: parent; anchors.topMargin: Mochi.shadowLarge; radius: Mochi.radiusCard; color: Mochi.ink }
                Rectangle {
                    id: card
                    anchors { fill: parent; bottomMargin: Mochi.shadowLarge }
                    radius: Mochi.radiusCard; color: Mochi.paper
                    border.width: Mochi.border; border.color: Mochi.ink
                    Text {
                        anchors.centerIn: parent
                        visible: !view.s
                        text: "listening to the computer…"
                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 16
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !!view.s?.error
                        text: view.s?.error ?? ""
                        color: Mochi.alert; font.family: Mochi.font; font.pixelSize: 16
                    }
                    Loader { anchors { fill: parent; margins: 22 } active: MochiTaskManagerState.tab === "apps" && !!view.s && !view.s.error; sourceComponent: appsTab }
                    Loader { anchors { fill: parent; margins: 22 } active: MochiTaskManagerState.tab === "performance" && !!view.s && !view.s.error; sourceComponent: perfTab }
                    Loader { anchors { fill: parent; margins: 22 } active: MochiTaskManagerState.tab === "startup"; sourceComponent: startTab }
                }
            }
        }
    }

    // ================= apps and processes =================
    Component {
        id: appsTab
        ColumnLayout {
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 14; Layout.rightMargin: 14
                spacing: 0
                Repeater {
                    model: [{ k: "name", t: "name", w: -1 }, { k: "cpu", t: "cpu", w: 90 }, { k: "mem", t: "memory", w: 110 },
                            { k: "disk", t: "disk", w: 100 }, { k: "net", t: "network", w: 90 }, { k: "", t: "", w: 150 }]
                    delegate: Text {
                        required property var modelData
                        Layout.fillWidth: modelData.w < 0
                        Layout.preferredWidth: modelData.w < 0 ? -1 : modelData.w
                        horizontalAlignment: modelData.w < 0 ? Text.AlignLeft : Text.AlignRight
                        text: modelData.t + (view.sortKey === modelData.k && modelData.k ? (view.sortDesc ? " ↓" : " ↑") : "")
                        color: view.sortKey === modelData.k ? Mochi.ink : Mochi.inkSoft
                        font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.DemiBold
                        MouseArea {
                            anchors.fill: parent
                            enabled: !!parent.modelData.k && parent.modelData.k !== "net"
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: { if (view.sortKey === parent.modelData.k) view.sortDesc = !view.sortDesc; else { view.sortKey = parent.modelData.k; view.sortDesc = parent.modelData.k !== "name"; } }
                        }
                    }
                }
            }
            ListView {
                id: list
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: view.rows
                section.property: "kind"
                section.delegate: Text {
                    required property string section
                    topPadding: 10; bottomPadding: 4; leftPadding: 14
                    text: ({ app: "apps", background: "your background processes", system: "system (not yours, read-only)" })[section] ?? section
                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13; font.weight: Font.DemiBold
                }
                delegate: Rectangle {
                    id: gr
                    required property var modelData
                    readonly property bool sys: modelData.kind === "system"
                    readonly property real endedAt: MochiTaskManagerState.ending[modelData.key] ?? 0
                    readonly property bool offerForce: endedAt > 0 && view.now - endedAt > 3000
                    width: ListView.view.width
                    implicitHeight: 52
                    radius: 18
                    color: hov.containsMouse && !sys ? Mochi.dough : "transparent"
                    opacity: sys ? 0.55 : 1
                    MouseArea { id: hov; anchors.fill: parent; hoverEnabled: true }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        spacing: 0
                        Image {
                            Layout.preferredWidth: 28; Layout.preferredHeight: 28; Layout.rightMargin: 12
                            sourceSize: Qt.size(28, 28)
                            source: Quickshell.iconPath(gr.modelData.kind === "app" ? AppSearch.guessIcon(gr.modelData.cls) : "application-x-executable", "application-x-executable")
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: gr.modelData.name + (gr.modelData.pids.length > 1 ? `  (${gr.modelData.pids.length})` : ""); color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15 }
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; visible: text !== ""; text: gr.modelData.title ?? ""; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
                        }
                        Text { Layout.preferredWidth: 90; horizontalAlignment: Text.AlignRight; text: gr.modelData.cpu.toFixed(1) + "%"; color: gr.modelData.cpu > 25 ? Mochi.alert : Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 }
                        Text { Layout.preferredWidth: 110; horizontalAlignment: Text.AlignRight; text: view.human(gr.modelData.mem); color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 }
                        Text { Layout.preferredWidth: 100; horizontalAlignment: Text.AlignRight; text: gr.sys ? "—" : view.human(gr.modelData.disk) + "/s"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 }
                        Text { Layout.preferredWidth: 90; horizontalAlignment: Text.AlignRight; text: "—"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 }
                        Item {
                            Layout.preferredWidth: 150; implicitHeight: 34
                            OsButton {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                visible: !gr.sys && (hov.containsMouse || gr.endedAt > 0)
                                size: 13
                                text: gr.offerForce ? "force quit" : gr.endedAt > 0 ? "closing…" : "end task"
                                fill: gr.offerForce ? Mochi.alert : Mochi.paper
                                onClicked: gr.offerForce ? MochiTaskManagerState.forceQuit(gr.modelData) : MochiTaskManagerState.endTask(gr.modelData)
                            }
                        }
                    }
                }
            }
            Text {
                Layout.leftMargin: 14
                text: `${MochiTaskManagerState.groups.filter(g => g.kind === "app").length} apps · ${view.s?.procs.length ?? 0} processes · network per app needs root, the total is on performance`
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
            }
        }
    }

    // ================= performance =================
    Component {
        id: perfTab
        GridLayout {
            columns: 2
            rowSpacing: 18; columnSpacing: 18
            Repeater {
                model: [
                    { k: "cpu", t: "cpu", v: () => view.s.cpu / 100, big: () => Math.round(view.s.cpu) + "%", sub: () => `${view.s.cores} threads`, max: 100, fill: Mochi.accent },
                    { k: "mem", t: "memory", v: () => view.s.mem.pct / 100, big: () => Math.round(view.s.mem.pct) + "%", sub: () => `${view.human(view.s.mem.used)} of ${view.human(view.s.mem.total)}`, max: 100, fill: Mochi.butter },
                    { k: "disk", t: "disk", v: () => view.s.disk.used / view.s.disk.total, big: () => view.human(view.s.disk.read + view.s.disk.write) + "/s", sub: () => `read ${view.human(view.s.disk.read)}/s · write ${view.human(view.s.disk.write)}/s · ring = space used, ${view.human(view.s.disk.total - view.s.disk.used)} free`, max: 0, fill: Mochi.mint },
                    { k: "net", t: "network", v: () => Math.min(1, (view.s.net.rx + view.s.net.tx) / (1024 * 1024 * 5)), big: () => view.human(view.s.net.rx + view.s.net.tx) + "/s", sub: () => `down ${view.human(view.s.net.rx)}/s · up ${view.human(view.s.net.tx)}/s`, max: 0, fill: Mochi.sky }
                ]
                delegate: Rectangle {
                    id: pc
                    required property var modelData
                    Layout.fillWidth: true; Layout.fillHeight: true
                    radius: 22; color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
                    RowLayout {
                        anchors { fill: parent; margins: 18 }
                        spacing: 18
                        MochiRing { implicitWidth: 104; implicitHeight: 104; value: pc.modelData.v(); fill: pc.modelData.fill; label: pc.modelData.k === "disk" ? Math.round(view.s.disk.used / view.s.disk.total * 100) + "%" : pc.modelData.big().length < 6 ? pc.modelData.big() : "" }
                        ColumnLayout {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            spacing: 4
                            RowLayout {
                                Text { text: pc.modelData.t; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.DemiBold }
                                Item { Layout.fillWidth: true }
                                Text { text: pc.modelData.big(); color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18 }
                            }
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: pc.modelData.sub(); color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
                            MochiGraph { Layout.fillWidth: true; Layout.fillHeight: true; values: MochiTaskManagerState.hist[pc.modelData.k]; max: pc.modelData.max; fill: pc.modelData.fill; slots: MochiTaskManagerState.histLen }
                            Text { text: "last 60 seconds"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 11 }
                        }
                    }
                }
            }
            Text {
                Layout.columnSpan: 2
                text: (view.s.gpu.length ? "nvidia: " + view.s.gpu.map(g => g.state === "suspended" ? "asleep (saving power)" : "awake").join(", ") : "no nvidia gpu")
                      + "  · read from sysfs only, so looking never wakes it"
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
            }
        }
    }

    // ================= startup =================
    Component {
        id: startTab
        ColumnLayout {
            spacing: 8
            Component.onCompleted: MochiTaskManagerState.loadStartup()
            Text { text: "what starts when you log in. switches are on your own entries only; end-4's lines are shown read-only."; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: MochiTaskManagerState.startup
                section.property: "where"
                section.delegate: Text {
                    required property string section
                    topPadding: 10; bottomPadding: 4; leftPadding: 6
                    text: section; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13; font.weight: Font.DemiBold
                }
                delegate: Rectangle {
                    id: sr
                    required property var modelData
                    width: ListView.view.width; implicitHeight: 56; radius: 18
                    color: Mochi.paper; border.width: 2; border.color: Mochi.line
                    RowLayout {
                        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                        spacing: 12
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Text { text: sr.modelData.name; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15 }
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: sr.modelData.detail; color: Mochi.inkSoft; font.family: Mochi.monoFont; font.pixelSize: 11 }
                        }
                        Text { visible: !sr.modelData.own; text: "read-only"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
                        StyledSwitch {
                            enabled: sr.modelData.own
                            checked: sr.modelData.on
                            onClicked: MochiTaskManagerState.setStartup(sr.modelData, checked)
                        }
                    }
                }
            }
        }
    }
}
