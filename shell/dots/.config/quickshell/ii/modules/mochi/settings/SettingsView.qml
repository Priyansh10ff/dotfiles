pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.mochi
import qs.modules.mochi.settings
import qs.modules.mochi.demos

// MOCHI-WIN: contents of the SettingsView window (kept apart so it can be screenshotted offscreen)
Item {
    id: view
    Rectangle { anchors.fill: parent; color: Mochi.dough }
    property string query: ""
    readonly property var hits: {
        const q = query.trim().toLowerCase();
        if (!q) return [];
        return MochiSettingsState.schema.filter(s => s.type !== "about" && (s.label + " " + s.description + " " + (s.shortcut ?? "") + " " + s.group).toLowerCase().includes(q));
    }
    readonly property var rows: query.trim() ? hits : MochiSettingsState.schema.filter(s => s.group === MochiSettingsState.page)

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: { if (view.query) search.text = ""; else MochiSettingsState.open = false; }
        Keys.onPressed: e => { if (e.text && /^[\w ]$/.test(e.text) && !search.activeFocus && e.modifiers === Qt.NoModifier) { search.forceActiveFocus(); search.text += e.text; e.accepted = true; } }

        // ---- sidebar ----
        ColumnLayout {
            id: side
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 24 }
            width: 250
            spacing: 6
            RowLayout {
                spacing: 10
                Layout.bottomMargin: 14
                MochiSvg { Layout.preferredWidth: 46; Layout.preferredHeight: 40; svg: MochiArt.awake }
                Text { text: "settings"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 28; font.weight: Font.DemiBold }
            }
            Repeater {
                model: MochiSettingsState.groups
                delegate: Rectangle {
                    id: gi
                    required property string modelData
                    readonly property bool on: !view.query && MochiSettingsState.page === modelData
                    Layout.fillWidth: true
                    implicitHeight: 42; radius: 21
                    color: on ? Mochi.accent : gm.containsMouse ? Mochi.paper : "transparent"
                    border.width: on ? 2.5 : 0; border.color: Mochi.ink
                    Text { anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                        text: gi.modelData; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: gi.on ? Font.DemiBold : Font.Normal }
                    MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { search.text = ""; MochiSettingsState.page = gi.modelData; } }
                }
            }
            Item { Layout.fillHeight: true }
            Text { text: "more"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13; Layout.leftMargin: 8 }
            Repeater {
                model: [
                    { t: "end-4 settings", a: () => Quickshell.execDetached(["qs", "-n", "-p", Quickshell.shellPath("settings.qml")]) },
                    { t: "re-apply mochi", a: () => Quickshell.execDetached(["kitty", "--hold", "mochi-apply"]) },
                    { t: "clear all recents", a: () => MochiRecents.askOpen = true }
                ]
                delegate: Text {
                    required property var modelData
                    Layout.leftMargin: 8
                    text: modelData.t; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.underline: lm.containsMouse
                    MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.a() }
                }
            }
        }

        // ---- main card ----
        Item {
            anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 24; leftMargin: 20 }
            Rectangle { anchors.fill: card; anchors.topMargin: Mochi.shadowLarge; anchors.bottomMargin: -Mochi.shadowLarge; radius: Mochi.radiusCard; color: Mochi.ink }
            Rectangle {
                id: card
                anchors { fill: parent; bottomMargin: Mochi.shadowLarge }
                radius: Mochi.radiusCard; color: Mochi.paper
                border.width: Mochi.border; border.color: Mochi.ink
                ColumnLayout {
                    anchors { fill: parent; margins: 26 }
                    spacing: 16
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 14
                        Text {
                            text: view.query ? `${view.hits.length} found` : MochiSettingsState.page
                            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 24; font.weight: Font.DemiBold
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            implicitWidth: 300; implicitHeight: 40; radius: 20
                            color: search.activeFocus ? Mochi.paper : Mochi.dough; border.width: 2.5; border.color: Mochi.ink
                            TextInput {
                                id: search
                                anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                                verticalAlignment: Text.AlignVCenter
                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15
                                onTextChanged: view.query = text
                                Text { visible: !search.text; anchors.verticalCenter: parent.verticalCenter; text: "search settings"; color: Mochi.inkSoft; font: search.font }
                            }
                        }
                    }
                    Loader {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        active: !view.query && MochiSettingsState.page === "apps"
                        visible: active
                        sourceComponent: AppsPage {}
                    }
                    Loader {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        active: !view.query && MochiSettingsState.page === "app styling"
                        visible: active
                        sourceComponent: StylePage {}
                    }
                    Loader {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        active: !view.query && MochiSettingsState.page === "phone"
                        visible: active
                        sourceComponent: PhonePage {}
                    }
                    Loader {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        active: !view.query && MochiSettingsState.page === "notifications"
                        visible: active
                        sourceComponent: NotificationsPage {}
                    }
                    Loader {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        active: !view.query && MochiSettingsState.page === "demos"
                        visible: active
                        sourceComponent: DemosPage {}
                    }
                    Loader {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        active: !view.query && MochiSettingsState.page === "about"
                        visible: active
                        sourceComponent: ColumnLayout {
                            spacing: 10
                            MochiSvg { Layout.preferredWidth: 127; Layout.preferredHeight: 110; svg: MochiArt.awake }
                            Text { text: "mochi"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 30; font.weight: Font.DemiBold }
                            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15
                                text: "a soft desktop on end-4's illogical impulse for hyprland. every switch lives in ~/.config/mochi/config.json; keys you change here are written to ~/.config/mochi/keys.lua and hyprland reloads them." }
                            Item { Layout.fillHeight: true }
                        }
                    }
                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        visible: view.query !== "" || !["apps", "app styling", "phone", "demos", "notifications", "about"].includes(MochiSettingsState.page)
                        clip: true
                        spacing: 10
                        boundsBehavior: Flickable.StopAtBounds
                        model: view.rows
                        delegate: SettingRow { required property var modelData; item: modelData; width: ListView.view.width }
                        Text { anchors.centerIn: parent; visible: view.query && view.hits.length === 0; text: "nothing matches"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15 }
                    }
                }
            }
        }
    }
}
