pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.modules.common.widgets
import qs.modules.mochi
import qs.modules.mochi.settings
import qs.modules.mochi.pocket

// MOCHI-OS-4 "phone" page: walk-away lock (F07) and pocket mochi (F08).
// Pick the paired phone, watch its live signal to choose a threshold, pair pocket mochi by QR.
Flickable {
    id: page
    contentHeight: col.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    property var devices: []
    property var live: null
    readonly property string device: MochiConfig.walkAwayDevice

    Process {
        id: lister
        running: true
        command: ["mochi-walkaway", "list"]
        stdout: StdioCollector { onStreamFinished: { try { page.devices = JSON.parse(text); } catch (e) { page.devices = []; } } }
    }
    Process {
        id: liveProc
        running: page.device !== "" && page.visible
        stdinEnabled: true
        command: ["mochi-walkaway", "live", page.device]
        onRunningChanged: if (!running) page.live = null
        stdout: SplitParser { onRead: line => { try { page.live = JSON.parse(line); } catch (e) {} } }
    }

    ColumnLayout {
        id: col
        width: page.width
        spacing: 12

        // ---- walk-away lock ----
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: wa.implicitHeight + 32
            radius: 22; color: Mochi.paper; border.width: Mochi.border; border.color: Mochi.ink
            ColumnLayout {
                id: wa
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
                spacing: 8
                Text { text: "walk-away lock · your phone is the key"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.DemiBold }
                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                    text: "pair your phone once in quick settings → bluetooth, then pick it here. the phone is only a second key: your password always works, and a stranger's phone does nothing." }
                Flow {
                    Layout.fillWidth: true; spacing: 8
                    Repeater {
                        model: page.devices
                        delegate: OsButton {
                            required property var modelData
                            text: modelData.name + (modelData.icon === "phone" ? "" : " (not a phone?)")
                            fill: page.device === modelData.addr ? Mochi.accent : Mochi.paper
                            onClicked: Quickshell.execDetached(["mochi-config", "set", "walkAway.device", JSON.stringify(page.device === modelData.addr ? "" : modelData.addr)])
                        }
                    }
                    Text { visible: page.devices.length === 0; text: "no paired bluetooth devices yet"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 }
                    OsButton { text: "refresh"; size: 12; onClicked: lister.running = true }
                }
                RowLayout {
                    visible: page.device !== ""
                    spacing: 12
                    Text { text: "live signal"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 }
                    Rectangle {
                        Layout.preferredWidth: 260; implicitHeight: 16; radius: 8; color: Mochi.dough; border.width: 2; border.color: Mochi.ink
                        Rectangle {
                            readonly property real v: page.live?.rssi ?? -110
                            x: 2; y: 2; height: parent.height - 4; radius: 6
                            width: Math.max(0, Math.min(1, (v + 100) / 60)) * (parent.width - 4)
                            color: v >= MochiConfig.walkAwayThreshold ? Mochi.mint : Mochi.alert
                        }
                        Rectangle {   // the threshold mark
                            x: 2 + Math.max(0, Math.min(1, (MochiConfig.walkAwayThreshold + 100) / 60)) * (parent.width - 4) - 1.5
                            y: -3; width: 3; height: parent.height + 6; color: Mochi.ink
                        }
                    }
                    Text {
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.DemiBold
                        text: !page.live ? "looking…" : page.live.adapter === false ? "bluetooth is off" : page.live.rssi !== null ? `${page.live.rssi} dBm` : page.live.connected ? "connected" : "not seen (is its bluetooth on?)"
                    }
                }
            }
        }
        Repeater {
            model: MochiSettingsState.schema.filter(s => s.group === "phone" && s.key.startsWith("walkAway."))
            delegate: SettingRow { required property var modelData; item: modelData; Layout.fillWidth: true }
        }

        // ---- pocket mochi ----
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 8
            implicitHeight: pk.implicitHeight + 32
            radius: 22; color: Mochi.paper; border.width: Mochi.border; border.color: Mochi.ink
            RowLayout {
                id: pk
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
                spacing: 16
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text { text: "pocket mochi · mochi rides in your phone"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.DemiBold }
                    Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                        text: MochiPocket.pairSvg
                            ? "scan this with the phone's camera (same wi-fi). the browser warns once that the page is \"not private\": that's mochi's own certificate, tap advanced → continue. then add the page to your home screen."
                            : "a little web page on your phone. while the laptop is locked it shows the battery; anything you send to mochi comes back when you open the laptop: links and notes to the clipboard, photos to ~/Downloads/Mochi. nothing from the phone ever runs." }
                    Repeater {
                        model: MochiPocket.phones
                        delegate: RowLayout {
                            id: ph
                            required property var modelData
                            spacing: 10
                            Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; color: Date.now() / 1000 - ph.modelData.seen < 30 ? Mochi.mint : Mochi.line; border.width: 1.5; border.color: Mochi.ink }
                            Text { text: ph.modelData.name; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15 }
                            OsButton { text: "forget"; size: 11; onClicked: MochiPocket.forget(ph.modelData.id) }
                        }
                    }
                    RowLayout {
                        spacing: 10
                        OsButton { text: MochiPocket.pairSvg ? "stop pairing" : "pair a phone"; fill: Mochi.accent; enabledLook: MochiConfig.pocket
                            onClicked: MochiPocket.pairSvg ? MochiPocket.unpair() : MochiPocket.pair() }
                        Text { text: MochiPocket.lastPaired ? `paired: ${MochiPocket.lastPaired}` : MochiPocket.error; color: MochiPocket.error ? Mochi.alert : Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
                    }
                }
                Image {
                    visible: MochiPocket.pairSvg !== ""
                    Layout.preferredWidth: 180; Layout.preferredHeight: 180
                    source: MochiPocket.pairSvg ? "data:image/svg+xml;utf8," + encodeURIComponent(MochiPocket.pairSvg) : ""
                    sourceSize: Qt.size(360, 360); smooth: false
                }
            }
        }
        Repeater {
            model: MochiSettingsState.schema.filter(s => s.group === "phone" && s.key.startsWith("pocket."))
            delegate: SettingRow { required property var modelData; item: modelData; Layout.fillWidth: true }
        }
    }
}
