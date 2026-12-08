pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.modules.mochi
import qs.modules.mochi.settings
import qs.modules.mochi.taskmgr

// MOCHI-WIN #9: every app with icon, name, source and size. Flatpak user apps can be removed
// after a confirm; pacman/AUR apps open kitty with a preview and the command for you to type.
// Protected packages (and anything whose removal would take one) only say why.
ColumnLayout {
    id: page
    spacing: 12
    property var apps: []
    property string sortBy: "name"
    property string filter: MochiSettingsState.appsFilter
    property string busy: ""
    property var note: ({})            // id -> text shown under the row
    property string confirmId: ""
    readonly property var shown: {
        const f = filter.trim().toLowerCase();
        const l = apps.filter(a => !f || a.name.toLowerCase().includes(f) || a.pkg.toLowerCase().includes(f));
        return sortBy === "size" ? l.slice().sort((a, b) => b.size - a.size) : l;
    }
    function human(b) {
        if (!b) return "";
        const u = ["B", "KB", "MB", "GB"]; let i = 0;
        while (b >= 1024 && i < 3) { b /= 1024; i++; }
        return (i ? b.toFixed(b < 10 ? 1 : 0) : b) + " " + u[i];
    }
    function setNote(id, t) { const n = Object.assign({}, note); n[id] = t; note = n; }
    Process {
        id: lister
        running: true
        command: ["mochi-apps", "list"]
        stdout: StdioCollector { onStreamFinished: { try { page.apps = JSON.parse(text); } catch (e) {} } }
    }
    Process {
        id: action
        property string forId: ""
        stdout: StdioCollector {
            onStreamFinished: {
                let r = {};
                try { r = JSON.parse(text); } catch (e) {}
                page.busy = "";
                if (action.command[1] === "flatpak-remove") {
                    page.setNote(action.forId, r.ok ? "removed" : "could not remove it");
                    if (r.ok) lister.running = true;
                } else if (!r.ok) {
                    page.setNote(action.forId, r.why === "protected" ? "protected: part of the system, end-4 or mochi"
                        : (r.blocked?.length ? `removing it would also take ${r.blocked.join(", ")} (protected)` : (r.why || "pacman refused")));
                } else page.setNote(action.forId, "kitty is open with the preview. nothing is removed until you type it.");
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 40; radius: 20
            color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
            TextInput {
                id: fin
                anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                verticalAlignment: Text.AlignVCenter
                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15
                text: MochiSettingsState.appsFilter
                onTextChanged: page.filter = text
                Text { visible: !fin.text; anchors.verticalCenter: parent.verticalCenter; text: "find an app"; color: Mochi.inkSoft; font: fin.font }
            }
        }
        Text { text: "sort"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 }
        MochiPills { options: ["name", "size"]; current: page.sortBy; onPicked: o => page.sortBy = o }
        OsButton { text: "startup apps"; onClicked: { MochiTaskManagerState.show("startup"); } }
    }
    Text {
        Layout.fillWidth: true
        text: page.apps.length ? `${page.apps.length} apps · ${page.human(page.apps.reduce((s, a) => s + a.size, 0))}` : "reading the app list…"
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
            implicitHeight: 62 + (page.note[modelData.id] ? 22 : 0)
            radius: 20
            color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
            RowLayout {
                anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 14; rightMargin: 14; topMargin: 11 }
                spacing: 14
                Image {
                    Layout.preferredWidth: 36; Layout.preferredHeight: 36
                    sourceSize: Qt.size(36, 36)
                    source: Quickshell.iconPath(ar.modelData.icon, "application-x-executable")
                }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0
                    Text { text: ar.modelData.name; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; elide: Text.ElideRight; Layout.fillWidth: true }
                    Text { text: ar.modelData.pkg || "your own launcher entry"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
                }
                Rectangle {
                    implicitWidth: srcT.implicitWidth + 16; implicitHeight: 22; radius: 11
                    color: ar.modelData.source === "flatpak" ? Mochi.sky : ar.modelData.source === "aur" ? Mochi.butter : ar.modelData.source === "pacman" ? Mochi.mint : Mochi.dough
                    Text { id: srcT; anchors.centerIn: parent; text: ar.modelData.source; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12 }
                }
                Text { Layout.preferredWidth: 70; horizontalAlignment: Text.AlignRight; text: page.human(ar.modelData.size); color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 }
                OsButton {
                    Layout.preferredWidth: 120
                    readonly property bool canFlat: ar.modelData.source === "flatpak" && ar.modelData.flatpakUser
                    readonly property bool canPac: (ar.modelData.source === "pacman" || ar.modelData.source === "aur") && !ar.modelData.protected
                    enabledLook: (canFlat || canPac) && page.busy === ""
                    fill: page.confirmId === ar.modelData.id ? Mochi.alert : Mochi.paper
                    text: ar.modelData.protected ? "protected" : ar.modelData.source === "local" ? "—"
                        : ar.modelData.source === "flatpak" && !ar.modelData.flatpakUser ? "system flatpak"
                        : page.confirmId === ar.modelData.id ? "sure? click" : "uninstall"
                    onClicked: {
                        if (!enabledLook) return;
                        if (canFlat) {
                            if (page.confirmId !== ar.modelData.id) { page.confirmId = ar.modelData.id; return; }
                            page.confirmId = ""; page.busy = ar.modelData.id; action.forId = ar.modelData.id;
                            action.command = ["mochi-apps", "flatpak-remove", ar.modelData.pkg]; action.running = true;
                        } else {
                            page.busy = ar.modelData.id; action.forId = ar.modelData.id;
                            action.command = ["mochi-apps", "terminal", ar.modelData.pkg]; action.running = true;
                        }
                    }
                }
            }
            Text {
                visible: !!page.note[ar.modelData.id]
                anchors { left: parent.left; leftMargin: 64; bottom: parent.bottom; bottomMargin: 8 }
                text: page.note[ar.modelData.id] ?? ""
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
            }
        }
    }
}
