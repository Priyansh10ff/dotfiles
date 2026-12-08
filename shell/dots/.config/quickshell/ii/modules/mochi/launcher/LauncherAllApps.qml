pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.mochi
import qs.modules.mochi.menu
import qs.modules.mochi.settings

// MOCHI-WIN #1: "all apps" tab (Super+R). A–Z with letter headers and a letter strip; typing
// filters. The search box is also a run box: an app name, a shell command (detached; in kitty
// when it needs a terminal; ">" forces kitty), a path (default app) or a link (browser).
// Up at the top of the list recalls the run history, down goes back.
Item {
    id: root
    property string query: ""
    property bool active: false
    signal done()
    signal setQuery(string text)

    property int sel: 0                 // -1 = the run row
    property int histIdx: -1
    property bool fromHistory: false

    readonly property var all: AppSearch.list
        .filter(e => !e.noDisplay)
        .map(e => ({ id: e.id, name: e.name, icon: e.icon, entry: e, letter: /^[a-z]/i.test(e.name) ? e.name[0].toUpperCase() : "#" }))
        .sort((a, b) => a.letter === b.letter ? a.name.localeCompare(b.name) : a.letter === "#" ? 1 : b.letter === "#" ? -1 : a.letter.localeCompare(b.letter))
    readonly property string q: query.trim()
    readonly property var items: {
        if (!q || q.startsWith(">")) return q ? [] : all;
        const l = q.toLowerCase();
        return all.filter(a => a.name.toLowerCase().includes(l) || a.id.toLowerCase().includes(l)
                          || (a.entry.genericName ?? "").toLowerCase().includes(l))
                  .sort((a, b) => (b.name.toLowerCase().startsWith(l) - a.name.toLowerCase().startsWith(l)));
    }
    readonly property var letters: [...new Set(all.map(a => a.letter))]

    // what Enter does with the typed text
    readonly property var plan: {
        const t = q;
        if (!t) return null;
        if (t.startsWith(">")) return { kind: "term", label: `run in kitty: ${t.slice(1).trim()}`, arg: t.slice(1).trim() };
        if (/^(~|\/|\.\/)/.test(t)) return { kind: "path", label: `open ${t}`, arg: t };
        if (/^(https?|ftp):\/\//i.test(t) || /^www\./i.test(t) || /^[\w-]+(\.[\w-]+)*\.[a-z]{2,}(:\d+)?(\/\S*)?$/i.test(t))
            return { kind: "url", label: `open in the browser: ${t}`, arg: /^[a-z]+:\/\//i.test(t) ? t : "https://" + t };
        const exact = all.find(a => a.name.toLowerCase() === t.toLowerCase() || a.id.toLowerCase() === t.toLowerCase());
        if (exact) return { kind: "app", label: `open ${exact.name}`, app: exact };
        const bin = t.split(/\s+/)[0];
        return { kind: "cmd", label: needsTerminal(bin) ? `run in kitty: ${t}` : `run: ${t}`, arg: t, term: needsTerminal(bin) };
    }
    readonly property var tuiApps: ["htop", "btop", "top", "nvim", "vim", "vi", "nano", "micro", "less", "more", "man", "ssh",
        "python", "python3", "ipython", "node", "bash", "zsh", "fish", "sh", "mc", "ranger", "yazi", "nnn", "lf", "ncdu", "tmux",
        "screen", "sudo", "pacman", "paru", "yay", "journalctl", "watch", "nmtui", "ping", "bluetoothctl", "nvtop", "cava", "lazygit"]
    function needsTerminal(bin) { return tuiApps.includes(bin); }

    onQueryChanged: {
        if (fromHistory) { fromHistory = false; } else histIdx = -1;
        sel = q && (items.length === 0 || (plan && plan.kind !== "cmd")) ? -1 : 0;
        list.positionViewAtBeginning();
    }
    onActiveChanged: if (active) { sel = 0; histIdx = -1; }

    function launch(a) {
        if (q) MochiRecents.addRun(q);
        root.done();
        a.entry.execute();
    }
    function run() {
        const p = plan;
        if (!p) return;
        MochiRecents.addRun(q);
        root.done();
        if (p.kind === "app") { p.app.entry.execute(); return; }
        if (p.kind === "term" || (p.kind === "cmd" && p.term)) {
            Quickshell.execDetached(["kitty", "--hold", "sh", "-c", p.arg]);
        } else if (p.kind === "path") {
            Quickshell.execDetached(["sh", "-c", 'p="$1"; case "$p" in "~"*) p="$HOME${p#\\~}";; esac; xdg-open "$p"', "sh", p.arg]);
        } else if (p.kind === "url") {
            Quickshell.execDetached(["xdg-open", p.arg]);
        } else {
            // detached; a missing command says so instead of failing silently
            Quickshell.execDetached(["sh", "-c", 'eval "$1"; s=$?; [ $s -eq 127 ] && notify-send -a mochi "run" "couldn\'t find: $1"; exit 0', "sh", p.arg]);
        }
    }
    function activate() {
        if (sel === -1 || items.length === 0) run();
        else if (items[sel]) launch(items[sel]);
    }
    function recall(step) {
        const h = MochiRecents.runs;
        const n = histIdx + step;
        if (n < -1 || n >= h.length) return;
        histIdx = n;
        fromHistory = true;
        root.setQuery(n === -1 ? "" : h[n]);
    }
    function menuFor(a) {
        const pinned = TaskbarApps.isPinned(a.id);
        const items = [
            { label: "open", action: () => root.launch(a) },
            { label: pinned ? "unpin from taskbar" : "pin to taskbar", action: () => TaskbarApps.togglePin(a.id) }
        ];
        if (MochiConfig.bubble) items.push({ label: "open in a bubble", action: () => { root.done(); MochiOs.open("bubble", { app: a.id }); } });
        items.push({ label: "open file location", action: () => {
            root.done();
            Quickshell.execDetached(["sh", "-c", 'for d in "$HOME/.local/share/applications" "$HOME/.local/share/flatpak/exports/share/applications" /var/lib/flatpak/exports/share/applications /usr/share/applications; do [ -f "$d/$1.desktop" ] && exec dolphin --select "$d/$1.desktop"; done', "sh", a.id]);
        } });
        items.push({ sep: true });
        items.push({ label: "uninstall…", hint: "apps manager", action: () => { root.done(); MochiSettingsState.show("apps", a.name); } });
        MochiMenu.open(items);
    }

    function handleKey(e) {
        const n = items.length;
        if (e.key === Qt.Key_Up) {
            if (histIdx >= 0 || (!q && sel <= 0) || sel === -1) { recall(1); return true; }
            if (sel === 0 && q) { sel = -1; return true; }
            sel = Math.max(0, sel - 1); list.positionViewAtIndex(sel, ListView.Contain); return true;
        }
        if (e.key === Qt.Key_Down) {
            if (histIdx >= 0) { recall(-1); return true; }
            sel = Math.min(n - 1, sel + 1); list.positionViewAtIndex(sel, ListView.Contain); return true;
        }
        if (e.key === Qt.Key_PageDown) { sel = Math.min(n - 1, sel + 8); list.positionViewAtIndex(sel, ListView.Contain); return true; }
        if (e.key === Qt.Key_PageUp) { sel = Math.max(0, sel - 8); list.positionViewAtIndex(sel, ListView.Contain); return true; }
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { activate(); return true; }
        if (e.key === Qt.Key_Menu && sel >= 0 && items[sel]) { menuFor(items[sel]); return true; }
        return false;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        // run row: what Enter does with the text
        Rectangle {
            visible: root.q !== ""
            Layout.fillWidth: true
            implicitHeight: 46
            radius: 16
            color: root.sel === -1 ? Mochi.butter : runMouse.containsMouse ? Mochi.dough : "transparent"
            border.width: root.sel === -1 ? Mochi.border : 0; border.color: Mochi.ink
            RowLayout {
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                spacing: 12
                Text { text: ({ term: ">_", cmd: ">_", path: "/", url: "www", app: "↵" })[root.plan?.kind] ?? ">_"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold; Layout.preferredWidth: 34 }
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: root.plan?.label ?? ""; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16 }
                Text { text: root.histIdx >= 0 ? `history ${root.histIdx + 1}/${MochiRecents.runs.length}` : "enter"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
            }
            MouseArea { id: runMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.run() }
        }

        RowLayout { // MOCHI-WIN #2: the run history and its clear
            visible: !root.q && MochiRecents.runs.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: 14; Layout.rightMargin: 14
            Text { text: `run history: ${MochiRecents.runs.length} (↑ at the top recalls it)`; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
            Item { Layout.fillWidth: true }
            Text {
                text: "clear"; color: rhm.containsMouse ? Mochi.ink : Mochi.inkSoft
                font.family: Mochi.font; font.pixelSize: 13; font.underline: rhm.containsMouse
                MouseArea { id: rhm; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MochiRecents.clear(["run"]) }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: root.items
                boundsBehavior: Flickable.StopAtBounds
                section.property: root.q ? "" : "letter"
                section.criteria: ViewSection.FullString
                section.delegate: Item {
                    required property string section
                    width: ListView.view.width; height: 34
                    Text { anchors { left: parent.left; leftMargin: 14; bottom: parent.bottom; bottomMargin: 4 }
                        text: parent.section; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.DemiBold }
                    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 40; bottomMargin: 12 } height: 2; radius: 1; color: Mochi.line }
                }
                delegate: Rectangle {
                    id: ar
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    height: 44
                    radius: 16
                    color: root.sel === index ? Mochi.butter : am.containsMouse ? Mochi.dough : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        spacing: 14
                        IconImage { implicitSize: 26; source: Quickshell.iconPath(ar.modelData.icon || AppSearch.guessIcon(ar.modelData.id), "application-x-executable") }
                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: ar.modelData.name; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16 }
                        Text { visible: TaskbarApps.isPinned(ar.modelData.id); text: "pinned"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
                    }
                    MouseArea {
                        id: am
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onEntered: root.sel = ar.index
                        onClicked: m => m.button === Qt.RightButton ? root.menuFor(ar.modelData) : root.launch(ar.modelData)
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: root.items.length === 0 && root.q !== ""
                    text: "no app called that. enter runs it as a command."
                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15
                }
            }
            // letter strip
            Column {
                visible: !root.q
                Layout.alignment: Qt.AlignTop
                spacing: 0
                Repeater {
                    model: root.letters
                    delegate: Rectangle {
                        id: lt
                        required property string modelData
                        readonly property bool here: (root.items[root.sel]?.letter ?? "") === modelData
                        width: 26; height: Math.min(22, (list.height) / Math.max(1, root.letters.length))
                        radius: 8
                        color: here ? Mochi.accent : lm.containsMouse ? Mochi.dough : "transparent"
                        Text { anchors.centerIn: parent; text: lt.modelData; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12; font.weight: lt.here ? Font.DemiBold : Font.Normal }
                        MouseArea {
                            id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { const i = root.items.findIndex(a => a.letter === lt.modelData); if (i >= 0) { root.sel = i; list.positionViewAtIndex(i, ListView.Beginning); } }
                        }
                    }
                }
            }
        }
    }
}
