pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.mochi

// N01 media: spinning vinyl with the cover in the label, source chip, title, artist · album,
// 12-bar visualizer (cava while this tab is visible and playing), seekable progress, controls.
Item {
    id: root
    property bool live: false                       // dashboard is open
    readonly property MprisPlayer player: MprisController.activePlayer
    readonly property bool hasPlayer: player !== null
    readonly property bool playing: player?.isPlaying ?? false
    readonly property real length: player?.length ?? 0
    property var bars: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property bool cavaWorks: false

    function fmt(s) {
        if (!isFinite(s) || s <= 0) return "0:00";
        s = Math.floor(s);
        return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
    }

    // Position updates (MPRIS doesn't push them)
    Timer {
        running: root.live && root.playing
        interval: 1000; repeat: true
        onTriggered: root.player?.positionChanged()
    }

    // cava: only while the dashboard is open, this tab is shown (we're loaded) and music plays
    Process {
        id: cava
        running: root.live && root.playing
        command: ["cava", "-p", `${FileUtils.trimFileProtocol(Directories.scriptPath)}/cava/raw_output_config.txt`]
        stdout: SplitParser {
            onRead: data => {
                const pts = data.split(";").map(p => parseFloat(p)).filter(p => !isNaN(p));
                if (pts.length < 12) return;
                const per = Math.floor(pts.length / 12);
                const out = [];
                for (let i = 0; i < 12; i++) {
                    let sum = 0;
                    for (let j = 0; j < per; j++) sum += pts[i * per + j];
                    out.push(Math.min(1, sum / per / 1000));
                }
                root.bars = out;
                root.cavaWorks = true;
            }
        }
        onRunningChanged: if (!running) root.bars = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    }

    // ---- nothing playing ----
    ColumnLayout {
        visible: !root.hasPlayer
        anchors.centerIn: parent
        spacing: 10
        MochiSvg {
            Layout.alignment: Qt.AlignHCenter
            svg: MochiArt.moods.sleepy
            Layout.preferredWidth: 150; Layout.preferredHeight: 130
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "nothing playing"
            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.Medium
        }
    }

    RowLayout {
        visible: root.hasPlayer
        anchors.fill: parent
        anchors.leftMargin: 10
        spacing: 26

        // Vinyl
        Item {
            Layout.preferredWidth: 210; Layout.preferredHeight: 210
            Layout.alignment: Qt.AlignVCenter
            Item {
                id: disc
                anchors.fill: parent
                Rectangle { anchors.fill: parent; radius: width / 2; color: Mochi.ink }
                Rectangle { anchors.centerIn: parent; width: 200; height: 200; radius: 100; color: "transparent"; border.width: 2; border.color: "#6e554d" }
                Rectangle { anchors.centerIn: parent; width: 160; height: 160; radius: 80; color: "transparent"; border.width: 2; border.color: "#6e554d" }
                Rectangle { anchors.centerIn: parent; width: 126; height: 126; radius: 63; color: "transparent"; border.width: 1; border.color: "#5d453f" }
                Rectangle {
                    anchors.centerIn: parent
                    width: 90; height: 90; radius: 45
                    color: Mochi.accent
                    border.width: Mochi.border; border.color: Mochi.paper
                    ClippingRectangle {
                        anchors { fill: parent; margins: Mochi.border }
                        radius: width / 2
                        color: "transparent"
                        Image {
                            anchors.fill: parent
                            source: root.player?.trackArtUrl ?? ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize: Qt.size(180, 180)
                        }
                    }
                    Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: 5; color: Mochi.paper; border.width: 2; border.color: Mochi.ink }
                }
                RotationAnimator on rotation {
                    from: 0; to: 360
                    duration: 8000
                    loops: Animation.Infinite
                    running: root.live && root.playing
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            Item { Layout.fillHeight: true }
            Rectangle {
                implicitWidth: srcText.implicitWidth + 20; implicitHeight: 24; radius: 12
                color: Mochi.mint
                Text {
                    id: srcText
                    anchors.centerIn: parent
                    text: `${(root.player?.identity ?? "player").toLowerCase()} · ${root.playing ? "playing" : "paused"}`
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12; font.weight: Font.DemiBold
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: (StringUtils.cleanMusicTitle(root.player?.trackTitle) || "untitled").toLowerCase()
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 24; font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: [root.player?.trackArtist, root.player?.trackAlbum].filter(x => x && x.length).join(" · ").toLowerCase()
                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 16
                }
            }

            // Visualizer: cava levels, or a gentle wave while playing if cava gives nothing
            Row {
                Layout.preferredHeight: 56
                spacing: 6
                Repeater {
                    model: 12
                    delegate: Item {
                        id: barItem
                        required property int index
                        width: 10; height: 56
                        property real phase: 0
                        readonly property real level: root.cavaWorks && root.playing ? root.bars[index]
                            : root.playing ? 0.35 + 0.3 * Math.sin(phase + index * 0.9) : 0.12
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: 10; radius: 5
                            height: Math.max(10, 56 * Math.max(0.12, Math.min(1, barItem.level)))
                            color: [Mochi.accent, Mochi.butter, Mochi.mint, Mochi.sky][barItem.index % 4]
                            Behavior on height { NumberAnimation { duration: 90 } }
                        }
                        NumberAnimation on phase {
                            running: root.live && root.playing && !root.cavaWorks
                            from: 0; to: Math.PI * 2; duration: 1100; loops: Animation.Infinite
                        }
                    }
                }
            }

            // Progress
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 14; radius: 7
                    color: Mochi.paper
                    border.width: Mochi.border; border.color: Mochi.ink
                    clip: true
                    Rectangle {
                        x: Mochi.border; y: Mochi.border
                        height: parent.height - Mochi.border * 2
                        radius: 4
                        width: (parent.width - Mochi.border * 2) * (root.length > 0 ? Math.min(1, (root.player?.position ?? 0) / root.length) : 0)
                        color: Mochi.ink
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: root.player?.canSeek ?? false
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: event => { if (root.length > 0) root.player.position = root.length * event.x / width; }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: root.fmt(root.player?.position ?? 0); color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
                    Item { Layout.fillWidth: true }
                    Text { text: root.fmt(root.length); color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
                }
            }

            // Controls
            RowLayout {
                spacing: 12
                CtlButton { size: 42; glyph: "prev"; onClicked: root.player?.previous() }
                CtlButton { size: 54; glyph: root.playing ? "pause" : "play"; fill: Mochi.accent; shadow: true; onClicked: root.player?.togglePlaying() }
                CtlButton { size: 42; glyph: "next"; onClicked: root.player?.next() }
                Item { Layout.fillWidth: true }
                Text {
                    text: root.cavaWorks ? "visualizer: cava" : ""
                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
                }
            }
            Item { Layout.fillHeight: true }
        }
    }

    component CtlButton: Item {
        id: btn
        property int size: 42
        property string glyph: "play"
        property color fill: Mochi.paper
        property bool shadow: false
        signal clicked()
        implicitWidth: size; implicitHeight: size + (shadow ? 4 : 0)
        Rectangle { visible: btn.shadow; y: 4; width: btn.size; height: btn.size; radius: btn.size / 2; color: Mochi.ink }
        Rectangle {
            width: btn.size; height: btn.size; radius: btn.size / 2
            color: ctl.pressed ? Mochi.dough : btn.fill
            border.width: Mochi.border; border.color: Mochi.ink
            MochiSvg {
                anchors.centerIn: parent
                width: btn.size > 50 ? 18 : 16; height: width
                svg: {
                    const k = Mochi.ink;
                    if (btn.glyph === "pause") return MochiArt.svg(18, 18, `<rect x="3" y="2" width="4.5" height="14" rx="1.5" fill="${k}"/><rect x="10.5" y="2" width="4.5" height="14" rx="1.5" fill="${k}"/>`);
                    if (btn.glyph === "play") return MochiArt.svg(18, 18, `<path d="M5 2.5 L15.5 9 L5 15.5 Z" fill="${k}" stroke="${k}" stroke-width="2" stroke-linejoin="round"/>`);
                    if (btn.glyph === "prev") return MochiArt.svg(16, 16, `<path d="M12.5 2.5 L5 8 L12.5 13.5 Z" fill="${k}" stroke="${k}" stroke-width="1.6" stroke-linejoin="round"/><rect x="2" y="2.5" width="2.4" height="11" rx="1" fill="${k}"/>`);
                    return MochiArt.svg(16, 16, `<path d="M3.5 2.5 L11 8 L3.5 13.5 Z" fill="${k}" stroke="${k}" stroke-width="1.6" stroke-linejoin="round"/><rect x="11.6" y="2.5" width="2.4" height="11" rx="1" fill="${k}"/>`);
                }
            }
            MouseArea { id: ctl; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
        }
    }
}
