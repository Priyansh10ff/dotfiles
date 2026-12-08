pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.modules.mochi
import qs.modules.mochi.life

// MOCHI-OS batch 3 on screen. Each part exists only while it has something to show:
//   asks (top centre), the visitor (#3, next to your mochi), doodle notes, your mochi's "out
//   visiting" spot, the doodle pad, the portal edges (#13), the received stack, live-window
//   chips (#22), the lender's job card (#24).
Scope {
    id: root
    readonly property ShellScreen screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    readonly property bool up: MochiConfig.link && MochiLink.connected && !MochiConfig.locked
    readonly property real s: (screen?.width ?? 1440) / 1440          // the desktop's board scale
    readonly property real u: (screen?.height ?? 1280) / 1280
    function human(n) { return n < 1024 ? `${n} bytes` : n < 1048576 ? `${(n / 1024).toFixed(1)} KB` : n < 1073741824 ? `${(n / 1048576).toFixed(1)} MB` : `${(n / 1073741824).toFixed(2)} GB`; }

    // ---------------------------------------------------------------- asks
    LazyLoader {
        active: root.up && MochiLink.asks.length > 0
        component: PanelWindow {
            id: askWin
            screen: root.screen
            WlrLayershell.namespace: "quickshell:mochiLinkAsk"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true }
            margins.top: 70
            implicitWidth: 480
            implicitHeight: askCol.implicitHeight + 10
            color: "transparent"
            ColumnLayout {
                id: askCol
                width: parent.width
                spacing: 10
                Repeater {
                    model: MochiLink.asks
                    delegate: Rectangle {
                        id: ask
                        required property var modelData
                        readonly property var a: modelData
                        Layout.fillWidth: true
                        implicitHeight: ac.implicitHeight + 28
                        radius: 22; color: Mochi.paper
                        border.width: 3; border.color: Mochi.ink
                        ColumnLayout {
                            id: ac
                            x: 16; y: 14; width: parent.width - 32
                            spacing: 6
                            RowLayout {
                                spacing: 10
                                FriendMochi {
                                    implicitWidth: 40
                                    blush: MochiLink.friend(ask.a.fp)?.color ?? Mochi.line
                                    hat: MochiLink.friend(ask.a.fp)?.hat ?? ""
                                }
                                Text {
                                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                                    text: ask.a.text
                                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold
                                }
                            }
                            Text {
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                visible: text !== ""
                                text: ask.a.cap === "gpu" ? `command: ${ask.a.cmd}\nimage: ${ask.a.image} · no network, nothing from your home, ${Math.round((ask.a.limit ?? 7200) / 3600)} h at most. your nvidia card wakes while it runs.`
                                    : ask.a.cap === "windows" ? "it runs on their laptop; you see and use only that window. it opens in a bubble here: it can't reach your files or network."
                                    : ask.a.cap === "files" ? "saved to ~/Downloads/Mochi. nothing is opened or run."
                                    : ask.a.cap === "visits" ? "only their mochi comes over. it sees nothing on your screen."
                                    : ""
                                color: Mochi.inkSoft; font.family: ask.a.cap === "gpu" ? Mochi.monoFont : Mochi.font; font.pixelSize: 12
                            }
                            RowLayout {
                                spacing: 8
                                OsButton {
                                    text: ({ visits: "let them in", files: "accept", windows: "show it", gpu: "run it" })[ask.a.cap] ?? "yes"
                                    fill: Mochi.mint
                                    onClicked: MochiLink.answer(ask.a.id, true)
                                }
                                OsButton {
                                    text: ({ visits: "not now", files: "decline", windows: "no thanks", gpu: "no" })[ask.a.cap] ?? "no"
                                    onClicked: MochiLink.answer(ask.a.id, false)
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: `${Math.max(0, Math.round(ask.a.deadline - Date.now() / 1000))} s`
                                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- #3 visitors (next to your mochi)
    Variants {
        // keyed by the friend's key (a string), so a state update doesn't re-create the visitor
        model: root.up && MochiConfig.visits ? MochiLink.visitors.slice(0, 2).map(v => v.fp) : []
        delegate: PanelWindow {
            id: vw
            required property string modelData
            readonly property int index: Math.max(0, MochiLink.visitors.findIndex(x => x.fp === modelData))
            readonly property var v: MochiLink.visitors.find(x => x.fp === modelData) ?? ({ fp: modelData, name: "", color: "#ffb3a7", hat: "", since: 0 })
            screen: Quickshell.screens[0]
            readonly property real s: (screen?.width ?? 1440) / 1440
            WlrLayershell.namespace: "quickshell:mochiVisitor"
            WlrLayershell.layer: WlrLayer.Bottom
            exclusionMode: ExclusionMode.Ignore
            anchors { left: true; right: true; top: true }
            margins.top: 470 * s - 60 * s
            implicitHeight: 400 * s
            color: "transparent"
            mask: Region { item: vchips }
            readonly property real homeX: (1060 - 245 - vw.index * 230) * s
            property string face: "happy"
            property real bx: -260 * s
            Component.onCompleted: walkIn.start()
            NumberAnimation { id: walkIn; target: vw; property: "bx"; from: -260 * vw.s; to: vw.homeX; duration: 2600; easing.type: Easing.OutQuad }
            Timer { id: faceTimer; interval: 3200; onTriggered: vw.face = "happy" }
            Connections {
                target: MochiLink
                function onAct(side, fp, a, from) {
                    if (side !== "in" || fp !== vw.v.fp) return;
                    if (a === "wave") { vw.face = "wave"; faceTimer.interval = 3200; faceTimer.restart(); }
                    else if (a === "nap") { vw.face = "nap"; faceTimer.interval = 20000; faceTimer.restart(); MochiMood.poke("nap"); }
                    else if (a === "play") { playAnim.restart(); MochiLife.bounce(); }
                }
            }
            SequentialAnimation {
                id: playAnim
                loops: 3
                NumberAnimation { target: body; property: "hop"; to: -30 * vw.s; duration: 200; easing.type: Easing.OutQuad }
                NumberAnimation { target: body; property: "hop"; to: 0; duration: 260; easing.type: Easing.OutBounce }
                ScriptAction { script: MochiLife.bounce() }
                PauseAnimation { duration: 300 }
            }

            Item {
                id: body
                property real hop: 0
                x: vw.bx; y: 40 * vw.s + hop
                width: 230 * vw.s; height: 230 * vw.s
                SequentialAnimation on rotation {        // a little waddle while walking in
                    running: walkIn.running; loops: Animation.Infinite
                    NumberAnimation { to: -4; duration: 220 }
                    NumberAnimation { to: 4; duration: 220 }
                    onRunningChanged: if (!running) body.rotation = 0
                }
                FriendMochi { anchors.fill: parent; blush: vw.v.color; hat: vw.v.hat; face: vw.face }
                Rectangle {                              // name over the head
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: -6 * vw.s }
                    width: nameT.implicitWidth + 22; height: 28; radius: 14
                    color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
                    Text {
                        id: nameT
                        anchors.centerIn: parent
                        text: walkIn.running || Date.now() / 1000 - vw.v.since < 12 ? `hi! visiting from ${vw.v.name}` : vw.v.name
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.DemiBold
                    }
                }
            }
            Row {
                id: vchips
                visible: !walkIn.running
                x: vw.homeX - 40 * vw.s
                y: 40 * vw.s + 240 * vw.s
                spacing: 6
                OsButton { text: "wave"; size: 12; onClicked: MochiLink.hostAct(vw.v.fp, "wave") }
                OsButton { text: "play together"; size: 12; fill: Mochi.butter; onClicked: { MochiLink.hostAct(vw.v.fp, "play"); playAnim.restart(); } }
                OsButton { text: "nap side by side"; size: 12; onClicked: { MochiLink.hostAct(vw.v.fp, "nap"); vw.face = "nap"; faceTimer.interval = 20000; faceTimer.restart(); MochiMood.poke("nap"); } }
                OsButton { text: "send home"; size: 12; fill: "#ffb3a7"; onClicked: MochiLink.hostAct(vw.v.fp, "home") }
            }
        }
    }

    // ---------------------------------------------------------------- doodle notes left for you
    LazyLoader {
        active: root.up && (MochiLink.st.notes ?? []).length > 0
        component: PanelWindow {
            screen: Quickshell.screens[0]
            WlrLayershell.namespace: "quickshell:mochiNotes"
            WlrLayershell.layer: WlrLayer.Bottom
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; right: true }
            margins { top: 90; right: 40 }
            implicitWidth: 270
            implicitHeight: notesCol.implicitHeight + 12
            color: "transparent"
            Column {
                id: notesCol
                spacing: 14
                Repeater {
                    model: (MochiLink.st.notes ?? []).slice(-4).reverse()
                    delegate: Item {
                        id: note
                        required property var modelData
                        required property int index
                        width: 260; height: 210
                        rotation: [-2, 1.5, -1, 2][note.index % 4]
                        Rectangle { y: 5; width: parent.width; height: parent.height - 5; radius: 14; color: Mochi.ink }
                        Rectangle {
                            width: parent.width; height: parent.height - 5; radius: 14
                            color: Mochi.butter; border.width: 3; border.color: Mochi.ink
                            Canvas {
                                id: cv
                                x: 14; y: 12; width: parent.width - 28; height: 120
                                onPaint: {
                                    const g = getContext("2d");
                                    g.reset();
                                    g.strokeStyle = "#4a3530"; g.lineWidth = 3.5; g.lineCap = "round"; g.lineJoin = "round";
                                    for (const st of note.modelData.strokes ?? []) {
                                        g.beginPath();
                                        st.forEach((p, i) => i ? g.lineTo(p[0] * width, p[1] * height) : g.moveTo(p[0] * width, p[1] * height));
                                        if (st.length === 1) g.lineTo(st[0][0] * width + 0.5, st[0][1] * height);
                                        g.stroke();
                                    }
                                }
                                Component.onCompleted: requestPaint()
                            }
                            Text {
                                x: 14; y: 136; width: parent.width - 28
                                text: note.modelData.text
                                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.DemiBold
                            }
                            Text {
                                x: 14; anchors { bottom: parent.bottom; bottomMargin: 10 }
                                text: `from ${note.modelData.name}`
                                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
                            }
                            Rectangle {
                                anchors { right: parent.right; top: parent.top; margins: 8 }
                                width: 26; height: 26; radius: 13; color: Mochi.paper; border.width: 2; border.color: Mochi.ink
                                Text { anchors.centerIn: parent; text: "×"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.Bold }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MochiLink.dismissNote(note.modelData.id) }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- your mochi is out visiting
    Variants {
        model: root.up && MochiLink.visitOut ? Quickshell.screens : []
        delegate: PanelWindow {
            id: ow
            required property var modelData
            screen: modelData
            readonly property real s: modelData.width / 1440
            readonly property var out: MochiLink.visitOut
            readonly property var fr: MochiLink.friend(out?.fp ?? "")
            WlrLayershell.namespace: "quickshell:mochiAway"
            WlrLayershell.layer: WlrLayer.Bottom
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; left: true }
            margins { left: 1060 * s - 80 * s; top: 470 * s - 30 * s }
            implicitWidth: 460 * s
            implicitHeight: 380 * s
            color: "transparent"
            mask: Region { item: ochips }
            property string reply: ""
            Timer { id: replyTimer; interval: 4000; onTriggered: ow.reply = "" }
            Connections {
                target: MochiLink
                function onAct(side, fp, a, from) {
                    if (side !== "out" || from !== "host") return;
                    ow.reply = ({ wave: `${ow.out?.name ?? "they"} waved back`, play: "playing together", nap: "napping side by side" })[a] ?? "";
                    replyTimer.restart();
                }
            }
            FriendMochi {
                x: 80 * ow.s + 20 * ow.s; y: 0
                width: 260 * ow.s; height: 260 * ow.s
                dashed: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 250 * ow.s
                text: ow.reply || `out visiting · at ${ow.out?.name ?? ""}'s`
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15 * ow.s; font.weight: Font.DemiBold
            }
            Flow {
                id: ochips
                x: 10 * ow.s; y: 280 * ow.s
                width: parent.width - 20 * ow.s
                spacing: 6
                OsButton { text: "wave"; size: 12; onClicked: MochiLink.visitAct("wave") }
                OsButton { text: "play together"; size: 12; fill: Mochi.butter; onClicked: MochiLink.visitAct("play") }
                OsButton { text: "nap side by side"; size: 12; onClicked: MochiLink.visitAct("nap") }
                OsButton { text: "leave a doodle note"; size: 12; fill: Mochi.mint; onClicked: MochiLink.doodleOpen = true }
                OsButton { text: "come home"; size: 12; fill: "#ffb3a7"; onClicked: MochiLink.visitAct("home") }
            }
        }
    }

    // ---------------------------------------------------------------- doodle pad
    LazyLoader {
        active: root.up && MochiLink.doodleOpen && !!MochiLink.visitOut
        component: PanelWindow {
            id: pad
            screen: root.screen
            WlrLayershell.namespace: "quickshell:mochiDoodle"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            property var strokes: []
            property var cur: []
            function finish() {
                if (cur.length) { strokes = strokes.concat([cur]).slice(0, 60); cur = []; }
            }
            Rectangle { anchors.fill: parent; color: Mochi.ink; opacity: 0.2 }
            MouseArea { anchors.fill: parent; onClicked: MochiLink.doodleOpen = false }
            Rectangle {
                anchors.centerIn: parent
                width: 560; height: padCol.implicitHeight + 36
                radius: 26; color: Mochi.paper; border.width: 3; border.color: Mochi.ink
                MouseArea { anchors.fill: parent }
                focus: true
                Keys.onEscapePressed: MochiLink.doodleOpen = false
                ColumnLayout {
                    id: padCol
                    x: 18; y: 18; width: parent.width - 36
                    spacing: 10
                    Text { text: `a note for ${MochiLink.visitOut?.name ?? ""}`; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.DemiBold }
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 240
                        radius: 14; color: Mochi.butter; border.width: 2.5; border.color: Mochi.ink
                        Canvas {
                            id: drawCv
                            anchors { fill: parent; margins: 6 }
                            onPaint: {
                                const g = getContext("2d");
                                g.reset();
                                g.strokeStyle = "#4a3530"; g.lineWidth = 3.5; g.lineCap = "round"; g.lineJoin = "round";
                                for (const st of pad.strokes.concat([pad.cur])) {
                                    if (!st.length) continue;
                                    g.beginPath();
                                    st.forEach((p, i) => i ? g.lineTo(p[0] * width, p[1] * height) : g.moveTo(p[0] * width, p[1] * height));
                                    g.stroke();
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.CrossCursor
                                function pt(m) { return [Math.max(0, Math.min(1, m.x / width)), Math.max(0, Math.min(1, m.y / height))]; }
                                onPressed: m => { pad.cur = [pt(m)]; drawCv.requestPaint(); }
                                onPositionChanged: m => {
                                    const p = pt(m), l = pad.cur[pad.cur.length - 1];
                                    if (!l || Math.hypot((p[0] - l[0]) * width, (p[1] - l[1]) * height) < 3 || pad.cur.length >= 400) return;
                                    pad.cur = pad.cur.concat([p]);
                                    drawCv.requestPaint();
                                }
                                onReleased: { pad.finish(); drawCv.requestPaint(); }
                            }
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 38; radius: 19
                        color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
                        TextInput {
                            id: noteText
                            anchors { fill: parent; leftMargin: 16; rightMargin: 12 }
                            verticalAlignment: TextInput.AlignVCenter
                            maximumLength: 140
                            focus: true
                            clip: true
                            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15
                            Text { visible: !noteText.text; text: "a short line (optional)"; color: Mochi.disabled; font: noteText.font; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                    RowLayout {
                        spacing: 8
                        OsButton {
                            text: "leave it"; fill: Mochi.mint
                            enabledLook: pad.strokes.length > 0 || noteText.text.trim() !== ""
                            onClicked: {
                                if (!enabledLook) return;
                                MochiLink.visitAct("note", { text: noteText.text.trim(), strokes: pad.strokes });
                                MochiLink.doodleOpen = false;
                            }
                        }
                        OsButton { text: "clear"; onClicked: { pad.strokes = []; pad.cur = []; drawCv.requestPaint(); } }
                        OsButton { text: "cancel"; onClicked: MochiLink.doodleOpen = false }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- #13 portal edges
    readonly property bool portalOn: up && MochiConfig.portal && !MochiLink.off && MochiLink.online.length > 0
        && !MochiConfig.fullscreen
    property string carrySide: "right"
    Variants {
        model: root.portalOn ? ["left", "right"] : []
        delegate: PanelWindow {
            id: edge
            required property string modelData
            screen: root.screen
            WlrLayershell.namespace: "quickshell:mochiPortal"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: edge.modelData === "left"; right: edge.modelData === "right" }
            readonly property bool picking: MochiLink.portalFiles.length > 0 && root.carrySide === edge.modelData
            readonly property bool open: drop.containsDrag || picking || holdOpen.running
            implicitWidth: open ? 280 : 3             // 3 px: inside the 5 px window gap
            color: "transparent"
            Timer { id: holdOpen; interval: 500 }
            Timer { interval: 20000; running: edge.picking; onTriggered: MochiLink.portalFiles = [] }
            DropArea {
                id: drop
                anchors.fill: parent
                keys: ["text/uri-list"]
                onExited: holdOpen.restart()
                onDropped: d => {
                    if (!d.hasUrls || !d.urls.length) return;
                    root.carrySide = edge.modelData;
                    MochiLink.offerFiles(d.urls.map(u => u.toString()));
                    d.accept(Qt.CopyAction);
                }
            }
            Item {
                visible: edge.open
                anchors.fill: parent
                Rectangle {                                // the portal ring
                    id: ring
                    width: 220; height: 220; radius: 110
                    anchors.verticalCenter: parent.verticalCenter
                    x: edge.modelData === "left" ? -110 + 30 : parent.width - 110 - 30
                    color: Qt.rgba(1, 0.7, 0.65, 0.22)
                    border.width: 0
                    MochiDashedOutline {
                        anchors.fill: parent
                        radius: 110; strokeWidth: 5; strokeColor: Mochi.alert
                        RotationAnimation on rotation { running: edge.open; loops: Animation.Infinite; from: 0; to: 360; duration: 9000 }
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    x: edge.modelData === "left" ? 150 : 14
                    width: 120
                    spacing: 6
                    Text {
                        width: parent.width; wrapMode: Text.WordWrap
                        text: edge.picking ? "to whom?" : MochiLink.online.length === 1 ? `drop to send to ${MochiLink.online[0].name}` : "drop, then pick a friend"
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold
                    }
                    Repeater {
                        model: edge.picking ? MochiLink.online : []
                        delegate: OsButton {
                            required property var modelData
                            text: modelData.name; size: 13; fill: Mochi.mint
                            onClicked: { MochiLink.sendFiles(modelData.fp, MochiLink.portalFiles); MochiLink.portalFiles = []; }
                        }
                    }
                }
            }
        }
    }
    // the mochi carries the card off-screen, then the transfer card shows progress
    LazyLoader {
        id: carryLoader
        active: false
        component: PanelWindow {
            screen: root.screen
            WlrLayershell.namespace: "quickshell:mochiCarry"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors { left: true; right: true; bottom: true }
            margins.bottom: 110
            implicitHeight: 170
            color: "transparent"
            mask: Region {}
            Item {
                id: carrier
                width: 150; height: 150
                y: 10
                property real hop: 0
                FriendMochi { anchors.fill: parent; y: carrier.hop; blush: MochiFlavour.target; hat: MochiLife.hat === "crown" ? "" : MochiLife.hat }
                Rectangle {                     // the file card held up
                    x: 50; y: -4 + carrier.hop; width: 52; height: 62; radius: 8; rotation: -8
                    color: Mochi.paper; border.width: 3; border.color: Mochi.ink
                    Rectangle { x: 10; y: 14; width: 30; height: 4; radius: 2; color: Mochi.line }
                    Rectangle { x: 10; y: 24; width: 24; height: 4; radius: 2; color: Mochi.line }
                }
                SequentialAnimation on hop { running: carryAnim.running; loops: Animation.Infinite
                    NumberAnimation { to: -10; duration: 160 } NumberAnimation { to: 0; duration: 160 } }
            }
            NumberAnimation {
                id: carryAnim
                target: carrier; property: "x"; duration: 1800; easing.type: Easing.InQuad
                from: (root.screen?.width ?? 1440) / 2 - 75
                to: root.carrySide === "left" ? -200 : (root.screen?.width ?? 1440) + 50
                running: true
                onFinished: carryLoader.active = false
            }
        }
    }
    Connections {
        target: MochiLink
        function onSent(fp) { carryLoader.active = false; carryLoader.active = true; }
    }
    LazyLoader {                                   // transfers in flight
        active: root.up && (MochiLink.st.transfers ?? []).length > 0
        component: PanelWindow {
            screen: root.screen
            WlrLayershell.namespace: "quickshell:mochiTransfers"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors { bottom: true }
            margins.bottom: 30
            implicitWidth: 420
            implicitHeight: trCol.implicitHeight + 8
            color: "transparent"
            mask: Region {}
            Column {
                id: trCol
                width: parent.width
                spacing: 8
                Repeater {
                    model: MochiLink.st.transfers ?? []
                    delegate: Rectangle {
                        id: tr
                        required property var modelData
                        readonly property real frac: modelData.total > 0 ? modelData.done / modelData.total : 0
                        width: parent.width; height: 56; radius: 28
                        color: Mochi.paper; border.width: 3; border.color: modelData.state === "failed" ? Mochi.alert : Mochi.ink
                        Canvas {                    // progress ring
                            x: 10; y: 8; width: 40; height: 40
                            property real f: tr.frac
                            onFChanged: requestPaint()
                            onPaint: {
                                const g = getContext("2d"); g.reset();
                                g.lineWidth = 5; g.strokeStyle = "#e5d2c4";
                                g.beginPath(); g.arc(20, 20, 16, 0, Math.PI * 2); g.stroke();
                                g.strokeStyle = "#e07a6a"; g.lineCap = "round";
                                g.beginPath(); g.arc(20, 20, 16, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * f); g.stroke();
                            }
                        }
                        Text {
                            x: 60; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 76
                            elide: Text.ElideRight
                            text: {
                                const m = tr.modelData, what = m.files.length === 1 ? m.files[0] : `${m.files.length} files`;
                                if (m.state === "failed") return `${what}: ${m.why ?? "didn't go through"}`;
                                if (m.state === "done") return m.dir === "out" ? `${what} is at ${m.name}'s` : `got ${what} from ${m.name}`;
                                if (m.state === "asking") return `asking ${m.name}…`;
                                if (m.state === "hashing") return `getting ${what} ready…`;
                                return `${m.dir === "out" ? "to" : "from"} ${m.name} · ${what} · ${Math.round(tr.frac * 100)}%`;
                            }
                            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14
                        }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- received stack (like the screenshot stack)
    property bool recvOpen: false
    readonly property real lastRecv: (MochiLink.st.received ?? [])[0]?.time ?? 0
    onLastRecvChanged: if (lastRecv > Date.now() / 1000 - 30) { recvOpen = true; recvTuck.interval = 20000; recvTuck.restart(); }
    Timer { id: recvTuck; interval: 20000; onTriggered: root.recvOpen = false }
    LazyLoader {
        active: root.up && MochiConfig.portal && (MochiLink.st.received ?? []).length > 0 && !MochiConfig.fullscreen
        component: PanelWindow {
            id: recvWin
            screen: root.screen
            WlrLayershell.namespace: "quickshell:mochiReceived"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors { bottom: true; right: true }
            margins { right: root.recvOpen ? 24 * root.u : 0; bottom: 470 * root.u }
            implicitWidth: root.recvOpen ? 300 * root.u : 34 * root.u
            implicitHeight: root.recvOpen ? 260 * root.u : 90 * root.u
            color: "transparent"
            readonly property var items: (MochiLink.st.received ?? []).slice(0, 5)
            HoverHandler {
                onHoveredChanged: {
                    if (hovered) { root.recvOpen = true; recvTuck.stop(); }
                    else { recvTuck.interval = 3000; recvTuck.restart(); }
                }
            }
            Rectangle {                         // tucked tab
                visible: !root.recvOpen
                anchors.fill: parent
                anchors.rightMargin: -14
                topLeftRadius: 14; bottomLeftRadius: 14
                color: Mochi.paper; border.width: Mochi.border; border.color: Mochi.ink
                Column {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: -6
                    spacing: 6 * root.u
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 14 * root.u; height: 18 * root.u; radius: 3; color: Mochi.butter; border.width: 2; border.color: Mochi.ink }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: (MochiLink.st.received ?? []).length; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 * root.u; font.weight: Font.DemiBold }
                }
            }
            Item {
                visible: root.recvOpen
                anchors.fill: parent
                Rectangle { y: 6 * root.u; width: parent.width; height: parent.height - 6 * root.u; radius: 24 * root.u; color: Mochi.ink }
                Rectangle {
                    width: parent.width; height: parent.height - 6 * root.u
                    radius: 24 * root.u; color: Mochi.paper; border.width: Mochi.border; border.color: Mochi.ink
                    Text { x: 18 * root.u; y: 14 * root.u; text: "received"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16 * root.u; font.weight: Font.Bold }
                    Text { // MOCHI-WIN #2: forget the list (the files stay in ~/Downloads/mochi)
                        anchors { right: parent.right; rightMargin: 18 * root.u }
                        y: 16 * root.u
                        text: "clear"; color: rcl.containsMouse ? Mochi.ink : Mochi.inkSoft
                        font.family: Mochi.font; font.pixelSize: 13 * root.u; font.underline: rcl.containsMouse
                        MouseArea { id: rcl; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MochiLink.clearReceived() }
                    }
                    Item {
                        id: rpile
                        x: 40 * root.u; y: 50 * root.u
                        width: 220 * root.u; height: 120 * root.u
                        readonly property var rot: [-1.5, 5, -6, 3.5, -3]
                        readonly property var backs: ["#fffaf5", "#ffe8a3", "#cfe8d4", "#cfe3f5", "#ffd9d2"]
                        Repeater {
                            model: recvWin.items
                            delegate: Item {
                                id: rc
                                required property var modelData
                                required property int index
                                z: 10 - index
                                width: rpile.width; height: 100 * root.u
                                x: [0, 10, -10, 6, -6][index] * root.u; y: index * -3 * root.u
                                rotation: rpile.rot[index]
                                Rectangle { y: 4 * root.u; width: parent.width; height: parent.height; radius: 10 * root.u; color: Mochi.ink }
                                Rectangle {
                                    anchors.fill: parent; radius: 10 * root.u
                                    color: rc.index === 0 ? Mochi.paper : rpile.backs[rc.index]
                                    border.width: Mochi.border; border.color: Mochi.ink
                                    Column {               // no preview: received files are never opened or decoded
                                        visible: rc.index === 0
                                        x: 14 * root.u; y: 12 * root.u; width: parent.width - 28 * root.u
                                        spacing: 4 * root.u
                                        Text { width: parent.width; elide: Text.ElideMiddle; text: rc.modelData.name; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15 * root.u; font.weight: Font.DemiBold }
                                        Text { text: `from ${rc.modelData.from} · ${root.human(rc.modelData.size)}`; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 * root.u }
                                        Text { text: "in ~/Downloads/Mochi"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 * root.u }
                                    }
                                }
                            }
                        }
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.height - height - 16 * root.u
                        spacing: 6 * root.u
                        OsButton { text: "show in folder"; size: 13 * root.u; fill: Mochi.accent; onClicked: MochiLink.showInFolder((MochiLink.st.received ?? [])[0]?.path ?? "") }
                        OsButton { text: "clear"; size: 13 * root.u; onClicked: MochiLink.clearReceived() }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- #22 live-window chips
    LazyLoader {
        active: root.up && (MochiLink.st.windows ?? []).some(w => w.dir === "in")
        component: Variants {
            model: Quickshell.screens
            delegate: PanelWindow {
                id: lwin
                required property var modelData
                screen: modelData
                WlrLayershell.namespace: "quickshell:mochiLive"
                WlrLayershell.layer: WlrLayer.Top
                exclusionMode: ExclusionMode.Ignore
                anchors { top: true; bottom: true; left: true; right: true }
                color: "transparent"
                mask: Region { item: liveChips }
                readonly property var mon: HyprlandData.monitors.find(m => m.name === modelData.name) ?? null
                readonly property var chips: {
                    if (!mon) return [];
                    const out = [];
                    for (const s of MochiLink.st.windows ?? []) {
                        if (s.dir !== "in") continue;
                        for (const a of s.addrs ?? []) {
                            const w = HyprlandData.windowList.find(x => x.address === a);
                            if (w && w.workspace?.id === mon.activeWorkspace?.id)
                                out.push({ sid: s.sid, name: s.name, x: w.at[0] - mon.x + 14, y: w.at[1] - mon.y - 14 });
                        }
                    }
                    return out;
                }
                Item {
                    id: liveChips
                    anchors.fill: parent
                    Repeater {
                        model: lwin.chips
                        delegate: Rectangle {
                            id: chip
                            required property var modelData
                            x: modelData.x; y: Math.max(4, modelData.y)
                            width: chipRow.implicitWidth + 16; height: 28; radius: 14
                            color: "#ffb3a7"; border.width: 2.5; border.color: Mochi.ink
                            Row {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: 8
                                Text { text: `live from ${chip.modelData.name}`; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13; font.weight: Font.DemiBold }
                                Text {
                                    text: "cut"
                                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13; font.underline: true
                                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: MochiLink.cut(chip.modelData.sid) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- #24 lender: the job card
    LazyLoader {
        active: root.up && MochiLink.jobsRunning.length > 0
        component: PanelWindow {
            screen: root.screen
            WlrLayershell.namespace: "quickshell:mochiJob"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; right: true }
            margins { top: 70; right: 480 }
            implicitWidth: 400
            implicitHeight: jobCol.implicitHeight + 8
            color: "transparent"
            Column {
                id: jobCol
                width: parent.width
                spacing: 8
                Repeater {
                    model: MochiLink.jobsRunning
                    delegate: Rectangle {
                        id: jc
                        required property var modelData
                        width: parent.width; height: jcc.implicitHeight + 26
                        radius: 22; color: Mochi.paper; border.width: 3; border.color: Mochi.ink
                        ColumnLayout {
                            id: jcc
                            x: 16; y: 13; width: parent.width - 32
                            spacing: 6
                            Text {
                                text: `${jc.modelData.name}'s job is running on your ${jc.modelData.gpu ? "gpu" : "cpu"}`
                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold
                            }
                            Text {
                                Layout.fillWidth: true; elide: Text.ElideRight
                                text: jc.modelData.cmd
                                color: Mochi.ink; font.family: Mochi.monoFont; font.pixelSize: 12
                            }
                            RowLayout {
                                Text {
                                    Layout.fillWidth: true
                                    text: { const m = Math.floor((Date.now() / 1000 - jc.modelData.started) / 60); return `${m} min of ${Math.round(jc.modelData.limit / 3600)} h · no network · sealed box`; }
                                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
                                }
                                OsButton { text: "stop job"; fill: "#ffb3a7"; onClicked: MochiLink.stopJob(jc.modelData.jid) }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- #22 throw the focused window (Super+Alt+T)
    // A window that's already open can't move onto waypipe, so this offers to reopen that app as
    // "throwable" (fresh, shown only on the friend's laptop). The open window here stays as it is.
    property var throwCard: null          // { cls, title }
    GlobalShortcut {
        name: "mochiThrow"
        description: "Mochi: throw this app to a friend (reopens it as throwable)"
        onPressed: {
            const w = HyprlandData.activeWindow ?? null;
            if (!MochiConfig.liveWindow || !w || !w.class) return;
            root.throwCard = { cls: w.class, title: w.title || w.class };
        }
    }
    LazyLoader {
        active: root.up && root.throwCard !== null
        component: PanelWindow {
            screen: root.screen
            WlrLayershell.namespace: "quickshell:mochiThrow"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true }
            margins.top: 70
            implicitWidth: 500
            implicitHeight: tcCol.implicitHeight + 34
            color: "transparent"
            Timer { interval: 30000; running: true; onTriggered: root.throwCard = null }
            Rectangle {
                anchors.fill: parent
                radius: 24; color: Mochi.paper; border.width: 3; border.color: Mochi.ink
                focus: true
                Keys.onEscapePressed: root.throwCard = null
                ColumnLayout {
                    id: tcCol
                    x: 18; y: 17; width: parent.width - 36
                    spacing: 8
                    Text {
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                        text: "reopen this app as throwable"
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17; font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                        text: `${root.throwCard?.title ?? ""} was opened normally, so it can't be thrown. a fresh ${root.throwCard?.cls ?? ""} can open on your friend's laptop instead (this one stays here). it runs on your laptop; they can click and type in it, so they can do whatever it can do. only that window is shared. games and video will lag.`
                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: MochiLink.online
                            delegate: OsButton {
                                required property var modelData
                                text: `open at ${modelData.name}'s`; fill: "#ffb3a7"
                                onClicked: {
                                    Quickshell.execDetached([`${Quickshell.env("HOME")}/.local/bin/mochi-throw`, "--to", modelData.fp, "--yes", root.throwCard.cls]);
                                    root.throwCard = null;
                                }
                            }
                        }
                        Text { visible: MochiLink.online.length === 0; text: "no friend is online"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
                        OsButton { text: "cancel"; onClicked: root.throwCard = null }
                    }
                }
            }
        }
    }
}
