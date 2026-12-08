pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.modules.mochi
import qs.modules.mochi.life

// Dashboard "friends" tab (MOCHI-OS batch 3): the link switch, add a friend (code), mochi
// laptops nearby, and each friend with online/offline, the four permissions, visit, throw an
// app, remove. Same Wi-Fi only for now.
RowLayout {
    id: root
    spacing: 16
    readonly property var st: MochiLink.st
    property string throwFor: ""          // friend fp whose "throw an app" field is open
    property string joinTarget: ""

    // ---------------- left: you, the switch, adding friends
    ColumnLayout {
        Layout.preferredWidth: 380
        Layout.maximumWidth: 380
        Layout.fillHeight: true
        spacing: 12

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: meRow.implicitHeight + 24
            radius: 22; color: Mochi.butter
            border.width: Mochi.border; border.color: Mochi.ink
            RowLayout {
                id: meRow
                anchors { fill: parent; margins: 12 }
                spacing: 10
                FriendMochi { implicitWidth: 58; blush: MochiFlavour.target; hat: MochiLife.hat === "crown" ? "" : MochiLife.hat }
                ColumnLayout {
                    spacing: 0
                    Layout.fillWidth: true
                    Text { text: root.st.me?.name ?? "you"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.DemiBold }
                    Text {
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                        text: !MochiLink.connected ? "the link isn't running (mochi-linkd)" : MochiLink.off ? "link off: nobody can reach you, nothing goes out" : "same wi-fi only for now"
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12
                    }
                }
                OsButton {
                    text: MochiLink.off ? "link off" : "link on"
                    fill: MochiLink.off ? Mochi.paper : Mochi.mint
                    enabledLook: MochiLink.connected
                    onClicked: MochiLink.setOff(!MochiLink.off)
                }
            }
        }
        Text {
            Layout.fillWidth: true; wrapMode: Text.WordWrap
            visible: MochiLink.connected && !MochiLink.off && !(root.st.firewall ?? false)
            text: "friends can't reach this laptop yet (the firewall port isn't open). you can still reach them. to open it: sudo bash ~/dotfiles/scripts/mochi-os-root.sh"
            color: Mochi.alert; font.family: Mochi.font; font.pixelSize: 12
        }

        // add a friend
        MochiCard {
            Layout.fillWidth: true
            implicitHeight: addCol.implicitHeight + 30 + shadow
            visible: MochiLink.connected && !MochiLink.off
            ColumnLayout {
                id: addCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 15 }
                spacing: 8
                Text { text: "add a friend"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    text: "both of you open this. one shows a code, the other types it. the code works once, for 3 minutes."
                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
                }
                RowLayout {
                    spacing: 8
                    OsButton {
                        text: root.st.pairing ? "cancel" : "show my code"
                        onClicked: root.st.pairing ? MochiLink.pairCancel() : MochiLink.pairHost()
                    }
                    Text {
                        visible: !!root.st.pairing
                        text: root.st.pairing?.code ?? ""
                        color: Mochi.ink; font.family: Mochi.monoFont; font.pixelSize: 24; font.weight: Font.Bold
                    }
                }
                Text {
                    text: "mochi laptops nearby"
                    visible: (root.st.nearby ?? []).length > 0 || (root.st.me?.test ?? false)
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13; font.weight: Font.DemiBold
                }
                Repeater {
                    model: root.st.nearby ?? []
                    delegate: RowLayout {
                        id: nb
                        required property var modelData
                        spacing: 8
                        FriendMochi { implicitWidth: 30; face: "plain"; blush: Mochi.line }
                        Text {
                            Layout.fillWidth: true
                            text: nb.modelData.pairing ? "a mochi laptop nearby (adding a friend)" : "a mochi laptop nearby"
                            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
                        }
                        OsButton { text: "pair"; size: 12; onClicked: root.joinTarget = nb.modelData.key }
                    }
                }
                RowLayout {
                    visible: root.joinTarget !== ""
                    spacing: 8
                    Rectangle {
                        implicitWidth: 120; implicitHeight: 34; radius: 17
                        color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
                        TextInput {
                            id: codeIn
                            anchors { fill: parent; leftMargin: 14; rightMargin: 10 }
                            verticalAlignment: TextInput.AlignVCenter
                            color: Mochi.ink; font.family: Mochi.monoFont; font.pixelSize: 16
                            maximumLength: 7
                            inputMethodHints: Qt.ImhDigitsOnly
                            Text { visible: !codeIn.text; text: "123-456"; color: Mochi.disabled; font: codeIn.font; anchors.verticalCenter: parent.verticalCenter }
                            onAccepted: { MochiLink.pairJoin(root.joinTarget, text); text = ""; }
                        }
                    }
                    OsButton { text: "add"; fill: Mochi.mint; onClicked: { MochiLink.pairJoin(root.joinTarget, codeIn.text); codeIn.text = ""; } }
                    OsButton { text: "cancel"; size: 12; onClicked: root.joinTarget = "" }
                }
                Text {
                    visible: MochiLink.joinResult !== ""
                    text: MochiLink.joinResult
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12
                }
            }
        }
        Text {
            Layout.fillWidth: true; wrapMode: Text.WordWrap
            text: "drag a file to the left or right screen edge to send it, or run mochi-send. apps you want to throw: mochi-throw <app>, or the field on a friend. borrow a gpu: mochi run --on <friend> <command>."
            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
        }
        Text {
            Layout.fillWidth: true; wrapMode: Text.WordWrap
            visible: MochiLink.lastError !== ""
            text: MochiLink.lastError
            color: Mochi.alert; font.family: Mochi.font; font.pixelSize: 12
        }
        Item { Layout.fillHeight: true }
    }

    // ---------------- right: friends
    ScrollView {
        id: scroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        ColumnLayout {
            width: scroll.availableWidth
            spacing: 12
            Text {
                visible: MochiLink.friends.length === 0
                text: "no friends yet. add one on the left (both laptops on the same wi-fi)."
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
            }
            // live windows going out / coming in
            Repeater {
                model: root.st.windows ?? []
                delegate: Rectangle {
                    id: lw
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 46; radius: 23
                    color: Mochi.paper; border.width: 2.5; border.color: Mochi.alert
                    RowLayout {
                        anchors { fill: parent; leftMargin: 16; rightMargin: 8 }
                        Text {
                            Layout.fillWidth: true; elide: Text.ElideRight
                            text: lw.modelData.dir === "out" ? `${lw.modelData.title} is live at ${lw.modelData.name}'s` : `${lw.modelData.title}, live from ${lw.modelData.name}`
                            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14
                        }
                        OsButton { text: "cut the tether"; size: 12; fill: "#ffb3a7"; onClicked: MochiLink.cut(lw.modelData.sid) }
                    }
                }
            }
            Repeater {
                model: MochiLink.friends
                delegate: MochiCard {
                    id: fc
                    required property var modelData
                    readonly property var f: modelData
                    Layout.fillWidth: true
                    implicitHeight: fcol.implicitHeight + 28 + shadow
                    shadow: Mochi.shadowSmall
                    ColumnLayout {
                        id: fcol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                        spacing: 8
                        RowLayout {
                            spacing: 10
                            FriendMochi {
                                implicitWidth: 54
                                blush: fc.f.color; hat: fc.f.hat
                                dashed: false
                                opacity: fc.f.online ? 1 : 0.45
                            }
                            ColumnLayout {
                                spacing: 0
                                Layout.fillWidth: true
                                Text { text: fc.f.name; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17; font.weight: Font.DemiBold }
                                Text {
                                    text: (fc.f.online ? "online" : "offline") + (fc.f.visiting ? " · visiting you" : "")
                                        + (MochiLink.visitOut?.fp === fc.f.fp ? " · your mochi is there" : "")
                                    color: fc.f.online ? Mochi.ink : Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
                                }
                            }
                            OsButton {
                                text: MochiLink.visitOut?.fp === fc.f.fp ? "come home" : "visit"
                                fill: Mochi.mint
                                enabledLook: fc.f.online && MochiConfig.visits && (!MochiLink.visitOut || MochiLink.visitOut.fp === fc.f.fp)
                                onClicked: MochiLink.visitOut?.fp === fc.f.fp ? MochiLink.visitAct("home") : MochiLink.visit(fc.f.fp)
                            }
                            OsButton {
                                text: "throw an app"
                                enabledLook: fc.f.online && MochiConfig.liveWindow
                                onClicked: root.throwFor = root.throwFor === fc.f.fp ? "" : fc.f.fp
                            }
                            OsButton { text: "remove"; size: 12; onClicked: confirmRemove.visible = true }
                        }
                        // throw an app: confirmation in words
                        ColumnLayout {
                            visible: root.throwFor === fc.f.fp
                            Layout.fillWidth: true
                            spacing: 6
                            Text {
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                text: `the app opens fresh as "throwable" and shows only on ${fc.f.name}'s laptop. it runs here. ${fc.f.name} can click and type in it, so they can do whatever that app can do. only that window is shared, never your screen. fine for normal apps on the same wi-fi; games and video will lag.`
                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12
                            }
                            RowLayout {
                                spacing: 8
                                Rectangle {
                                    implicitWidth: 220; implicitHeight: 34; radius: 17
                                    color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
                                    TextInput {
                                        id: appIn
                                        anchors { fill: parent; leftMargin: 14; rightMargin: 10 }
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14
                                        clip: true
                                        Text { visible: !appIn.text; text: "app, e.g. org.gnome.TextEditor"; color: Mochi.disabled; font: appIn.font; anchors.verticalCenter: parent.verticalCenter }
                                    }
                                }
                                OsButton {
                                    text: "throw it"; fill: "#ffb3a7"
                                    enabledLook: appIn.text.trim() !== ""
                                    onClicked: {
                                        Quickshell.execDetached([`${Quickshell.env("HOME")}/.local/bin/mochi-throw`, "--to", fc.f.fp, "--yes", appIn.text.trim()]);
                                        root.throwFor = "";
                                    }
                                }
                            }
                        }
                        // permissions
                        GridLayout {
                            columns: 2
                            columnSpacing: 10; rowSpacing: 6
                            Repeater {
                                model: [
                                    { cap: "visits", label: "visits", opts: ["ask", "always", "never"] },
                                    { cap: "files", label: "receive files", opts: ["ask", "always", "never"] },
                                    { cap: "windows", label: "receive live windows", opts: ["ask", "always", "never"] },
                                    { cap: "gpu", label: "lend my gpu", opts: ["never", "ask"] }
                                ]
                                delegate: RowLayout {
                                    id: pr
                                    required property var modelData
                                    spacing: 6
                                    Text {
                                        Layout.preferredWidth: 132
                                        text: pr.modelData.label
                                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
                                    }
                                    Repeater {
                                        model: pr.modelData.opts
                                        delegate: Rectangle {
                                            id: seg
                                            required property string modelData
                                            readonly property bool sel: (fc.f.perms?.[pr.modelData.cap] ?? "ask") === modelData
                                            implicitWidth: segT.implicitWidth + 18; implicitHeight: 26; radius: 13
                                            color: sel ? (modelData === "never" ? Mochi.line : modelData === "always" ? Mochi.mint : Mochi.butter) : Mochi.paper
                                            border.width: sel ? 2.5 : 1.5; border.color: Mochi.ink
                                            Text { id: segT; anchors.centerIn: parent; text: seg.modelData === "ask" ? "ask every time" : seg.modelData; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12 }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MochiLink.setPerm(fc.f.fp, pr.modelData.cap, seg.modelData) }
                                        }
                                    }
                                }
                            }
                        }
                        Text {
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                            visible: (fc.f.perms?.gpu ?? "never") !== "never"
                            text: `${fc.f.name}'s jobs run sealed in a podman box on your nvidia card: no network, nothing from your home, 2 hours at most. you see each one and can stop it.` + (({ building: " getting the job image ready (a one-time download)…", failed: " the job image didn't build: podman build -t mochi-gpu ~/.local/lib/mochi/gpu" })[root.st.gpuImage ?? ""] ?? "")
                            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
                        }
                        RowLayout {
                            id: confirmRemove
                            visible: false
                            spacing: 8
                            Text { text: `remove ${fc.f.name}? you'd need a new code to add them again.`; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
                            OsButton { text: "remove"; fill: "#ffb3a7"; size: 12; onClicked: MochiLink.remove(fc.f.fp) }
                            OsButton { text: "keep"; size: 12; onClicked: confirmRemove.visible = false }
                        }
                    }
                }
            }
        }
    }
}
