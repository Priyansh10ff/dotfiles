// Mochi SDDM theme (docs/mochi-kit K08). Qt 6, Theme-API 2.0.
// Uses only QtQuick + the greeter's context objects (sddm, userModel, sessionModel, keyboard, config).
import QtQuick

Rectangle {
    id: root
    width: 1440
    height: 900
    color: "#f7e9de"

    readonly property color ink: "#4a3530"
    readonly property color inkSoft: "#8a6f66"
    readonly property color paper: "#fffaf5"
    readonly property color accent: "#ffb3a7"
    readonly property color alert: "#e07a6a"
    readonly property color butter: "#ffe8a3"
    readonly property color mint: "#cfe8d4"
    readonly property color sky: "#cfe3f5"
    readonly property real s: Math.min(width / 1440, height / 900)

    FontLoader { id: fredoka; source: "assets/Fredoka-Variable.ttf" }
    readonly property string font: fredoka.status === FontLoader.Ready ? fredoka.name : "sans-serif"

    // ---- user and sessions ----
    property string userName: userModel.lastUser !== "" ? userModel.lastUser : firstUser
    property string firstUser: ""
    property string realName: ""
    Repeater {
        model: userModel
        delegate: Item {
            Component.onCompleted: {
                if (root.firstUser === "") root.firstUser = model.name;
                if (model.name === root.userName && model.realName) root.realName = model.realName;
            }
        }
    }
    property var sessionNames: []
    Repeater {
        model: sessionModel
        delegate: Item {
            Component.onCompleted: {
                const n = root.sessionNames.slice();
                n[index] = model.name;
                root.sessionNames = n;
            }
        }
    }
    function sessionIndex(name) {
        const i = sessionNames.indexOf(name);
        return i >= 0 ? i : -1;
    }
    readonly property int primaryIndex: sessionIndex(config.primarySession || "Hyprland")
    readonly property int secondaryIndex: sessionIndex(config.secondarySession || "Plasma (Wayland)")
    property int chosenSession: -1
    readonly property int currentSession: chosenSession >= 0 ? chosenSession
        : (primaryIndex >= 0 ? primaryIndex : sessionModel.lastIndex)

    property bool failed: false
    property bool busy: false
    function login() {
        if (busy) return;
        busy = true;
        failed = false;
        sddm.login(root.userName, password.text, root.currentSession);
    }
    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false;
            root.failed = true;
            password.text = "";
            password.forceActiveFocus();
            shake.restart();
        }
        function onLoginSucceeded() { root.busy = false; }
    }

    // ---- background: dough with a dot grid ----
    Image {
        anchors.fill: parent
        source: "assets/dots.svg"
        sourceSize: Qt.size(12, 12)
        fillMode: Image.Tile
        smooth: false
    }

    // Top-left: host
    Row {
        x: 40 * root.s; y: 34 * root.s
        spacing: 10 * root.s
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 12 * root.s; height: width; radius: width / 2
            color: root.accent; border.width: 2; border.color: root.ink
        }
        Text {
            text: sddm.hostName
            color: root.ink; font.family: root.font; font.pixelSize: 15 * root.s; font.weight: Font.Medium
        }
    }
    // Top-right: date and time
    Text {
        id: clock
        anchors { right: parent.right; rightMargin: 40 * root.s }
        y: 34 * root.s
        color: root.ink; font.family: root.font; font.pixelSize: 15 * root.s; font.weight: Font.Medium
        function refresh() {
            const d = new Date();
            const h = d.getHours();
            const t = `${h % 12 === 0 ? 12 : h % 12}:${String(d.getMinutes()).padStart(2, "0")} ${h >= 12 ? "pm" : "am"}`;
            text = Qt.locale("en_GB").toString(d, "ddd d MMM").toLowerCase() + " · " + t;
        }
        Component.onCompleted: refresh()
        Timer { interval: 10000; running: true; repeat: true; onTriggered: clock.refresh() }
    }

    // ---- login card ----
    Item {
        id: cardBox
        width: 500 * root.s
        height: card.height + 10 * root.s
        x: (root.width - width) / 2
        y: 150 * root.s
        Rectangle { // hard shadow
            y: 10 * root.s; width: card.width; height: card.height
            radius: card.radius; color: root.ink
        }
        Rectangle {
            id: card
            width: parent.width
            height: col.implicitHeight + 80 * root.s
            radius: 36 * root.s
            color: root.paper
            border.width: 3; border.color: root.ink

            Column {
                id: col
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 40 * root.s }
                spacing: 18 * root.s

                // A06 wake-up: mochi stretches and yawns once, then looks at you
                Image {
                    id: mochiFace
                    property bool yawning: true
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 150 * root.s; height: 130 * root.s
                    sourceSize: Qt.size(width * 2, height * 2)
                    source: root.failed ? "assets/mochi-oops.svg"
                        : yawning ? "assets/mochi-yawn.svg" : "assets/mochi-awake.svg"
                    transform: Scale { id: stretch; origin.x: mochiFace.width / 2; origin.y: mochiFace.height }
                    SequentialAnimation {
                        running: true
                        PauseAnimation { duration: 250 }
                        ParallelAnimation {
                            NumberAnimation { target: stretch; property: "yScale"; to: 1.12; duration: 650; easing.type: Easing.OutSine }
                            NumberAnimation { target: stretch; property: "xScale"; to: 0.93; duration: 650; easing.type: Easing.OutSine }
                        }
                        PauseAnimation { duration: 700 }
                        ParallelAnimation {
                            NumberAnimation { target: stretch; property: "yScale"; to: 1; duration: 450; easing.type: Easing.OutBack }
                            NumberAnimation { target: stretch; property: "xScale"; to: 1; duration: 450; easing.type: Easing.OutBack }
                        }
                        PropertyAction { target: mochiFace; property: "yawning"; value: false }
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    readonly property string who: (root.realName || root.userName).toLowerCase()
                    text: {
                        const h = new Date().getHours();
                        return h < 5 ? `up late, ${who}?` : h < 12 ? `good morning, ${who}`
                            : h < 17 ? `good afternoon, ${who}` : `good evening, ${who}`;
                    }
                    color: root.ink; font.family: root.font; font.pixelSize: 30 * root.s; font.weight: Font.DemiBold
                }

                // Password pill
                Rectangle {
                    id: pill
                    width: parent.width
                    height: 58 * root.s
                    radius: height / 2
                    color: "#ffffff"
                    border.width: 3; border.color: root.failed ? root.alert : root.ink
                    SequentialAnimation {
                        id: shake
                        NumberAnimation { target: pill; property: "x"; to: -12; duration: 50 }
                        NumberAnimation { target: pill; property: "x"; to: 12; duration: 70 }
                        NumberAnimation { target: pill; property: "x"; to: -8; duration: 70 }
                        NumberAnimation { target: pill; property: "x"; to: 0; duration: 60 }
                    }
                    TextInput {
                        id: password
                        anchors { left: parent.left; leftMargin: 22 * root.s; right: go.left; rightMargin: 10 * root.s; verticalCenter: parent.verticalCenter }
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        color: root.ink
                        font.family: root.font; font.pixelSize: 18 * root.s
                        clip: true
                        focus: true
                        enabled: !root.busy
                        Keys.onReturnPressed: root.login()
                        Keys.onEnterPressed: root.login()
                        Component.onCompleted: forceActiveFocus()
                        onTextChanged: if (text.length) root.failed = false
                        Text {
                            visible: password.text.length === 0
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.failed ? "that's not it, try again" : "password"
                            color: root.failed ? root.alert : root.inkSoft
                            font: password.font
                        }
                    }
                    Rectangle {
                        id: go
                        anchors { right: parent.right; rightMargin: 8 * root.s; verticalCenter: parent.verticalCenter }
                        width: 42 * root.s; height: width; radius: width / 2
                        color: goMouse.pressed ? "#f39a8c" : root.accent
                        border.width: 3; border.color: root.ink
                        Text {
                            anchors.centerIn: parent
                            text: "→"
                            color: root.ink; font.family: root.font; font.pixelSize: 18 * root.s; font.weight: Font.DemiBold
                        }
                        MouseArea { id: goMouse; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.login() }
                    }
                }

                // Session buttons
                Row {
                    width: parent.width
                    spacing: 10 * root.s
                    SessionButton {
                        width: second.visible ? parent.width - second.width - parent.spacing : parent.width
                        idx: root.primaryIndex
                        label: `session: ${config.primaryLabel || "hyprland"}`
                    }
                    SessionButton {
                        id: second
                        visible: root.secondaryIndex >= 0
                        idx: root.secondaryIndex
                        label: config.secondaryLabel || "kde plasma"
                        width: implicitWidth
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: keyboard.capsLock ? "caps lock is on" : "caps lock is off"
                    color: keyboard.capsLock ? root.alert : root.inkSoft
                    font.family: root.font; font.pixelSize: 13 * root.s
                    font.weight: keyboard.capsLock ? Font.DemiBold : Font.Normal
                }
            }
        }
    }

    // Bottom-left: label
    Text {
        x: 40 * root.s
        anchors { bottom: parent.bottom; bottomMargin: 44 * root.s }
        text: "sddm · mochi theme"
        color: root.inkSoft; font.family: root.font; font.pixelSize: 14 * root.s
    }
    // Bottom-right: sleep, restart, shut down
    Row {
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 40 * root.s; bottomMargin: 34 * root.s }
        spacing: 10 * root.s
        PowerButton { fill: root.sky; icon: "assets/sleep.svg"; visible: sddm.canSuspend; onClicked: sddm.suspend() }
        PowerButton { fill: root.butter; icon: "assets/restart.svg"; visible: sddm.canReboot; onClicked: sddm.reboot() }
        PowerButton { fill: root.accent; icon: "assets/power.svg"; visible: sddm.canPowerOff; onClicked: sddm.powerOff() }
    }

    component SessionButton: Rectangle {
        id: sb
        property int idx: -1
        property string label: ""
        readonly property bool active: root.currentSession === idx
        implicitWidth: sbText.implicitWidth + 36 * root.s
        height: 46 * root.s
        radius: height / 2
        color: active ? root.mint : root.paper
        border.width: 3; border.color: root.ink
        Text {
            id: sbText
            anchors.centerIn: parent
            text: sb.label
            color: root.ink; font.family: root.font; font.pixelSize: 15 * root.s; font.weight: Font.DemiBold
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: { if (sb.idx >= 0) root.chosenSession = sb.idx; password.forceActiveFocus(); }
        }
    }

    component PowerButton: Rectangle {
        id: pb
        property color fill
        property string icon
        signal clicked()
        width: 50 * root.s; height: width; radius: width / 2
        color: pbMouse.pressed ? Qt.darker(fill, 1.06) : fill
        border.width: 3; border.color: root.ink
        Image {
            anchors.centerIn: parent
            width: 22 * root.s; height: width
            sourceSize: Qt.size(width * 2, height * 2)
            source: pb.icon
        }
        MouseArea { id: pbMouse; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pb.clicked() }
    }
}
