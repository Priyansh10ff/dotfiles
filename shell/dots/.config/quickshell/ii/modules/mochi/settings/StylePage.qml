pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.modules.common.widgets
import qs.modules.mochi
import qs.modules.mochi.settings

// MOCHI-STYLE: how Mochi each app can look. The three switches from the schema on top, then
// every app with its level (full / themed / frame only) and a per-app switch. The list comes
// from `mochi-style-apps --list --json`, read only while this page is open.
ColumnLayout {
    id: page
    spacing: 12
    property var apps: []
    property string filter: ""
    property bool busy: false
    readonly property var shown: {
        const f = filter.trim().toLowerCase();
        return apps.filter(a => !f || a.name.toLowerCase().includes(f) || a.level.includes(f));
    }
    readonly property var counts: ({
        full: apps.filter(a => a.level === "full").length,
        themed: apps.filter(a => a.level === "themed").length,
        frame: apps.filter(a => a.level === "frame").length
    })
    function levelColor(l) { return l === "full" ? Mochi.mint : l === "themed" ? Mochi.butter : Mochi.dough; }

    // last known list first (instant), then the fresh one from the helper replaces it
    FileView {
        path: `${Quickshell.env("HOME")}/.local/state/mochi/app-style-list.json`
        onLoaded: { if (!page.apps.length) { try { page.apps = JSON.parse(text()); } catch (e) {} } }
    }
    Process {
        id: lister
        running: true
        command: ["mochi-style-apps", "--list", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { page.apps = JSON.parse(text); } catch (e) {} } }
    }
    Process {
        id: action
        onExited: { page.busy = false; lister.running = true; }
    }
    function act(cmd) { if (busy) return; busy = true; action.command = cmd; action.running = true; }

    Repeater {
        model: MochiSettingsState.schema.filter(s => s.group === "app styling")
        delegate: SettingRow { required property var modelData; item: modelData; Layout.fillWidth: true }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 4
        spacing: 12
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 40; radius: 20
            color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
            TextInput {
                id: fin
                anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                verticalAlignment: Text.AlignVCenter
                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15
                onTextChanged: page.filter = text
                Text { visible: !fin.text; anchors.verticalCenter: parent.verticalCenter; text: "find an app, or type full / themed / frame"; color: Mochi.inkSoft; font: fin.font }
            }
        }
        OsButton {
            text: page.busy ? "styling…" : "restyle all now"
            enabledLook: !page.busy
            onClicked: page.act(["mochi-style-apps", "--all"])
        }
    }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: page.apps.length
            ? `${page.counts.full} full · ${page.counts.themed} themed · ${page.counts.frame} frame only. frame only = the app draws itself; it still gets the mochi title bar, ink border, shadow and light mode.`
            : "looking at your apps…"
        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
    }
    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 8
        boundsBehavior: Flickable.StopAtBounds
        model: page.shown
        delegate: Rectangle {
            id: ar
            required property var modelData
            width: ListView.view.width
            implicitHeight: 62
            radius: 20
            color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
            opacity: modelData.optOut ? 0.6 : 1
            RowLayout {
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                spacing: 14
                Image {
                    Layout.preferredWidth: 34; Layout.preferredHeight: 34
                    sourceSize: Qt.size(34, 34)
                    source: Quickshell.iconPath(DesktopEntries.byId(ar.modelData.id)?.icon ?? "", "application-x-executable")
                }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0
                    Text { text: ar.modelData.name; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; elide: Text.ElideRight; Layout.fillWidth: true }
                    Text { text: ar.modelData.note; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
                }
                Rectangle {
                    implicitWidth: lv.implicitWidth + 16; implicitHeight: 22; radius: 11
                    color: page.levelColor(ar.modelData.level)
                    border.width: 1.5; border.color: Mochi.ink
                    Text { id: lv; anchors.centerIn: parent; text: ar.modelData.level === "frame" ? "frame only" : ar.modelData.level; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12 }
                }
                StyledSwitch {
                    // on = mochi styles this app; off = its recipe is reverted and it is skipped
                    checked: !ar.modelData.optOut
                    enabled: !page.busy
                    onClicked: page.act(["mochi-style-apps", "--app", ar.modelData.id, checked ? "on" : "off"])
                }
            }
        }
    }
}
