pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.modules.mochi
import qs.modules.mochi.taskbar

// N04 GitHub card: header with streak + year chips, 53x7 heatmap, month labels and a
// less->more legend. Sizes are board pixels times `s` (the desktop's 1440px scale).
// Data from MochiGithub (cached, refreshed in the background). Click opens the profile.
MochiCard {
    id: card
    property real s: 1

    // heatmap levels 0..4 (N04)
    readonly property var levelColors: ["#efe0d4", "#ffd9d0", "#ffb3a7", "#f08f7f", "#d9604f"]
    readonly property real cell: 10 * s
    readonly property real gap: 2 * s
    readonly property real step: cell + gap
    readonly property real padX: 20 * s
    readonly property real padY: 18 * s
    readonly property var monthNames: ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]

    function dateOf(iso) {
        const p = iso.split("-").map(Number);
        return new Date(p[0], p[1] - 1, p[2]);
    }
    function shortDate(iso) {
        const d = dateOf(iso);
        return `${d.getDate()} ${monthNames[d.getMonth()]}`;
    }

    // weekday of the first day = row offset (GitHub columns are Sun..Sat weeks)
    readonly property int offset: MochiGithub.days.length > 0 ? dateOf(MochiGithub.days[0].d).getDay() : 0
    readonly property int columns: Math.max(53, Math.ceil((offset + MochiGithub.days.length) / 7))

    // month label at the first column holding the 1st of that month, at least 8 columns apart
    readonly property var monthLabels: {
        const out = [];
        const days = MochiGithub.days;
        let last = -100;
        for (let i = 0; i < days.length; i++) {
            if (!days[i].d.endsWith("-01")) continue;
            const col = Math.floor((offset + i) / 7);
            if (col - last < 8 || col > columns - 2) continue;
            out.push({ col: col, text: monthNames[dateOf(days[i].d).getMonth()] });
            last = col;
        }
        return out;
    }

    // "updated 3h ago" once the data is older than a normal refresh would leave it
    property real now: Date.now()
    Timer { interval: 60 * 1000; running: card.visible; repeat: true; onTriggered: card.now = Date.now() }
    readonly property string staleText: {
        const f = MochiGithub.fetchedAt;
        if (f <= 0) return MochiGithub.lastFetchFailed ? "offline" : "";
        const min = Math.floor((now - f) / 60000);
        if (min < 45 && !MochiGithub.lastFetchFailed) return "";
        if (min < 60) return `updated ${Math.max(1, min)}m ago`;
        if (min < 48 * 60) return `updated ${Math.floor(min / 60)}h ago`;
        return `updated ${Math.floor(min / 1440)}d ago`;
    }

    width: 680 * s
    radius: 28 * s
    shadow: 8 * s
    implicitHeight: body.implicitHeight + padY * 2 + Mochi.border * 2 + shadow

    Column {
        id: body
        x: Mochi.border + card.padX
        y: Mochi.border + card.padY
        width: card.width - 2 * (Mochi.border + card.padX)
        spacing: 12 * card.s

        // header
        Item {
            width: parent.width
            height: Math.max(title.implicitHeight, yearChip.height)
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10 * card.s
                Text {
                    id: title
                    anchors.baseline: user.baseline
                    text: "github"
                    color: Mochi.ink
                    font.family: Mochi.font; font.pixelSize: 18 * card.s; font.weight: Font.DemiBold
                }
                Text {
                    id: user
                    text: `· ${MochiGithub.user}` + (card.staleText ? ` · ${card.staleText}` : "")
                    color: Mochi.inkSoft
                    font.family: Mochi.font; font.pixelSize: 14 * card.s
                }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6 * card.s
                component Chip: Rectangle {
                    property alias text: chipText.text
                    width: chipText.implicitWidth + 20 * card.s
                    height: chipText.implicitHeight + 8 * card.s
                    radius: 12 * card.s
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        color: Mochi.ink
                        font.family: Mochi.font; font.pixelSize: 13 * card.s
                    }
                }
                Chip {
                    color: Mochi.butter
                    text: `${MochiGithub.streak} day streak`
                }
                Chip {
                    id: yearChip
                    color: Mochi.dough
                    text: `${MochiGithub.total} this year`
                }
            }
        }

        // heatmap
        Item {
            id: heat
            width: card.columns * card.step - card.gap
            height: 7 * card.step - card.gap
            anchors.horizontalCenter: parent.horizontalCenter

            Text {
                anchors.centerIn: parent
                visible: !MochiGithub.ready
                text: MochiGithub.lastFetchFailed ? "can't reach github right now" : "loading…"
                color: Mochi.inkSoft
                font.family: Mochi.font; font.pixelSize: 14 * card.s
            }
            Repeater {
                model: MochiGithub.days
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property int pos: card.offset + index
                    x: Math.floor(pos / 7) * card.step
                    y: (pos % 7) * card.step
                    width: card.cell
                    height: card.cell
                    radius: 3 * card.s
                    color: card.levelColors[Math.max(0, Math.min(4, modelData.l))]
                    border.width: heatMouse.hovered === index ? Math.max(1, 1.5 * card.s) : 0
                    border.color: Mochi.ink
                }
            }

            // tooltip anchor that follows the hovered cell
            Item {
                id: hoverCell
                width: card.cell
                height: card.cell
                MochiTooltip {
                    id: tip
                    extraVisibleCondition: false
                    alternativeVisibleCondition: heatMouse.hovered >= 0
                    text: {
                        const d = MochiGithub.days[heatMouse.hovered];
                        if (!d) return "";
                        const n = d.c >= 0 ? d.c : d.l;
                        return `${n === 0 ? "no" : n} contribution${n === 1 ? "" : "s"} · ${card.shortDate(d.d)}`;
                    }
                }
            }
        }

        // month labels + legend
        Item {
            width: parent.width
            height: legend.height
            Repeater {
                model: card.monthLabels
                delegate: Text {
                    required property var modelData
                    x: heat.x + modelData.col * card.step
                    anchors.verticalCenter: parent.verticalCenter
                    visible: x + implicitWidth < legend.x - 8 * card.s
                    text: modelData.text
                    color: Mochi.inkSoft
                    font.family: Mochi.font; font.pixelSize: 12 * card.s
                }
            }
            Row {
                id: legend
                anchors.right: parent.right
                spacing: 6 * card.s
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "less"
                    color: Mochi.inkSoft
                    font.family: Mochi.font; font.pixelSize: 12 * card.s
                }
                Repeater {
                    model: card.levelColors
                    delegate: Rectangle {
                        required property color modelData
                        anchors.verticalCenter: parent.verticalCenter
                        width: 11 * card.s
                        height: 11 * card.s
                        radius: 3 * card.s
                        color: modelData
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "more"
                    color: Mochi.inkSoft
                    font.family: Mochi.font; font.pixelSize: 12 * card.s
                }
            }
        }
    }

    // hover a cell for its count; click anywhere on the card for the profile
    MouseArea {
        id: heatMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        property int hovered: -1
        function cellAt(mx, my) {
            const p = mapToItem(heat, mx, my);
            if (p.x < 0 || p.y < 0 || p.x >= heat.width || p.y >= heat.height) return -1;
            const col = Math.floor(p.x / card.step), row = Math.floor(p.y / card.step);
            if (p.x - col * card.step > card.cell || p.y - row * card.step > card.cell) return hovered; // in a gap: keep
            const i = col * 7 + row - card.offset;
            return i >= 0 && i < MochiGithub.days.length ? i : -1;
        }
        onPositionChanged: mouse => {
            const i = cellAt(mouse.x, mouse.y);
            if (i === hovered) return;
            hovered = i;
            if (i >= 0) {
                const pos = card.offset + i;
                hoverCell.x = Math.floor(pos / 7) * card.step;
                hoverCell.y = (pos % 7) * card.step;
                tip.updateAnchor();
            }
        }
        onExited: hovered = -1
        onClicked: Quickshell.execDetached(["xdg-open", MochiGithub.profileUrl])
    }
}
