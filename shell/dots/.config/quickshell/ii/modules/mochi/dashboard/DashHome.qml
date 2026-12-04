pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.mochi

// N01 home: profile (arch logo), big clock + date, weather and media chips | month calendar.
RowLayout {
    id: root
    spacing: 16
    readonly property date now: DateTime.clock.date
    property int monthOffset: 0
    readonly property date shownMonth: new Date(now.getFullYear(), now.getMonth() + monthOffset, 1)

    ColumnLayout {
        Layout.preferredWidth: 1.1
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 14

        // Profile
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 84
            radius: 22
            color: Mochi.butter
            border.width: Mochi.border; border.color: Mochi.ink
            RowLayout {
                anchors { fill: parent; margins: 12 + Mochi.border }
                spacing: 12
                Rectangle {
                    implicitWidth: 54; implicitHeight: 54; radius: 27
                    color: Mochi.paper
                    border.width: Mochi.border; border.color: Mochi.ink
                    MochiArchLogo { anchors.centerIn: parent; implicitSize: 30 }
                }
                ColumnLayout {
                    spacing: 0
                    Text {
                        text: SystemInfo.username || "priyansh"
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.DemiBold
                    }
                    Text {
                        text: `${root.hostName} · up ${DateTime.uptime.replace(/,/g, "")}`
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
                    }
                }
                Item { Layout.fillWidth: true }
            }
        }

        // Clock + date
        ColumnLayout {
            Layout.leftMargin: 4
            spacing: 6
            Row {
                spacing: 6
                Text {
                    id: bigClock
                    text: `${root.now.getHours() % 12 === 0 ? 12 : root.now.getHours() % 12}:${String(root.now.getMinutes()).padStart(2, "0")}`
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 72; font.weight: Font.DemiBold
                    font.letterSpacing: -2
                }
                Text {
                    anchors.baseline: bigClock.baseline
                    text: root.now.getHours() >= 12 ? "pm" : "am"
                    color: Mochi.alert; font.family: Mochi.font; font.pixelSize: 26; font.weight: Font.DemiBold
                }
            }
            Text {
                text: Qt.locale("en_GB").toString(root.now, "dddd, d MMMM").toLowerCase()
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 17
            }
        }

        Item { Layout.fillHeight: true }

        // Weather + media chips
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 42; radius: 18
                color: Mochi.sky
                Text {
                    anchors { left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    textFormat: Text.StyledText
                    text: `<b>${(Weather.data?.temp ?? "").replace("C", "").replace("F", "")}</b> ${Weather.data?.desc ?? ""}`
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 1.6
                implicitHeight: 42; radius: 18
                color: Mochi.mint
                Text {
                    anchors { left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: {
                        const t = StringUtils.cleanMusicTitle(MprisController.activePlayer?.trackTitle) || "";
                        return t.length ? `♪ ${t.toLowerCase()}` : "♪ nothing playing";
                    }
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14
                }
            }
        }
    }

    // Calendar card
    Rectangle {
        Layout.preferredWidth: 1
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 22
        color: "transparent"
        border.width: Mochi.border; border.color: Mochi.ink
        ColumnLayout {
            anchors { fill: parent; margins: 14 + Mochi.border }
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: Qt.locale("en_GB").toString(root.shownMonth, root.monthOffset === 0 ? "MMMM" : "MMMM yyyy").toLowerCase()
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold
                }
                Repeater {
                    model: [["‹", -1], ["›", 1]]
                    delegate: Text {
                        required property var modelData
                        text: modelData[0]
                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 20; font.weight: Font.DemiBold
                        leftPadding: 6; rightPadding: 6
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.monthOffset += parent.modelData[1]
                        }
                    }
                }
            }
            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: 7
                rowSpacing: 5
                columnSpacing: 5
                Repeater {
                    model: ["m", "t", "w", "t", "f", "s", "s"]
                    delegate: Text {
                        required property string modelData
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                    }
                }
                Repeater {
                    model: 42
                    delegate: Item {
                        id: cell
                        required property int index
                        readonly property int lead: (root.shownMonth.getDay() + 6) % 7
                        readonly property date d: new Date(root.shownMonth.getFullYear(), root.shownMonth.getMonth(), index - lead + 1)
                        readonly property bool inMonth: d.getMonth() === root.shownMonth.getMonth()
                        readonly property bool today: d.toDateString() === root.now.toDateString()
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        implicitHeight: 26
                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(parent.width, 34); height: 26; radius: 10
                            color: cell.today ? Mochi.ink : "transparent"
                        }
                        Text {
                            anchors.centerIn: parent
                            text: cell.d.getDate()
                            color: cell.today ? Mochi.paper : cell.inMonth ? Mochi.ink : Mochi.disabled
                            font.family: Mochi.font; font.pixelSize: 13
                            font.weight: cell.today ? Font.DemiBold : Font.Normal
                        }
                    }
                }
            }
        }
    }

    property string hostName: "rog-arch"
    FileView {
        path: "/etc/hostname"
        printErrors: false
        onLoaded: root.hostName = text().trim() || "rog-arch"
    }
}
