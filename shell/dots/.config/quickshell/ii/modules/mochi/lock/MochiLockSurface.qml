pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.panels.lock
import qs.modules.mochi

// K07 lock screen surface. Authentication stays in end-4's LockContext (PAM);
// this only replaces the visuals of LockSurface.
MouseArea {
    id: root
    required property LockContext context
    readonly property real s: width / 1440
    property bool ctrlHeld: false
    // A09: guard captions / pill colours (the faces live in MochiLockGuard.qml)
    readonly property bool guardOn: MochiConfig.lockGuard && guard.status === Loader.Ready
    property bool welcome: false
    readonly property color nopeColor: guardOn ? "#d9604f" : Mochi.alert
    Timer { running: root.welcome; interval: 2000; onTriggered: root.welcome = false } // surface may be reused

    function refocus() { passwordBox.forceActiveFocus(); }
    Connections {
        target: root.context
        function onShouldReFocus() { root.refocus(); }
        function onFailed() { shake.restart(); }
        function onUnlocked(targetAction) { root.welcome = true; }
    }
    hoverEnabled: true
    onPressed: refocus()
    onPositionChanged: refocus()
    Component.onCompleted: refocus()

    Keys.onPressed: event => {
        root.context.resetClearTimer();
        if (event.key === Qt.Key_Control) root.ctrlHeld = true;
        if (event.key === Qt.Key_Escape) root.context.currentText = "";
        refocus();
    }
    Keys.onReleased: event => {
        if (event.key === Qt.Key_Control) root.ctrlHeld = false;
        refocus();
    }

    // Background: dough with the dot grid
    Rectangle { anchors.fill: parent; color: "#f2dfd2" }
    Image {
        anchors.fill: parent
        source: MochiArt.uri(MochiArt.dots)
        sourceSize: Qt.size(12, 12)
        fillMode: Image.Tile
        smooth: false
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 90 * root.s
        spacing: 0

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.locale("en_GB").toString(DateTime.clock.date, "dddd, d MMMM").toLowerCase()
            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 22 * root.s; font.weight: Font.Medium
        }
        Row {
            Layout.alignment: Qt.AlignHCenter
            Text {
                id: bigClock
                text: { const h = DateTime.clock.hours % 12; return `${h === 0 ? 12 : h}:${String(DateTime.clock.minutes).padStart(2, "0")}`; }
                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 200 * root.s; font.weight: Font.DemiBold
                font.letterSpacing: -6 * root.s
                lineHeight: 0.95
            }
            Text {
                anchors.baseline: bigClock.baseline
                text: DateTime.clock.hours >= 12 ? " pm" : " am"
                color: Mochi.alert; font.family: Mochi.font; font.pixelSize: 56 * root.s; font.weight: Font.DemiBold
            }
        }
        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 20 * root.s
            Layout.preferredWidth: 260 * root.s
            Layout.preferredHeight: 190 * root.s
            // K07 blanket mochi: shown when the guard is off or failed to load
            MochiSvg {
                anchors.fill: parent
                visible: !root.guardOn
                svg: root.context.currentText.length > 0 ? MochiArt.blanketAwake : MochiArt.blanket
            }
            // A09 guard, loaded by URL so an error in it can't break this surface
            Loader {
                id: guard
                anchors.fill: parent
                active: MochiConfig.lockGuard
                source: Qt.resolvedUrl("MochiLockGuard.qml")
                onLoaded: item.context = root.context
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 26 * root.s
            text: Quickshell.env("USER") ?? ""
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18 * root.s; font.weight: Font.DemiBold
        }

        // Password pill with dots
        Item {
            id: pill
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12 * root.s
            implicitWidth: 360 * root.s
            implicitHeight: 58 * root.s + Mochi.shadowSmall
            SequentialAnimation {
                id: shake
                NumberAnimation { target: pillFace; property: "x"; to: -12; duration: 50 }
                NumberAnimation { target: pillFace; property: "x"; to: 12; duration: 70 }
                NumberAnimation { target: pillFace; property: "x"; to: -8; duration: 70 }
                NumberAnimation { target: pillFace; property: "x"; to: 0; duration: 60 }
            }
            Rectangle {
                x: pillFace.x; y: Mochi.shadowSmall
                width: pillFace.width; height: pillFace.height; radius: pillFace.radius
                color: Mochi.ink
            }
            Rectangle {
                id: pillFace
                width: parent.width
                height: 58 * root.s
                radius: height / 2
                color: Mochi.paper
                border.width: Mochi.border
                border.color: root.welcome && root.guardOn ? "#5fa27a" : GlobalStates.screenUnlockFailed ? root.nopeColor : Mochi.ink

                TextInput {
                    id: passwordBox
                    anchors.fill: parent
                    opacity: 0 // the dots below show the length; the text itself is never drawn
                    echoMode: TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData
                    enabled: !root.context.unlockInProgress
                    onTextChanged: root.context.currentText = text
                    onAccepted: root.context.tryUnlock(root.ctrlHeld)
                    Keys.onPressed: event => root.context.resetClearTimer()
                    Connections {
                        target: root.context
                        function onCurrentTextChanged() {
                            if (passwordBox.text !== root.context.currentText) passwordBox.text = root.context.currentText;
                        }
                    }
                }
                Row {
                    anchors { left: parent.left; leftMargin: 22 * root.s; verticalCenter: parent.verticalCenter }
                    width: parent.width - 22 * root.s - submit.width - 24 * root.s
                    clip: true
                    spacing: 8 * root.s
                    Repeater {
                        model: Math.min(root.context.currentText.length, 18) + 1
                        delegate: Rectangle {
                            required property int index
                            width: 12 * root.s; height: width; radius: width / 2
                            // typed characters are ink, the next slot is a faint dot
                            color: index < root.context.currentText.length ? Mochi.ink : Mochi.line
                        }
                    }
                }
                Rectangle {
                    id: submit
                    anchors { right: parent.right; rightMargin: 8 * root.s; verticalCenter: parent.verticalCenter }
                    width: 42 * root.s; height: width; radius: width / 2
                    color: Mochi.accent
                    border.width: Mochi.border; border.color: Mochi.ink
                    Text {
                        anchors.centerIn: parent
                        text: "→"
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18 * root.s; font.weight: Font.DemiBold
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.context.tryUnlock(root.ctrlHeld)
                    }
                }
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12 * root.s
            text: root.welcome && root.guardOn ? "welcome back"
                : root.context.unlockInProgress ? "checking…"
                : GlobalStates.screenUnlockFailed ? (root.guardOn ? "nope. try again" : "that's not it, try again")
                : root.guardOn && root.context.currentText.length > 0 ? "not looking, promise"
                : root.guardOn && !root.context.fingerprintsConfigured ? "type to unlock"
                : root.context.fingerprintsConfigured ? "type to wake mochi up · or touch the sensor"
                : "type to wake mochi up"
            color: root.welcome && root.guardOn ? "#5fa27a" : GlobalStates.screenUnlockFailed ? root.nopeColor : Mochi.inkSoft
            font.family: Mochi.font; font.pixelSize: 14 * root.s
        }
    }

    // Bottom-left chips: battery and wi-fi
    Row {
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 40 * root.s; bottomMargin: 34 * root.s }
        spacing: 10 * root.s
        Chip {
            visible: Battery.available
            text: `${Math.round(Battery.percentage * 100)}%${Battery.isCharging ? " · charging" : ""}`
        }
        Chip {
            text: Network.ethernet ? "ethernet" : !Network.wifiEnabled ? "wi-fi off"
                : `wi-fi · ${Network.networkName || "offline"}`
        }
    }

    // Bottom-right media pill
    Rectangle {
        visible: MprisController.activePlayer !== null
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 40 * root.s; bottomMargin: 34 * root.s }
        implicitWidth: mediaRow.implicitWidth + 26 * root.s
        implicitHeight: mediaRow.implicitHeight + 16 * root.s
        radius: height / 2
        color: Mochi.paper
        border.width: Mochi.border; border.color: Mochi.ink
        RowLayout {
            id: mediaRow
            anchors { left: parent.left; leftMargin: 16 * root.s; verticalCenter: parent.verticalCenter }
            spacing: 12 * root.s
            Rectangle {
                implicitWidth: 32 * root.s; implicitHeight: 32 * root.s; radius: 8 * root.s
                color: Mochi.mint
                border.width: 2; border.color: Mochi.ink
                clip: true
                Image {
                    anchors.fill: parent; anchors.margins: 2
                    source: MprisController.activePlayer?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                    visible: status === Image.Ready
                }
            }
            Column {
                Text {
                    width: Math.min(implicitWidth, 260 * root.s); elide: Text.ElideRight
                    text: MprisController.activePlayer?.trackTitle || "nothing playing"
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 * root.s; font.weight: Font.DemiBold
                }
                Text {
                    width: Math.min(implicitWidth, 260 * root.s); elide: Text.ElideRight
                    text: MprisController.activePlayer?.trackArtist || ""
                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 * root.s
                }
            }
            Rectangle {
                implicitWidth: 34 * root.s; implicitHeight: 34 * root.s; radius: width / 2
                color: Mochi.accent
                border.width: Mochi.border; border.color: Mochi.ink
                MochiSvg {
                    anchors.centerIn: parent; width: 16 * root.s; height: width
                    svg: MprisController.isPlaying
                        ? MochiArt.svg(24, 24, `<g fill="#4a3530"><rect x="7" y="6" width="3.5" height="12" rx="1.2"/><rect x="13.5" y="6" width="3.5" height="12" rx="1.2"/></g>`)
                        : MochiArt.svg(24, 24, `<path d="M8 5.5v13l10.5-6.5z" fill="#4a3530"/>`)
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MprisController.togglePlaying() }
            }
        }
    }

    component Chip: Rectangle {
        property alias text: chipText.text
        implicitWidth: chipText.implicitWidth + 28 * root.s
        implicitHeight: chipText.implicitHeight + 16 * root.s
        radius: height / 2
        color: Mochi.paper
        border.width: Mochi.border; border.color: Mochi.ink
        Text {
            id: chipText
            anchors.centerIn: parent
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 * root.s
        }
    }
}
