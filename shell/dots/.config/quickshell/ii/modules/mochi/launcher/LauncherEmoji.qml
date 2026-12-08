pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.modules.common.functions
import qs.modules.mochi

// N03 emoji tab: search, category chips, 8-column grid, preview row.
// Data: emoji-en.json (CLDR names from GTK, see scripts/make-mochi-emoji.py).
// Enter copies with wl-copy and closes; recent picks persist in ~/.local/state/mochi/.
Item {
    id: root
    property string query: ""
    property bool active: false
    signal done()

    property int sel: 0
    property int category: 0 // -1 = recent, else GTK group
    readonly property int columns: 8

    readonly property var chips: [
        { g: -1, label: "recent" }, { g: 0, label: "smileys" }, { g: 1, label: "people" },
        { g: 3, label: "nature" }, { g: 4, label: "food" }, { g: 5, label: "travel" },
        { g: 6, label: "activities" }, { g: 7, label: "objects" }, { g: 8, label: "symbols" },
        { g: 9, label: "flags" },
    ]

    property var all: []
    FileView {
        id: dataFile
        path: FileUtils.trimFileProtocol(Qt.resolvedUrl("emoji-en.json"))
        onLoaded: {
            try { root.all = JSON.parse(dataFile.text()); } catch (e) { console.warn("[MochiEmoji] bad emoji-en.json", e); }
        }
    }

    property var recent: []
    FileView {
        id: recentFile
        path: `${Quickshell.env("HOME")}/.local/state/mochi/emoji-recent.json`
        printErrors: false
        watchChanges: true                       // MOCHI-WIN: "clear recents" empties it from outside
        onFileChanged: reload()
        onLoaded: {
            try { root.recent = JSON.parse(recentFile.text()) ?? []; } catch (e) { root.recent = []; }
        }
    }

    readonly property var items: {
        const q = query.trim().toLowerCase();
        if (q.length > 0) {
            const terms = q.split(/\s+/);
            const hits = [];
            for (const x of all) {
                const hay = ` ${x.n} ${x.k}`;
                if (!terms.every(t => hay.includes(` ${t}`))) continue;
                // exact name > every term is a whole word of the name > name word starts with it > keyword only
                const words = x.n.split(/\s+/);
                const rank = x.n === q ? 0
                    : terms.every(t => words.includes(t)) ? 1
                    : terms.every(t => words.some(w => w.startsWith(t))) ? 2 : 3;
                hits.push({ x: x, rank: rank });
            }
            // shorter names first inside a rank ("red heart" before "heart with ribbon"); stable otherwise
            hits.sort((a, b) => a.rank - b.rank || (a.rank > 0 && a.rank < 3 ? a.x.n.length - b.x.n.length : 0));
            return hits.map(h => h.x);
        }
        if (category === -1)
            return recent.map(e => all.find(x => x.e === e) ?? { e: e, n: "", k: "", g: -1 });
        return all.filter(x => x.g === category);
    }
    onItemsChanged: sel = Math.max(0, Math.min(sel, items.length - 1))
    onQueryChanged: sel = 0
    onCategoryChanged: sel = 0
    onActiveChanged: if (active) { sel = 0; category = recent.length > 0 ? -1 : 0; }

    function pick(x) {
        if (!x) return;
        Quickshell.execDetached(["wl-copy", "--", x.e]);
        if (MochiRecents.keep) {                 // MOCHI-WIN: "don't keep recents"
            root.recent = [x.e].concat(root.recent.filter(e => e !== x.e)).slice(0, 32);
            recentFile.setText(JSON.stringify(root.recent));
        }
        root.done();
    }

    function handleKey(event) {
        const n = items.length;
        if (event.key === Qt.Key_Right) { sel = Math.min(n - 1, sel + 1); return true; }
        if (event.key === Qt.Key_Left) { sel = Math.max(0, sel - 1); return true; }
        if (event.key === Qt.Key_Down) { sel = Math.min(n - 1, sel + columns); return true; }
        if (event.key === Qt.Key_Up) { sel = Math.max(0, sel - columns); return true; }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { pick(items[sel]); return true; }
        return false;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        // Category chips (scroll sideways when they don't fit)
        Flickable {
            id: chipFlick
            Layout.fillWidth: true
            implicitHeight: chipRow.implicitHeight
            contentWidth: chipRow.implicitWidth
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            WheelHandler {
                onWheel: event => {
                    chipFlick.contentX = Math.max(0, Math.min(chipFlick.contentWidth - chipFlick.width,
                        chipFlick.contentX - event.angleDelta.y / 2));
                }
            }
            Row {
                id: chipRow
                spacing: 8
                Repeater {
                    model: root.chips
                    delegate: Rectangle {
                        id: chip
                        required property var modelData
                        readonly property bool on: root.query.trim() === "" && root.category === modelData.g
                        implicitWidth: chipLabel.implicitWidth + 24
                        implicitHeight: 28
                        radius: 14
                        color: on ? Mochi.ink : chipMouse.containsMouse ? Mochi.line : Mochi.dough
                        Text {
                            id: chipLabel
                            anchors.centerIn: parent
                            text: chip.modelData.label
                            color: chip.on ? Mochi.paper : Mochi.ink
                            font.family: Mochi.font
                            font.pixelSize: 13
                        }
                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.category = chip.modelData.g
                        }
                    }
                }
                Rectangle { // MOCHI-WIN #2: clear recent emoji
                    visible: root.category === -1 && root.recent.length > 0 && root.query.trim() === ""
                    implicitWidth: clearLabel.implicitWidth + 24
                    implicitHeight: 28
                    radius: 14
                    color: clearMouse.containsMouse ? Mochi.accent : "transparent"
                    border.width: 2; border.color: Mochi.ink
                    Text { id: clearLabel; anchors.centerIn: parent; text: "clear"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
                    MouseArea {
                        id: clearMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { root.recent = []; recentFile.setText("[]"); }
                    }
                }
            }
        }

        // Grid
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Text {
                anchors.centerIn: parent
                visible: root.items.length === 0
                text: root.query.trim() !== "" ? "nothing found"
                    : root.category === -1 ? "nothing picked yet" : "loading…"
                color: Mochi.inkSoft
                font.family: Mochi.font
                font.pixelSize: 15
            }

            GridView {
                id: grid
                anchors.fill: parent
                clip: true
                cellWidth: width / root.columns
                cellHeight: 62
                model: root.items
                currentIndex: root.sel
                highlightFollowsCurrentItem: false
                boundsBehavior: Flickable.StopAtBounds
                cacheBuffer: 400
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)

                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool selected: index === root.sel
                    width: grid.cellWidth
                    height: grid.cellHeight
                    Rectangle {
                        anchors { fill: parent; margins: 5 }
                        radius: 16
                        color: cell.selected ? Mochi.butter : cellMouse.containsMouse ? Mochi.line : Mochi.dough
                        border.width: cell.selected ? Mochi.border : 0
                        border.color: Mochi.ink
                        Text {
                            anchors.centerIn: parent
                            text: cell.modelData.e
                            textFormat: Text.PlainText
                            font.family: Mochi.emojiFont
                            font.pixelSize: 30
                        }
                    }
                    MouseArea {
                        id: cellMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.sel = cell.index
                        onClicked: root.pick(cell.modelData)
                    }
                }
            }
        }

        // Preview row
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 56
            radius: 20
            color: Mochi.dough
            visible: root.items.length > 0
            readonly property var cur: root.items[root.sel]
            RowLayout {
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                spacing: 12
                Text {
                    text: parent.parent.cur?.e ?? ""
                    textFormat: Text.PlainText
                    font.family: Mochi.emojiFont
                    font.pixelSize: 28
                }
                Text {
                    Layout.fillWidth: true
                    text: parent.parent.cur?.n ?? ""
                    elide: Text.ElideRight
                    color: Mochi.ink
                    font.family: Mochi.font
                    font.pixelSize: 15
                }
                Text {
                    text: "enter to copy"
                    color: Mochi.inkSoft
                    font.family: Mochi.font
                    font.pixelSize: 13
                }
            }
        }
    }
}
