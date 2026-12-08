import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import qs.modules.mochi
import qs.modules.mochi.settings

// One schema row: label, on/off word, description, shortcut caps, control on the right.
Rectangle {
    id: row
    required property var item
    readonly property var v: MochiSettingsState.value(item)
    readonly property bool parentOff: item.needs ? MochiSettingsState.value(MochiSettingsState.schema.find(s => s.key === item.needs) ?? { key: item.needs, default: true }) === false : false
    implicitHeight: Math.max(76, col.implicitHeight + 28)
    radius: 22
    color: Mochi.paper
    border.width: Mochi.border; border.color: Mochi.ink
    opacity: parentOff ? 0.5 : 1

    RowLayout {
        anchors { fill: parent; leftMargin: 22; rightMargin: 20 }
        spacing: 16
        ColumnLayout {
            id: col
            Layout.fillWidth: true
            spacing: 3
            RowLayout {
                spacing: 10
                Text { text: row.item.label; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17; font.weight: Font.DemiBold }
                Rectangle {
                    visible: row.item.type === "switch"
                    implicitWidth: st.implicitWidth + 14; implicitHeight: 20; radius: 10
                    color: row.v ? Mochi.mint : Mochi.dough
                    Text { id: st; anchors.centerIn: parent; text: row.v ? "on" : "off"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 11 }
                }
                Rectangle {
                    visible: !!row.item.shortcut
                    implicitWidth: sc.implicitWidth + 14; implicitHeight: 20; radius: 6
                    color: "transparent"; border.width: 1.5; border.color: Mochi.inkSoft
                    Text { id: sc; anchors.centerIn: parent; text: row.item.shortcut ?? ""; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 11 }
                }
            }
            Text {
                Layout.fillWidth: true
                text: row.item.description + (row.parentOff ? "  (needs the switch above)" : "")
                wrapMode: Text.WordWrap
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
            }
        }
        Loader {
            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            sourceComponent: ({ switch: sw, slider: sl, choice: ch, key: ky, action: ac })[row.item.type] ?? null
        }
    }
    Component { id: sw; StyledSwitch { checked: row.v === true; onClicked: MochiSettingsState.set(row.item, checked) } }
    Component {
        id: sl
        Row {
            spacing: 10
            MochiSlider { from: row.item.min; to: row.item.max; stepSize: row.item.step; value: Number(row.v) || row.item.default; onMoved: x => MochiSettingsState.set(row.item, x) }
            Text { width: 56; anchors.verticalCenter: parent.verticalCenter; text: (Number(row.v) || row.item.default) + (row.item.unit ?? ""); color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 }
        }
    }
    Component { id: ch; MochiPills { options: row.item.options; current: String(row.v); onPicked: o => MochiSettingsState.set(row.item, o) } }
    Component { id: ky; KeyField { combo: String(row.v); onSaved: c => MochiSettingsState.set(row.item, c); onResetRequested: MochiSettingsState.reset(row.item) } }
    Component { id: ac; OsButton { text: "choose…"; fill: Mochi.accent; onClicked: MochiRecents.askOpen = true } }
}
