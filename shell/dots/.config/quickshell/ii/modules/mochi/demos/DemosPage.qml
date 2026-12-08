pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.modules.common.widgets
import qs.modules.mochi
import qs.modules.mochi.demos

// MOCHI-OS-4 demos page (boards G01-G04): the dashboard's "demos" tab and the settings app's
// "demos" page. Four cards with their on/off; open one to run it. Helpers only run while a
// demo is open on screen (MochiDemos.live).
Item {
    id: page
    property bool compact: false             // settings page: a bit more room for the header
    implicitHeight: 400

    Component.onCompleted: MochiDemos.viewShown = true
    Component.onDestruction: { MochiDemos.viewShown = false; MochiDemos.open = ""; }
    onVisibleChanged: MochiDemos.viewShown = visible

    readonly property var order: ["qr", "photo", "shouts", "globe"]
    readonly property string cur: MochiDemos.open

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            OsButton { visible: page.cur !== ""; text: "‹ all demos"; onClicked: MochiDemos.open = "" }
            Text {
                text: page.cur ? MochiDemos.info[page.cur].title : "demos"
                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 20; font.weight: Font.DemiBold
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30; radius: 15
                color: Mochi.butter; border.width: 2; border.color: Mochi.ink
                Text {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                    text: "for showing people. runs on your own devices, or with someone who is watching and agreed."
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
                }
            }
        }

        // ---- the four cards ----
        GridLayout {
            visible: page.cur === ""
            Layout.fillWidth: true; Layout.fillHeight: true
            columns: 2; rowSpacing: 12; columnSpacing: 12
            Repeater {
                model: page.order
                delegate: Rectangle {
                    id: card
                    required property string modelData
                    readonly property var d: MochiDemos.info[modelData]
                    Layout.fillWidth: true; Layout.fillHeight: true
                    radius: 22; color: d.on ? Mochi.paper : Mochi.dough
                    border.width: Mochi.border; border.color: Mochi.ink
                    RowLayout {
                        anchors { fill: parent; margins: 16 }
                        spacing: 14
                        DemoIcon { kind: card.modelData; Layout.preferredWidth: 64; Layout.preferredHeight: 64 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: card.d.title; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                            Text { text: card.d.line; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13; Layout.fillWidth: true; elide: Text.ElideRight }
                            RowLayout {
                                spacing: 10
                                Layout.topMargin: 6
                                StyledSwitch { checked: card.d.on; onClicked: MochiDemos.setOn(card.modelData, checked) }
                                OsButton { text: "open"; fill: Mochi.accent; enabledLook: card.d.on; onClicked: MochiDemos.open = card.modelData }
                            }
                        }
                    }
                }
            }
        }

        // ---- consent note, once per demo ----
        Rectangle {
            visible: page.cur !== "" && MochiDemos.consentNeeded(page.cur)
            Layout.fillWidth: true; Layout.fillHeight: true
            radius: 22; color: Mochi.paper; border.width: Mochi.border; border.color: Mochi.ink
            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width - 120
                spacing: 14
                MochiSvg { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 80; Layout.preferredHeight: 70; svg: MochiArt.awake }
                Text {
                    Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                    text: page.cur ? MochiDemos.consentLine[page.cur] : ""
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17
                }
                OsButton { Layout.alignment: Qt.AlignHCenter; text: "ok, i understand"; fill: Mochi.mint; onClicked: MochiDemos.agree(page.cur) }
            }
        }

        Loader {
            Layout.fillWidth: true; Layout.fillHeight: true
            active: page.cur !== "" && !MochiDemos.consentNeeded(page.cur) && MochiDemos.info[page.cur].on
            visible: active
            sourceComponent: ({ qr: qrView, photo: photoView, shouts: shoutsView, globe: globeView })[page.cur] ?? null
        }
        Text {
            visible: page.cur !== "" && !MochiDemos.consentNeeded(page.cur) && !MochiDemos.info[page.cur].on
            text: "this demo is off. switch it on in the list."
            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15
        }
    }

    component Row2: RowLayout {
        property string k: ""
        property string v: ""
        property bool hot: false
        visible: v !== ""
        Layout.fillWidth: true
        spacing: 10
        Text { text: parent.k; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14; Layout.preferredWidth: 120 }
        Text { text: parent.v; color: parent.hot ? Mochi.alert : Mochi.ink; font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
    }

    // ---- #1 the QR that reads you (G01) ----
    Component {
        id: qrView
        RowLayout {
            spacing: 18
            Rectangle {
                Layout.preferredWidth: 250; Layout.fillHeight: true
                radius: 22; color: Mochi.paper; border.width: Mochi.border; border.color: Mochi.ink
                ColumnLayout {
                    anchors { fill: parent; margins: 14 }
                    spacing: 6
                    Image {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 200; Layout.preferredHeight: 200
                        source: MochiDemos.qrSvg ? "data:image/svg+xml;utf8," + encodeURIComponent(MochiDemos.qrSvg) : ""
                        sourceSize: Qt.size(400, 400); smooth: false
                        Text { anchors.centerIn: parent; visible: !MochiDemos.qrSvg; text: MochiDemos.qrError || "starting…"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: "scan me"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17; font.weight: Font.DemiBold }
                    Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle; text: MochiDemos.qrUrl; color: Mochi.inkSoft; font.family: Mochi.monoFont; font.pixelSize: 11 }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: 6
                Text { text: MochiDemos.visits.length ? "what one scan gave away" : "waiting for a scan…"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.DemiBold }
                Text { visible: !MochiDemos.visits.length; Layout.fillWidth: true; wrapMode: Text.WordWrap; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
                    text: "same wi-fi only. the page shows them the same list on their phone. nothing is saved, and the page stops when you close this demo." }
                Repeater {
                    model: MochiDemos.visits.slice(0, 1)
                    delegate: ColumnLayout {
                        id: vis
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 5
                        Row2 { k: "device"; v: vis.modelData.device ?? "" }
                        Row2 { k: "browser"; v: vis.modelData.browser ?? "" }
                        Row2 { k: "screen"; v: vis.modelData.screen ?? "" }
                        Row2 { k: "battery"; v: vis.modelData.battery ?? "" }
                        Row2 { k: "rough location"; v: vis.modelData.where ?? "" }
                        Row2 { k: "language"; v: vis.modelData.lang ?? "" }
                        Row2 { k: "timezone"; v: vis.modelData.tz ?? "" }
                        Row2 { k: "trackers"; v: `a normal site fires about ${vis.modelData.trackers ?? 15}`; hot: true }
                        Text { text: "nothing was typed · they just scanned"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13; Layout.topMargin: 4 }
                    }
                }
                Item { Layout.fillHeight: true }
                Text { visible: MochiDemos.visits.length > 1; text: `${MochiDemos.visits.length} phones looking right now`; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
            }
        }
    }

    // ---- #3 the photo tells on you (G02) ----
    Component {
        id: photoView
        RowLayout {
            id: pv
            spacing: 16
            readonly property var p: MochiDemos.photo
            readonly property bool hasGps: !!(p && p.ok && p.lat !== null && p.lat !== undefined)
            Rectangle {
                Layout.preferredWidth: 380; Layout.fillHeight: true
                radius: 22; color: drop.containsDrag ? Mochi.mint : Mochi.paper
                border.width: Mochi.border; border.color: Mochi.ink
                WorldMap {
                    anchors { fill: parent; margins: 12; bottomMargin: 54 }
                    mode: "flat"
                    visible: pv.hasGps
                    pins: pv.hasGps ? [{ lon: pv.p.lon, lat: pv.p.lat }] : []
                }
                ColumnLayout {
                    anchors.centerIn: parent
                    visible: !pv.hasGps
                    spacing: 8
                    MochiSvg { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 70; Layout.preferredHeight: 60; svg: MochiArt.awake }
                    Text { Layout.alignment: Qt.AlignHCenter; text: !pv.p ? "drop a photo on me" : pv.p.ok ? "no location inside this one" : pv.p.why
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17; font.weight: Font.DemiBold }
                    Text { Layout.alignment: Qt.AlignHCenter; text: "or right-click it in files: \"what does this photo reveal?\""; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
                }
                RowLayout {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 }
                    spacing: 8
                    OsButton { text: "pick a photo"; onClicked: { picker.running = true; } }
                    Text { Layout.fillWidth: true; elide: Text.ElideMiddle; text: MochiDemos.photoPath.split("/").pop(); color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
                }
                DropArea {
                    id: drop
                    anchors.fill: parent
                    keys: ["text/uri-list"]
                    onDropped: d => { if (d.hasUrls && d.urls.length) MochiDemos.readPhoto(d.urls[0].toString()); }
                }
                Process {
                    id: picker
                    command: ["kdialog", "--title", "pick a photo", "--getopenfilename", Quickshell.env("HOME") + "/Pictures", "image/jpeg image/png image/webp image/tiff"]
                    stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f) MochiDemos.readPhoto(f); } }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: 6
                Text { text: pv.p && pv.p.ok ? (pv.p.found ? "hidden inside the photo" : "this photo is clean") : "what it hides"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.DemiBold }
                Text { visible: pv.hasGps; text: pv.hasGps ? `${Math.abs(pv.p.lat).toFixed(4)}° ${pv.p.lat >= 0 ? "n" : "s"}, ${Math.abs(pv.p.lon).toFixed(4)}° ${pv.p.lon >= 0 ? "e" : "w"}` : ""
                    color: Mochi.alert; font.family: Mochi.font; font.pixelSize: 20; font.weight: Font.DemiBold }
                Row2 { k: "taken at"; v: pv.hasGps ? `${pv.p.lat.toFixed(2)}, ${pv.p.lon.toFixed(2)}${pv.p.alt !== null ? " · " + pv.p.alt + " m up" : ""}` : ""; hot: true }
                Row2 { k: "when"; v: pv.p?.when ?? "" }
                Row2 { k: "phone"; v: pv.p?.phone ?? "" }
                Row2 { k: "lens"; v: pv.p?.lens ?? "" }
                Row2 { k: "direction faced"; v: pv.p?.facing ?? "" }
                Row2 { k: "edited with"; v: pv.p?.edited ?? "" }
                Text { visible: !!(pv.p && pv.p.ok); text: pv.p && pv.p.ok ? `${pv.p.tags} hidden tags in all` : ""; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
                Item { Layout.fillHeight: true }
                RowLayout {
                    spacing: 10
                    OsButton { text: "clean copy"; fill: Mochi.mint; enabledLook: !!(pv.p && pv.p.ok); onClicked: MochiDemos.cleanCopy() }
                    OsButton { visible: pv.hasGps; text: "open in a map (online)"
                        onClicked: Qt.openUrlExternally(`https://www.openstreetmap.org/?mlat=${pv.p.lat}&mlon=${pv.p.lon}#map=15/${pv.p.lat}/${pv.p.lon}`) }
                }
                Text { text: MochiDemos.cleanResult || "the original is never changed. strip location before you post."; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13; Layout.fillWidth: true; elide: Text.ElideRight }
            }
        }
    }

    // ---- #4-D what your phone shouts (G03) ----
    Component {
        id: shoutsView
        ColumnLayout {
            id: sv
            spacing: 8
            readonly property var s: MochiDemos.shouts
            RowLayout {
                spacing: 10
                Rectangle {
                    implicitWidth: mt.implicitWidth + 20; implicitHeight: 26; radius: 13
                    color: sv.s?.mode === "monitor" ? Mochi.mint : Mochi.butter; border.width: 2; border.color: Mochi.ink
                    Text { id: mt; anchors.centerIn: parent; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
                        text: !sv.s ? "starting…" : sv.s.mode === "monitor" ? "listening for phones" : sv.s.mode === "off" ? "not here" : "passive: names only" }
                }
                Text { Layout.fillWidth: true; elide: Text.ElideRight; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                    wrapMode: Text.WordWrap; maximumLineCount: 2
                    text: !sv.s ? "" : sv.s.mode === "monitor" ? (sv.s.why || `on ${sv.s.net}. stops when you close this.`) : (sv.s.why || "") + (sv.s.mode === "passive" ? ". the full demo needs monitor mode." : "") }
            }
            // monitor mode: a mochi per phone with what it asks for
            readonly property bool deaf: sv.s?.mode === "monitor" && !!sv.s?.why && (sv.s?.phones ?? []).length === 0   // e.g. a radar channel
            Flow {
                visible: sv.s?.mode === "monitor" && !sv.deaf
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: 12
                Text { visible: (sv.s?.phones ?? []).length === 0; text: "waiting for a phone to ask for its networks… (turn its wi-fi off and on to make it shout)"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 }
                Repeater {
                    model: sv.s?.phones ?? []
                    delegate: RowLayout {
                        id: ph
                        required property var modelData
                        spacing: 6
                        ColumnLayout {
                            spacing: 0
                            MochiSvg { Layout.preferredWidth: 46; Layout.preferredHeight: 40; svg: MochiArt.awake }
                            Text { Layout.alignment: Qt.AlignHCenter; text: ph.modelData.id + (ph.modelData.random ? " · random" : ""); color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 11 }
                        }
                        Rectangle {
                            implicitWidth: Math.min(330, bt.implicitWidth + 24); implicitHeight: bt.implicitHeight + 16; radius: 16
                            color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
                            Text { id: bt; anchors.centerIn: parent; width: Math.min(306, implicitWidth); wrapMode: Text.WordWrap
                                text: "has been to: " + ph.modelData.asks.join(" · "); color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
                        }
                    }
                }
            }
            // passive: names around
            RowLayout {
                visible: sv.s?.mode === "passive" || sv.deaf
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: 14
                ColumnLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                    Text { text: "wi-fi names nearby"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                    Flow { Layout.fillWidth: true; spacing: 6
                        Repeater { model: sv.s?.wifi ?? []
                            delegate: Rectangle { required property string modelData; implicitWidth: wt.implicitWidth + 18; implicitHeight: 26; radius: 13; color: Mochi.sky; border.width: 2; border.color: Mochi.ink
                                Text { id: wt; anchors.centerIn: parent; text: parent.modelData; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12 } } } }
                    Item { Layout.fillHeight: true }
                }
                ColumnLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                    Text { text: "bluetooth names around you"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                    Flow { Layout.fillWidth: true; spacing: 6
                        Repeater { model: (sv.s?.bt ?? []).filter(b => b.name).slice(0, 14)
                            delegate: Rectangle { required property var modelData; implicitWidth: btt.implicitWidth + 18; implicitHeight: 26; radius: 13; color: Mochi.butter; border.width: 2; border.color: Mochi.ink
                                Text { id: btt; anchors.centerIn: parent; text: parent.modelData.name; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 12 } } } }
                    Text { text: `${(sv.s?.bt ?? []).filter(b => !b.name).length} more without a name`; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
                    Item { Layout.fillHeight: true }
                }
            }
            Item { visible: sv.s?.mode === "off" || !sv.s; Layout.fillHeight: true }
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 34; radius: 17; color: Mochi.mint; border.width: 2; border.color: Mochi.ink
                Text { anchors.centerIn: parent; text: "the lesson: forget networks you don't use, and keep \"random mac\" (private address) on."; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
            }
        }
    }

    // ---- #5-D your traffic on a globe (G04) ----
    Component {
        id: globeView
        RowLayout {
            id: gv
            spacing: 14
            readonly property var dests: MochiDemos.globeDests
            readonly property var placed: {
                const out = [];
                for (const d of dests) {
                    const c = d.cc ? MochiDemos.centroid(d.cc) : null;
                    if (c) out.push({ lon: c.lon, lat: c.lat, accent: (d.unexpected ?? []).length > 0, active: d.active });
                }
                return out;
            }
            readonly property int countries: new Set(dests.map(d => d.cc).filter(c => c)).size
            WorldMap {
                Layout.preferredWidth: 340; Layout.fillHeight: true
                mode: "globe"
                running: true
                home: MochiDemos.home
                wires: gv.placed
            }
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: 8
                Flow {
                    Layout.fillWidth: true; spacing: 6
                    Repeater {
                        model: [""].concat(MochiDemos.apps.slice(0, 7))
                        delegate: OsButton {
                            required property string modelData
                            text: modelData || "every app"; size: 12
                            fill: MochiDemos.globeApp === modelData ? Mochi.accent : Mochi.paper
                            onClicked: MochiDemos.globeApp = modelData
                        }
                    }
                }
                Text { text: gv.dests.length ? `${MochiDemos.globeApp || "your apps"} → ${gv.countries} countr${gv.countries === 1 ? "y" : "ies"}, ${gv.dests.length} servers` : "nothing is talking right now"
                    color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17; font.weight: Font.DemiBold }
                ListView {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    clip: true; spacing: 4
                    model: gv.dests.slice(0, 40)
                    delegate: RowLayout {
                        id: dl
                        required property var modelData
                        width: ListView.view.width
                        spacing: 8
                        Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; color: (dl.modelData.unexpected ?? []).length ? Mochi.alert : dl.modelData.active ? Mochi.mint : Mochi.line; border.width: 1.5; border.color: Mochi.ink }
                        Text { Layout.fillWidth: true; elide: Text.ElideRight; color: (dl.modelData.unexpected ?? []).length ? Mochi.alert : Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
                            text: `${dl.modelData.host || dl.modelData.ip} · ${dl.modelData.country}` }
                        Text { text: MochiDemos.globeApp ? "" : dl.modelData.app; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
                    }
                }
                Text { text: "peach: a raw address, an odd port or a place this app never called before. same rules as x-ray."; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12; Layout.fillWidth: true; elide: Text.ElideRight }
            }
        }
    }
}
