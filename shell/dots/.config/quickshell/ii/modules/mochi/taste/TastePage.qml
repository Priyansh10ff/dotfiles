pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.mochi

// F18 replay: a scrubbable timeline (drag or click), plain-language steps, the verdict.
ColumnLayout {
    id: root
    property real u: 1
    spacing: 12
    readonly property var rep: MochiTaste.report
    readonly property var steps: rep?.steps ?? []
    readonly property real span: Math.max(1, steps.length ? steps[steps.length - 1].t : 1)
    property real at: span                      // scrub position (seconds)
    property int pick: -1
    onRepChanged: { at = span; pick = -1; }
    readonly property color verdictColor: rep?.verdict === "looks dangerous" ? "#ffb3a7" : rep?.verdict === "suspicious" ? Mochi.butter : Mochi.mint

    Text { text: "tasting room"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 26; font.weight: Font.DemiBold }
    Text {
        Layout.fillWidth: true; elide: Text.ElideMiddle
        text: MochiTaste.file ? MochiTaste.file.split("/").pop() : "drop a file on mochi, or right-click it in dolphin → taste this file"
        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18
    }

    // progress
    Rectangle {
        visible: MochiTaste.busy && !root.rep
        Layout.fillWidth: true
        implicitHeight: 70; radius: 20; color: Mochi.dough
        Text {
            anchors.centerIn: parent
            text: ({ starting: "1 · checking the file", download: "getting the room ready (one-time download)", boot: "2 · sealed room starting", running: "2 · file running in the sealed room…" })[MochiTaste.stage] ?? MochiTaste.text
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16
        }
    }
    Text {
        visible: MochiTaste.stage === "failed" || (root.rep?.error ?? "") !== ""
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: root.rep?.error ?? MochiTaste.text
        color: Mochi.alert; font.family: Mochi.font; font.pixelSize: 14
    }

    // static card (not a Linux file)
    Rectangle {
        visible: root.rep !== null && !root.rep.ran && !root.rep.error
        Layout.fillWidth: true
        implicitHeight: staticCol.implicitHeight + 28; radius: 20
        color: Mochi.paper; border.width: 3; border.color: Mochi.ink
        ColumnLayout {
            id: staticCol
            x: 16; y: 14; width: parent.width - 32
            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: root.rep?.note ?? ""; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold }
            Text {
                Layout.fillWidth: true; wrapMode: Text.WrapAnywhere
                text: root.rep ? `type: ${root.rep.type}\nsize: ${root.rep.size} bytes\nsha-256: ${root.rep.sha256}` : ""
                color: Mochi.ink; font.family: Mochi.monoFont; font.pixelSize: 12
            }
        }
    }

    // replay
    RowLayout {
        visible: root.rep?.ran ?? false
        Layout.fillWidth: true
        spacing: 10
        Rectangle {
            implicitWidth: vt.implicitWidth + 28; implicitHeight: 36; radius: 18
            color: root.verdictColor; border.width: 2.5; border.color: Mochi.ink
            Text { id: vt; anchors.centerIn: parent; text: `verdict: ${root.rep?.verdict ?? ""}`; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold }
        }
        Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "room destroyed · your laptop: untouched · a guide, not a guarantee"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
    }
    Item { // scrubber
        visible: root.rep?.ran ?? false
        Layout.fillWidth: true
        implicitHeight: 44
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 8; radius: 4; color: Mochi.line }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * Math.min(1, root.at / root.span); height: 8; radius: 4; color: Mochi.ink }
        Repeater {
            model: root.steps
            delegate: Rectangle {
                required property var modelData
                required property int index
                x: parent.width * modelData.t / root.span - 6; anchors.verticalCenter: parent.verticalCenter
                width: 12; height: 12; radius: 6
                color: modelData.t <= root.at ? Mochi.accent : Mochi.paper
                border.width: 2; border.color: Mochi.ink
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: m => root.at = Math.max(0, Math.min(1, m.x / width)) * root.span
            onPositionChanged: m => { if (pressed) root.at = Math.max(0, Math.min(1, m.x / width)) * root.span; }
        }
    }
    ListView {
        visible: root.rep?.ran ?? false
        Layout.fillWidth: true; Layout.fillHeight: true
        clip: true; spacing: 4
        model: root.steps
        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool past: modelData.t <= root.at
            width: ListView.view.width
            height: rowCol.implicitHeight + 12; radius: 12
            color: root.pick === index ? Mochi.dough : "transparent"
            opacity: past ? 1 : 0.35
            ColumnLayout {
                id: rowCol
                x: 10; y: 6; width: parent.width - 20
                spacing: 2
                Text { text: `${row.modelData.t.toFixed(1)}s  ${row.modelData.text}`; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15 }
                Text { visible: root.pick === row.index && row.modelData.detail !== ""; Layout.fillWidth: true; wrapMode: Text.WrapAnywhere
                    text: row.modelData.detail; color: Mochi.inkSoft; font.family: Mochi.monoFont; font.pixelSize: 12 }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.pick = row.index; root.at = row.modelData.t; } }
        }
    }
    Text {
        visible: (root.rep?.output ?? "") !== ""
        Layout.fillWidth: true; elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.WordWrap
        text: `it printed: ${(root.rep?.output ?? "").trim()}`
        color: Mochi.inkSoft; font.family: Mochi.monoFont; font.pixelSize: 12
    }
    Text {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "real malware still needs careful handling: the sealed room lowers the risk, it does not make it zero."
        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
    }
}
