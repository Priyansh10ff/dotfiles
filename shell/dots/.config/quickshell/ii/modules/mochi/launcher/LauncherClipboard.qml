pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.mochi

// N03 clipboard tab: cliphist history, pinned first, newest first.
// Enter copies, Shift+Delete removes, Ctrl+P pins. cliphist has no pins or
// timestamps, so both are kept in ~/.local/state/mochi/.
Item {
    id: root
    property string query: ""
    property bool active: false
    signal done()

    property int sel: 0
    property real nowMs: Date.now()

    readonly property string stateDir: `${Quickshell.env("HOME")}/.local/state/mochi`

    function idOf(entry) { return entry.split("\t")[0]; }
    function textOf(entry) { return entry.replace(/^\d+\t/, ""); }

    // ---- pins (by preview text, so a re-copied item stays pinned) ----
    property var pins: []
    FileView {
        id: pinsFile
        path: `${root.stateDir}/clip-pins.json`
        printErrors: false
        onLoaded: {
            try { root.pins = JSON.parse(pinsFile.text()) ?? []; } catch (e) { root.pins = []; }
        }
    }
    function togglePin(entry) {
        const t = textOf(entry);
        root.pins = root.pins.includes(t) ? root.pins.filter(p => p !== t) : root.pins.concat([t]);
        pinsFile.setText(JSON.stringify(root.pins));
    }

    // ---- first-seen times (id -> ms; 0 = was already there before Mochi tracked it) ----
    property var times: ({})
    property bool timesReady: false
    property bool firstRun: false // no times file yet: existing entries get "unknown", not "now"
    FileView {
        id: timesFile
        path: `${root.stateDir}/clip-times.json`
        printErrors: false
        onLoaded: {
            try { root.times = JSON.parse(timesFile.text()) ?? {}; } catch (e) { root.times = {}; }
            root.timesReady = true;
            root.stampTimes();
        }
        onLoadFailed: {
            root.firstRun = true;
            root.timesReady = true;
            root.stampTimes();
        }
    }
    function stampTimes() {
        if (!timesReady || Cliphist.entries.length === 0) return;
        const next = {};
        let changed = false;
        for (const e of Cliphist.entries) {
            const id = idOf(e);
            if (id in root.times) next[id] = root.times[id];
            else { next[id] = root.firstRun ? 0 : Date.now(); changed = true; }
        }
        if (Object.keys(next).length !== Object.keys(root.times).length) changed = true;
        if (changed || root.firstRun) {
            root.times = next;
            timesFile.setText(JSON.stringify(next));
        }
        root.firstRun = false;
    }
    Connections {
        target: Cliphist
        function onEntriesChanged() { root.stampTimes(); }
    }
    function age(entry) {
        const t = root.times[idOf(entry)];
        if (!t) return "";
        const s = (root.nowMs - t) / 1000;
        if (s < 60) return "now";
        if (s < 3600) return `${Math.floor(s / 60)} min`;
        if (s < 86400) return `${Math.floor(s / 3600)} h`;
        return `${Math.floor(s / 86400)} d`;
    }

    // ---- list ----
    readonly property var items: {
        const list = query.trim() === "" ? Cliphist.entries : Cliphist.fuzzyQuery(query);
        const pinned = [], rest = [];
        for (const e of list)
            (root.pins.includes(textOf(e)) ? pinned : rest).push(e);
        return pinned.concat(rest).slice(0, 200);
    }
    onItemsChanged: sel = Math.max(0, Math.min(sel, items.length - 1))
    onQueryChanged: sel = 0
    onActiveChanged: if (active) { Cliphist.refresh(); nowMs = Date.now(); sel = 0; }

    function current() { return root.items[root.sel]; }

    function handleKey(event) {
        const e = current();
        if (event.key === Qt.Key_Down) { sel = Math.min(items.length - 1, sel + 1); return true; }
        if (event.key === Qt.Key_Up) { sel = Math.max(0, sel - 1); return true; }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (e) { Cliphist.copy(e); root.done(); }
            return true;
        }
        if (event.key === Qt.Key_Delete && (event.modifiers & Qt.ShiftModifier)) {
            if (e) Cliphist.deleteEntry(e);
            return true;
        }
        if (event.key === Qt.Key_P && (event.modifiers & Qt.ControlModifier)) {
            if (e) togglePin(e);
            return true;
        }
        return false;
    }

    function looksLikeCode(t) {
        return /^\s*(sudo|cd|git|ls|cat|echo|pacman|paru|yay|npm|npx|pnpm|python3?|pip|cargo|make|systemctl|hyprctl|qs|ssh|curl|wget|docker|kubectl|export|grep|sed|awk|chmod|mkdir|rm|mv|cp)\b/.test(t)
            || /[{};]|&&|\|\||=>|\$\(|^\s*[#\/$~]/.test(t);
    }

    Text {
        anchors.centerIn: parent
        visible: root.items.length === 0
        text: Cliphist.entries.length === 0 ? "nothing copied yet" : "nothing found"
        color: Mochi.inkSoft
        font.family: Mochi.font
        font.pixelSize: 15
    }

    ListView {
        id: list
        anchors.fill: parent
        clip: true
        spacing: 10
        bottomMargin: 6 // room for the selected row's shadow
        model: root.items
        currentIndex: root.sel
        highlightFollowsCurrentItem: false
        boundsBehavior: Flickable.StopAtBounds
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

        delegate: Item {
            id: row
            required property string modelData
            required property int index
            readonly property bool selected: index === root.sel
            readonly property bool isImage: Cliphist.entryIsImage(modelData)
            readonly property string body: root.textOf(modelData)
            readonly property bool pinned: root.pins.includes(body)
            readonly property bool code: !isImage && root.looksLikeCode(body)
            readonly property var dims: body.match(/(\d+)x(\d+)/)

            width: ListView.view.width
            height: isImage ? 72 : 50

            Rectangle { // hard shadow on the selected row
                visible: row.selected
                x: 0; y: 4
                width: parent.width; height: parent.height
                radius: 20
                color: Mochi.ink
            }
            Rectangle {
                anchors.fill: parent
                radius: 20
                color: row.selected ? Mochi.mint : rowMouse.containsMouse ? Mochi.dough : Mochi.paper
                border.width: Mochi.border
                border.color: Mochi.ink

                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    spacing: 12

                    // Image thumbnail (decoded once into end-4's cliphist cache)
                    Item {
                        visible: row.isImage
                        Layout.preferredWidth: 72
                        Layout.preferredHeight: 46
                        MochiDashedOutline {
                            anchors.fill: parent
                            visible: thumb.status !== Image.Ready
                            radius: 10
                            strokeWidth: 2
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: thumb.status !== Image.Ready
                            text: "[image]"
                            color: Mochi.inkSoft
                            font.family: Mochi.font
                            font.pixelSize: 11
                        }
                        Image {
                            id: thumb
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize.width: 144
                            sourceSize.height: 92
                            layer.enabled: status === Image.Ready
                            visible: status === Image.Ready
                        }
                        Process {
                            id: decode
                            readonly property string file: `${Directories.cliphistDecode}/${root.idOf(row.modelData)}`
                            running: row.isImage
                            command: ["bash", "-c", `mkdir -p '${Directories.cliphistDecode}'; [ -s '${file}' ] || printf '%s\\n' '${StringUtils.shellSingleQuoteEscape(row.modelData)}' | ${Cliphist.cliphistBinary} decode > '${file}'`]
                            onExited: (code, status) => {
                                if (code === 0) thumb.source = `file://${decode.file}`;
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: row.isImage
                            ? `image${row.dims ? ` · ${row.dims[1]}×${row.dims[2]}` : ""}`
                            : row.body.replace(/\s+/g, " ").trim()
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        textFormat: Text.PlainText
                        color: Mochi.ink
                        font.family: row.code ? Mochi.monoFont : Mochi.font
                        font.pixelSize: row.code ? 14 : 15
                    }

                    Rectangle {
                        visible: row.pinned
                        implicitWidth: pinText.implicitWidth + 16
                        implicitHeight: 22
                        radius: 10
                        color: Mochi.butter
                        Text {
                            id: pinText
                            anchors.centerIn: parent
                            text: "pinned"
                            color: Mochi.ink
                            font.family: Mochi.font
                            font.pixelSize: 12
                        }
                    }

                    Text {
                        visible: text.length > 0
                        text: root.age(row.modelData)
                        color: row.selected ? Mochi.ink : Mochi.inkSoft
                        font.family: Mochi.font
                        font.pixelSize: 12
                    }
                }
            }
            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    root.sel = row.index;
                    if (mouse.button === Qt.RightButton) root.togglePin(row.modelData);
                    else { Cliphist.copy(row.modelData); root.done(); }
                }
            }
        }
    }
}
