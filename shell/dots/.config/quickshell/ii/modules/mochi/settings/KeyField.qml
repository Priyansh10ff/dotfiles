import QtQuick
import qs.modules.mochi
import qs.modules.mochi.settings

// MOCHI-WIN #3 key-capture field. Shows the combo as key caps; click to change: tick the
// modifiers, then press the key. (Hyprland grabs Super combos before any window sees them,
// so modifiers are pills, and only the last key is captured.)
Item {
    id: root
    property string combo: ""
    property bool editing: false
    property var mods: []
    property string key: ""
    signal saved(string combo)
    signal resetRequested()
    implicitWidth: editing ? editRow.implicitWidth : caps.implicitWidth
    implicitHeight: 36
    function pretty(c) { return c.split("+").map(s => s.trim().toLowerCase().replace("escape", "esc")).filter(s => s); }
    function begin() {
        const parts = combo.split("+").map(s => s.trim());
        mods = parts.slice(0, -1); key = parts[parts.length - 1] ?? ""; editing = true; cap.forceActiveFocus();
    }
    readonly property var keyNames: ({ [Qt.Key_Escape]: "Escape", [Qt.Key_Return]: "Return", [Qt.Key_Space]: "space",
        [Qt.Key_Tab]: "Tab", [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right", [Qt.Key_Up]: "Up", [Qt.Key_Down]: "Down",
        [Qt.Key_Delete]: "Delete", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End", [Qt.Key_Print]: "Print" })

    Row {
        id: caps
        visible: !root.editing
        spacing: 4
        Repeater {
            model: root.pretty(root.combo)
            delegate: Rectangle {
                required property string modelData
                implicitWidth: Math.max(30, kt.implicitWidth + 16); implicitHeight: 30; radius: 9
                color: Mochi.paper; border.width: 2; border.color: Mochi.ink
                Rectangle { z: -1; y: 3; width: parent.width; height: parent.height; radius: 9; color: Mochi.ink }
                Text { id: kt; anchors.centerIn: parent; text: parent.modelData; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
            }
        }
        Text { text: "  change"; anchors.verticalCenter: parent.verticalCenter; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13; font.underline: true }
    }
    MouseArea { anchors.fill: caps; visible: !root.editing; cursorShape: Qt.PointingHandCursor; onClicked: root.begin() }

    Row {
        id: editRow
        visible: root.editing
        spacing: 6
        Repeater {
            model: ["SUPER", "CTRL", "ALT", "SHIFT"]
            delegate: Rectangle {
                id: mp
                required property string modelData
                readonly property bool on: root.mods.includes(modelData)
                implicitWidth: mt.implicitWidth + 18; implicitHeight: 30; radius: 15
                color: on ? Mochi.ink : Mochi.paper; border.width: 2; border.color: Mochi.ink
                Text { id: mt; anchors.centerIn: parent; text: mp.modelData.toLowerCase(); color: mp.on ? Mochi.paper : Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: { root.mods = mp.on ? root.mods.filter(x => x !== mp.modelData) : ["SUPER", "CTRL", "ALT", "SHIFT"].filter(x => x === mp.modelData || root.mods.includes(x)); cap.forceActiveFocus(); }
                }
            }
        }
        Rectangle {
            id: cap
            implicitWidth: 92; implicitHeight: 30; radius: 9
            color: activeFocus ? Mochi.butter : Mochi.paper; border.width: 2; border.color: Mochi.ink
            Text { anchors.centerIn: parent; text: root.key ? root.key.toLowerCase() : "press a key"; color: root.key ? Mochi.ink : Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
            MouseArea { anchors.fill: parent; onClicked: cap.forceActiveFocus() }
            Keys.onPressed: e => {
                if ([Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R].includes(e.key)) return;
                const n = root.keyNames[e.key] ?? (e.key >= Qt.Key_F1 && e.key <= Qt.Key_F12 ? "F" + (e.key - Qt.Key_F1 + 1)
                          : (e.text && /^[A-Za-z0-9]$/.test(e.text) ? e.text.toUpperCase() : ""));
                if (n) root.key = n;
                e.accepted = true;
            }
        }
        OsButton { text: "save"; fill: Mochi.accent; size: 13; enabledLook: root.mods.length > 0 && root.key !== ""
            onClicked: { if (!enabledLook) return; root.saved(root.mods.concat([root.key]).join(" + ")); root.editing = false; } }
        OsButton { text: "default"; size: 13; onClicked: { root.resetRequested(); root.editing = false; } }
        OsButton { text: "cancel"; size: 13; onClicked: root.editing = false }
    }
}
