pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.mochi
import qs.modules.mochi.menu

// K02 launcher with N03 tabs: apps · clipboard · emoji. Replaces end-4's Overview
// (search) and keeps its IPC target and global shortcuts: Super opens apps,
// Super+V the clipboard tab, Super+. the emoji tab. Tab / Ctrl+Tab switch tabs.
// App results come from end-4's LauncherSearch service (apps, "=" maths, "$" command, "?" web).
Scope {
    id: scope

    readonly property var pinnedIds: [
        { id: "kitty", label: "kitty", tile: Mochi.ink },
        { id: "com.microsoft.VSCode", label: "code", tile: "#9cc7f0" },
        { id: "com.brave.Browser", label: "brave", tile: Mochi.accent },
        { id: "com.anthropic.Claude", label: "claude", tile: Mochi.butter },
        { id: "com.spotify.Client", label: "spotify", tile: Mochi.mint },
        { id: "org.kde.dolphin", label: "files", tile: Mochi.paper },
    ]

    // recent files: MochiRecents reads ~/.local/share/recently-used.xbel (MOCHI-WIN: clearable, hidden with "don't keep recents")
    readonly property var recentFiles: MochiRecents.recentFiles.slice(0, 3)

    function close() { GlobalStates.overviewOpen = false; }

    readonly property var tabs: MochiConfig.allApps ? ["apps", "all apps", "clipboard", "emoji"] : ["apps", "clipboard", "emoji"]
    property string tab: "apps"
    property string pendingTab: "" // set by the clipboard/emoji shortcuts just before opening
    function switchTab(step) {
        const i = scope.tabs.indexOf(scope.tab);
        scope.setTab(scope.tabs[(i + step + scope.tabs.length) % scope.tabs.length]);
    }
    function setTab(t) {
        if (scope.tab === t) return;
        scope.tab = t;
        input.text = "";
        win.sel = 0;
        input.forceActiveFocus();
    }
    function openTab(t) {
        if (GlobalStates.overviewOpen) {
            if (scope.tab === t) scope.close();
            else scope.setTab(t);
            return;
        }
        scope.pendingTab = t;
        GlobalStates.overviewOpen = true;
    }

    PanelWindow {
        id: win
        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(win.screen)
        visible: GlobalStates.overviewOpen && (Hyprland.focusedMonitor?.id === monitor?.id)
        WlrLayershell.namespace: "quickshell:overview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }

        property int sel: 0
        readonly property string query: input.text
        readonly property bool searching: scope.tab === "apps" && query.length > 0
        // OS-2: mochi tools show up in search too ("radar", "dojo", ...)
        readonly property var mochiTools: [
            { p: "radar", name: "radar · who's on my wi-fi", on: MochiConfig.radar },
            { p: "sense", name: "sixth sense · who touched my secrets", on: MochiConfig.sixthSense },
            { p: "trap", name: "trap mochi · bait files and fake door", on: MochiConfig.trap },
            { p: "bubble", name: "bubbles · run an app sealed off", on: MochiConfig.bubble },
            { p: "taste", name: "tasting room · try a file safely", on: MochiConfig.tastingRoom },
            { p: "dojo", name: "dojo · test my defences", on: MochiConfig.dojo },
            { p: "friends", name: "friends · visit, send a file, throw an app", on: MochiConfig.link }
        ]
        readonly property var toolResults: {
            const q = query.trim().toLowerCase();
            if (q.length < 3) return [];
            return mochiTools.filter(t => t.on && t.name.includes(q)).map(t => ({
                type: "mochi", name: t.name, verb: "open", iconType: 0, iconName: "",
                execute: () => t.p === "friends" ? Quickshell.execDetached(["sh", "-c", "qs ipc -c ii call mochiDashboard open && qs ipc -c ii call mochiDashboard tab friends"]) : MochiOs.open(t.p)
            }));
        }
        // MOCHI-WIN #8: files rank below apps (at most 5), from the private index (mochi-files)
        property var fileResults: []
        readonly property bool fileQuery: searching && MochiConfig.fileSearch && query.trim().length >= 2 && !/^[=$?>:\/!]/.test(query.trim())
        readonly property var results: searching ? (toolResults.concat(LauncherSearch.results ?? [])).slice(0, 7).concat(fileQuery ? fileResults : []) : []
        readonly property int count: searching ? results.length : scope.pinnedIds.length + scope.recentFiles.length

        onVisibleChanged: {
            if (visible) {
                scope.tab = scope.pendingTab.length > 0 ? scope.pendingTab : "apps";
                scope.pendingTab = "";
                input.text = "";
                sel = 0;
                input.forceActiveFocus();
            }
        }
        onQueryChanged: {
            if (scope.tab === "apps") LauncherSearch.query = query;
            sel = 0;
            fileResults = [];
            if (fileQuery) fileDebounce.restart();
        }
        Timer { id: fileDebounce; interval: 300; onTriggered: { if (win.fileQuery) { fileProc.running = false; fileProc.q = win.query.trim(); fileProc.command = ["mochi-files", "search", fileProc.q]; fileProc.running = true; } } }
        Process {
            id: fileProc
            property string q: ""
            stdout: StdioCollector {
                onStreamFinished: {
                    if (fileProc.q !== win.query.trim()) return;
                    const home = Quickshell.env("HOME");
                    const ql = fileProc.q.toLowerCase();
                    const rank = p => {
                        const name = p.split("/").pop().toLowerCase();
                        const rel = p.slice(home.length + 1);
                        return (rel.split("/").some(x => x.startsWith(".")) ? 100 : 0) + (name.startsWith(ql) ? 0 : 20) + rel.split("/").length;
                    };
                    const lines = text.split("\n").filter(l => l.startsWith(home + "/")).sort((a, b) => rank(a) - rank(b)).slice(0, 5);
                    win.fileResults = lines.map(path => {
                        const name = path.split("/").pop();
                        return { type: "file", path: path, name: name, dir: path.slice(0, path.length - name.length - 1).replace(home, "~"),
                                 iconType: 2, iconName: scope.fileIcon(name), verb: "open" };
                    });
                }
            }
        }

        function activate(i, folder) {
            if (searching) {
                const r = results[i];
                if (!r) return;
                MochiRecents.addSearch(query);
                scope.close();
                if (r.type === "file") Quickshell.execDetached(folder ? ["dolphin", "--select", r.path] : ["xdg-open", r.path]);
                else r.execute();
                return;
            }
            if (i < scope.pinnedIds.length) {
                const e = DesktopEntries.byId(scope.pinnedIds[i].id) ?? DesktopEntries.heuristicLookup(scope.pinnedIds[i].id);
                scope.close();
                e?.execute();
            } else {
                const f = scope.recentFiles[i - scope.pinnedIds.length];
                scope.close();
                if (f) Quickshell.execDetached(folder ? ["dolphin", "--select", f.path] : ["xdg-open", f.path]);
            }
        }

        // Dim the desktop; click outside the card closes
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(74 / 255, 53 / 255, 48 / 255, 0.22)
            MouseArea { anchors.fill: parent; onClicked: scope.close() }
        }

        // Peeking mochi, sitting on the card's top edge (drawn behind the card)
        MochiSvg {
            svg: MochiArt.peek
            x: card.x + 520 + Mochi.border
            y: card.y - 66
            width: 120
            height: 80
        }

        Rectangle { // hard shadow
            x: card.x; y: card.y + 10
            width: card.width; height: card.height
            radius: card.radius
            color: Mochi.ink
        }

        Rectangle {
            id: card
            width: 680
            // apps (K02) fits its content; clipboard and emoji (N03) are a fixed 700px card
            height: scope.tab === "apps" ? col.implicitHeight + 52 + Mochi.border * 2 : 700
            x: (parent.width - width) / 2
            y: parent.height * 0.155
            radius: 32
            color: Mochi.paper
            border.width: Mochi.border
            border.color: Mochi.ink
            MouseArea { anchors.fill: parent } // swallow clicks

            ColumnLayout {
                id: col
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 26 + Mochi.border }
                height: scope.tab === "apps" ? implicitHeight : card.height - 2 * (26 + Mochi.border)
                spacing: scope.tab === "apps" ? 20 : 14

                // Tabs (N03): active = accent
                Row {
                    spacing: 8
                    Repeater {
                        model: scope.tabs
                        delegate: Rectangle {
                            id: tabChip
                            required property string modelData
                            readonly property bool on: scope.tab === modelData
                            implicitWidth: tabLabel.implicitWidth + 32 + Mochi.border * 2
                            implicitHeight: tabLabel.implicitHeight + 16 + Mochi.border * 2
                            radius: 18
                            color: on ? Mochi.accent : tabMouse.containsMouse ? Mochi.dough : "transparent"
                            border.width: Mochi.border
                            border.color: Mochi.ink
                            Text {
                                id: tabLabel
                                anchors.centerIn: parent
                                text: tabChip.modelData
                                color: Mochi.ink
                                font.family: Mochi.font
                                font.pixelSize: 15
                                font.weight: tabChip.on ? Font.DemiBold : Font.Normal
                            }
                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: scope.setTab(tabChip.modelData)
                            }
                        }
                    }
                }

                // Search pill
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 58
                    radius: 29
                    color: "#ffffff"
                    border.width: Mochi.border
                    border.color: Mochi.ink
                    RowLayout {
                        anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
                        spacing: 12
                        MochiSvg {
                            svg: MochiArt.svg(24, 24, `<circle cx="11" cy="11" r="7" fill="none" stroke="#4a3530" stroke-width="2.5"/><path d="M20 20l-4-4" stroke="#4a3530" stroke-width="2.5" stroke-linecap="round"/>`)
                            Layout.preferredWidth: 22
                            Layout.preferredHeight: 22
                        }
                        TextInput {
                            id: input
                            Layout.fillWidth: true
                            color: Mochi.ink
                            font.family: Mochi.font
                            font.pixelSize: 19
                            selectByMouse: true
                            selectionColor: Mochi.accent
                            selectedTextColor: Mochi.ink
                            clip: true
                            Text {
                                visible: input.text.length === 0
                                text: scope.tab === "clipboard" ? "search clipboard"
                                    : scope.tab === "emoji" ? "search emoji"
                                    : scope.tab === "all apps" ? "an app, a command, a path or a link"
                                    : "type to search apps, files, math…"
                                color: Mochi.inkSoft
                                font: input.font
                            }
                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Escape) { scope.close(); event.accepted = true; }
                                else if (event.key === Qt.Key_Backtab
                                    || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                                    scope.switchTab(-1); event.accepted = true; // Shift+Tab
                                } else if (event.key === Qt.Key_Tab) { scope.switchTab(1); event.accepted = true; } // Tab, Ctrl+Tab
                                else if (scope.tab === "clipboard") { event.accepted = clipboardTab.handleKey(event); }
                                else if (scope.tab === "emoji") { event.accepted = emojiTab.handleKey(event); }
                                else if (scope.tab === "all apps") { event.accepted = allAppsTab.handleKey(event); }
                                else if (event.key === Qt.Key_Down) {
                                    win.sel = Math.min(win.count - 1, win.sel + 1); event.accepted = true;
                                } else if (event.key === Qt.Key_Up) {
                                    win.sel = Math.max(0, win.sel - 1); event.accepted = true;
                                } else if (!win.searching && event.key === Qt.Key_Right) {
                                    win.sel = Math.min(win.count - 1, win.sel + 1); event.accepted = true;
                                } else if (!win.searching && event.key === Qt.Key_Left) {
                                    win.sel = Math.max(0, win.sel - 1); event.accepted = true;
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    win.activate(win.sel, (event.modifiers & Qt.ControlModifier) !== 0); event.accepted = true;
                                } else if (event.key === Qt.Key_R && (event.modifiers & Qt.ControlModifier) && MochiConfig.fileSearch) {
                                    Quickshell.execDetached(["mochi-files", "index"]); event.accepted = true; // refresh the file index now
                                }
                            }
                        }
                    }
                }

                // Pinned grid (empty query)
                ColumnLayout {
                    visible: scope.tab === "apps" && !win.searching
                    Layout.fillWidth: true
                    spacing: 10
                    SectionLabel { text: "pinned" }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 6
                        columnSpacing: 12
                        Repeater {
                            model: scope.pinnedIds
                            delegate: Rectangle {
                                id: pin
                                required property var modelData
                                required property int index
                                readonly property var entry: DesktopEntries.byId(modelData.id) ?? DesktopEntries.heuristicLookup(modelData.id)
                                Layout.fillWidth: true
                                implicitHeight: 104
                                radius: 18
                                color: win.sel === index || pinMouse.containsMouse ? Mochi.dough : "transparent"
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 52; height: 52; radius: 16
                                        color: pin.modelData.tile
                                        border.width: Mochi.border
                                        border.color: Mochi.ink
                                        IconImage {
                                            anchors.centerIn: parent
                                            implicitSize: 30
                                            source: Quickshell.iconPath(AppSearch.guessIcon(pin.modelData.id), "image-missing")
                                        }
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: pin.modelData.label
                                        color: Mochi.ink
                                        font.family: Mochi.font
                                        font.pixelSize: 14
                                        font.weight: Font.Medium
                                    }
                                }
                                MouseArea {
                                    id: pinMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    onClicked: m => {
                                        if (m.button === Qt.RightButton && MochiConfig.bubble) { scope.close(); MochiOs.open("bubble", { app: pin.modelData.id }); }
                                        else win.activate(pin.index);
                                    }
                                }
                            }
                        }
                    }
                }

                // Recent files + quick maths hint (empty query)
                ColumnLayout {
                    visible: scope.tab === "apps" && !win.searching
                    Layout.fillWidth: true
                    spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        visible: MochiRecents.searches.length > 0
                        spacing: 6
                        SectionLabel { text: "searches"; Layout.rightMargin: 6 }
                        Repeater {
                            model: MochiRecents.searches.slice(0, 5)
                            delegate: Rectangle {
                                id: sc
                                required property string modelData
                                implicitWidth: Math.min(150, st.implicitWidth + 22); implicitHeight: 28; radius: 14
                                color: scm.containsMouse ? Mochi.dough : "transparent"; border.width: 2; border.color: Mochi.line
                                Text { id: st; anchors.centerIn: parent; width: Math.min(implicitWidth, 128); elide: Text.ElideRight; text: sc.modelData; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
                                MouseArea { id: scm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { input.text = sc.modelData; input.forceActiveFocus(); } }
                            }
                        }
                        Item { Layout.fillWidth: true }
                        ClearLink { onClicked: MochiRecents.clear(["searches"]) }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        SectionLabel { text: "recent" }
                        Item { Layout.fillWidth: true }
                        ClearLink { visible: scope.recentFiles.length > 0; onClicked: MochiRecents.clear(["files"]) }
                    }
                    Repeater {
                        model: scope.recentFiles
                        delegate: Row_ {
                            required property var modelData
                            required property int index
                            readonly property int flatIndex: scope.pinnedIds.length + index
                            tag: modelData.ext
                            title: modelData.name
                            hint: modelData.dir + (selected ? " · enter to open" : "")
                            selected: win.sel === flatIndex
                            onClicked: win.activate(flatIndex)
                        }
                    }
                    Row_ {
                        tag: "="
                        title: "type \"= 24*7\" for quick math"
                        hint: "168"
                        onClicked: { input.text = "= 24*7"; input.forceActiveFocus(); }
                    }
                }

                // Search results
                ColumnLayout {
                    visible: win.searching
                    Layout.fillWidth: true
                    spacing: 8
                    SectionLabel { text: win.results.length ? "results" : "nothing found" }
                    Repeater {
                        model: win.results
                        delegate: Row_ {
                            required property var modelData
                            required property int index
                            readonly property bool isApp: modelData.iconType === 2 // LauncherSearchResult.IconType.System
                            icon: isApp ? modelData.iconName : ""
                            tag: {
                                const t = (modelData.type ?? "").toLowerCase();
                                if (t.startsWith("math")) return "=";
                                if (t === "command") return ">_";
                                if (t.startsWith("web")) return "?";
                                if (t === "emoji") return modelData.iconName;
                                if (t.startsWith("#")) return "cb";
                            if (t === "mochi") return "m";
                                return "··";
                            }
                            title: (modelData.name ?? "").length ? modelData.name : "…"
                            hint: modelData.type === "file" ? (selected ? modelData.dir + " · ctrl+enter folder" : modelData.dir)
                                : `${(modelData.type ?? "").toLowerCase()}${modelData.verb ? " · " + modelData.verb.toLowerCase() : ""}`
                            selected: win.sel === index
                            onClicked: win.activate(index)
                            onRightClicked: if (isApp && modelData.type !== "file" && MochiConfig.bubble) { scope.close(); MochiOs.open("bubble", { app: modelData.id }); }
                        }
                    }
                }

                LauncherClipboard {
                    id: clipboardTab
                    visible: scope.tab === "clipboard"
                    active: win.visible && scope.tab === "clipboard"
                    query: scope.tab === "clipboard" ? win.query : ""
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    onDone: scope.close()
                }

                LauncherAllApps {
                    id: allAppsTab
                    visible: scope.tab === "all apps"
                    active: win.visible && scope.tab === "all apps"
                    query: scope.tab === "all apps" ? win.query : ""
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    onDone: scope.close()
                    onSetQuery: t => { input.text = t; input.cursorPosition = t.length; }
                }

                LauncherEmoji {
                    id: emojiTab
                    visible: scope.tab === "emoji"
                    active: win.visible && scope.tab === "emoji"
                    query: scope.tab === "emoji" ? win.query : ""
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    onDone: scope.close()
                }

                // Footer
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    MochiDashedLine {
                        visible: scope.tab === "apps"
                        anchors { left: parent.left; right: parent.right; top: parent.top }
                    }
                    Text {
                        anchors { left: parent.left; bottom: parent.bottom }
                        text: scope.tab === "clipboard" ? "super + v opens this · enter copies · shift + delete removes · ctrl + p pins"
                            : scope.tab === "emoji" ? "super + . opens this · arrows move · enter copies and closes"
                            : scope.tab === "all apps" ? "super + r opens this · ↑ at the top: run history · > runs in kitty · right-click an app"
                            : "↑↓ move · enter open · tab switches · esc close"
                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                    }
                    Text {
                        visible: scope.tab === "apps"
                        anchors { right: parent.right; bottom: parent.bottom }
                        text: MochiConfig.fileSearch ? "ctrl + enter: folder · ctrl + r: re-index" : "super opens this"
                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                    }
                }
            }
        }
    }

    component ClearLink: Text {
        signal clicked()
        text: "clear"
        color: clm.containsMouse ? Mochi.ink : Mochi.inkSoft
        font.family: Mochi.font; font.pixelSize: 13; font.underline: clm.containsMouse
        MouseArea { id: clm; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }
    function fileIcon(name) {
        const ext = name.includes(".") ? name.split(".").pop().toLowerCase() : "";
        if (!ext) return "folder";
        if (["png", "jpg", "jpeg", "gif", "webp", "svg", "bmp", "avif", "heic"].includes(ext)) return "image-x-generic";
        if (["mp4", "mkv", "webm", "mov", "avi"].includes(ext)) return "video-x-generic";
        if (["mp3", "flac", "ogg", "wav", "m4a", "opus"].includes(ext)) return "audio-x-generic";
        if (ext === "pdf") return "application-pdf";
        if (["zip", "tar", "gz", "xz", "zst", "7z", "rar"].includes(ext)) return "package-x-generic";
        if (["md", "txt", "log", "rst"].includes(ext)) return "text-x-generic";
        if (["doc", "docx", "odt"].includes(ext)) return "x-office-document";
        if (["xls", "xlsx", "ods", "csv"].includes(ext)) return "x-office-spreadsheet";
        if (["ppt", "pptx", "odp"].includes(ext)) return "x-office-presentation";
        return "text-x-script";
    }

    component SectionLabel: Text {
        color: Mochi.inkSoft
        font.family: Mochi.font
        font.pixelSize: 14
        font.weight: Font.Medium
    }

    component Row_: Rectangle {
        id: row
        property string tag: ""
        property string icon: ""
        property string title: ""
        property string hint: ""
        property bool selected: false
        signal clicked()
        signal rightClicked()
        Layout.fillWidth: true
        implicitHeight: 44
        radius: 16
        color: selected ? Mochi.butter : rowMouse.containsMouse ? Mochi.dough : "transparent"
        RowLayout {
            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
            spacing: 14
            Item {
                Layout.preferredWidth: 34
                implicitHeight: 28
                IconImage {
                    visible: row.icon.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 26
                    source: row.icon.length ? Quickshell.iconPath(row.icon, "image-missing") : ""
                }
                Text {
                    visible: row.icon.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.tag
                    color: Mochi.ink
                    font.family: Mochi.font
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
            }
            Text {
                Layout.fillWidth: true
                text: row.title
                elide: Text.ElideRight
                color: Mochi.ink
                font.family: Mochi.font
                font.pixelSize: 16
            }
            Text {
                text: row.hint
                color: Mochi.inkSoft
                font.family: Mochi.font
                font.pixelSize: 13
            }
        }
        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: m => m.button === Qt.RightButton ? row.rightClicked() : row.clicked()
        }
    }

    // ---- end-4 compatible IPC and shortcuts ----

    IpcHandler {
        target: "search"
        function toggle(): void { GlobalStates.overviewOpen = !GlobalStates.overviewOpen }
        function workspacesToggle(): void { GlobalStates.overviewOpen = !GlobalStates.overviewOpen }
        function close(): void { GlobalStates.overviewOpen = false }
        function open(): void { GlobalStates.overviewOpen = true }
        function toggleReleaseInterrupt(): void { GlobalStates.superReleaseMightTrigger = false }
        function clipboardToggle(): void { scope.openTab("clipboard") }
        function emojiToggle(): void { scope.openTab("emoji") }
        function openTab(name: string): void { scope.openTab(name) } // Mochi: apps | clipboard | emoji
    }
    GlobalShortcut { // MOCHI-WIN #1: Super+R
        name: "mochiAllApps"
        description: "Mochi: all apps and run"
        onPressed: if (MochiConfig.allApps) scope.openTab("all apps")
    }
    GlobalShortcut {
        name: "searchToggle"
        description: "Toggles search on press"
        onPressed: GlobalStates.overviewOpen = !GlobalStates.overviewOpen
    }
    GlobalShortcut {
        name: "overviewWorkspacesClose"
        description: "Closes overview on press"
        onPressed: GlobalStates.overviewOpen = false
    }
    GlobalShortcut {
        name: "overviewWorkspacesToggle"
        description: "Toggles overview on press"
        onPressed: GlobalStates.overviewOpen = !GlobalStates.overviewOpen
    }
    GlobalShortcut {
        name: "searchToggleRelease"
        description: "Toggles search on release"
        onPressed: GlobalStates.superReleaseMightTrigger = true
        onReleased: {
            if (!GlobalStates.superReleaseMightTrigger) {
                GlobalStates.superReleaseMightTrigger = true;
                return;
            }
            GlobalStates.overviewOpen = !GlobalStates.overviewOpen;
        }
    }
    GlobalShortcut {
        name: "searchToggleReleaseInterrupt"
        description: "Interrupts possibility of search being toggled on release."
        onPressed: GlobalStates.superReleaseMightTrigger = false
    }
    GlobalShortcut {
        name: "overviewClipboardToggle"
        description: "Toggle clipboard query on overview widget"
        onPressed: scope.openTab("clipboard")
    }
    GlobalShortcut {
        name: "overviewEmojiToggle"
        description: "Toggle emoji query on overview widget"
        onPressed: scope.openTab("emoji")
    }
}
