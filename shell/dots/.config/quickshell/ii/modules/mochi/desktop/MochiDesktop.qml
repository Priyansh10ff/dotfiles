pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.mochi

// K01 desktop widgets, drawn on the bottom layer (under windows, click-through):
// big clock with "pm" in alert, date + weather, "up next" card, and the mascot (K10).
// Positions follow the 1440x900 board, scaled to the screen.
Scope {
    id: root
    readonly property bool night: MochiDayNight.isNight // starts the day/night wallpaper switch

    // ~/.local/share/mochi/upnext.json: { "leetcodeDone": bool, "items": [{ title, time, place }] }
    // time is "YYYY-MM-DDTHH:MM" (or "HH:MM" for today). No accounts, no network.
    property var upnext: ({ leetcodeDone: false, items: [] })
    FileView {
        id: upFile
        path: `${Quickshell.env("HOME")}/.local/share/mochi/upnext.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try { root.upnext = JSON.parse(upFile.text()); }
            catch (e) { console.warn("[mochi] upnext.json:", e); }
        }
    }

    function parseTime(t) {
        if (/^\d{1,2}:\d{2}$/.test(t)) {
            const d = new Date(DateTime.clock.date);
            const [h, m] = t.split(":").map(Number);
            d.setHours(h, m, 0, 0);
            return d;
        }
        return new Date(t);
    }
    function fmt12(d) {
        const h = d.getHours(), m = d.getMinutes();
        return `${h % 12 === 0 ? 12 : h % 12}:${String(m).padStart(2, "0")} ${h >= 12 ? "pm" : "am"}`;
    }
    readonly property var nextItem: {
        const now = DateTime.clock.date;
        const items = (upnext.items ?? []).map(i => Object.assign({}, i, { when: parseTime(i.time) }))
            .filter(i => !isNaN(i.when) && i.when >= now)
            .sort((a, b) => a.when - b.when);
        return items[0] ?? null;
    }
    function whenText(d) {
        const now = DateTime.clock.date;
        const day = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        const diff = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - day) / 86400000);
        const prefix = diff === 0 ? "" : diff === 1 ? "tomorrow " : Qt.locale().toString(d, "dddd ").toLowerCase();
        return prefix + fmt12(d);
    }

    // wttr.in weather code → words
    function weatherWords(code) {
        const c = Number(code);
        const night = DateTime.clock.hours >= 18 || DateTime.clock.hours < 6;
        if (c === 113) return night ? "clear" : "sunny";
        if (c === 116) return "partly cloudy";
        if (c === 119 || c === 122) return "cloudy";
        if ([143, 248, 260].includes(c)) return "foggy";
        if ([200, 386, 389, 392, 395].includes(c)) return "stormy";
        if ([179, 227, 230, 323, 326, 329, 332, 335, 338, 368, 371, 374, 377, 350].includes(c)) return "snowy";
        return "rainy";
    }
    readonly property string weatherText: {
        const t = Weather.data?.temp ?? "";
        if (!t || t === "0°C" && Weather.data?.wCode === 0) return "";
        return `${t.replace("°C", "°").replace("°F", "°")} and ${weatherWords(Weather.data.wCode)}`;
    }

    readonly property var captions: ({
        "sleepy": "gpu is napping",
        "lockedin": "gpu is awake, locked in",
        "happy": "charging, yum",
        "hungry": "battery low, feed me",
        "oh": "oh! something new",
        "oops": "that didn't work"
    })

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property ShellScreen modelData
            screen: modelData
            readonly property real s: width / 1440
            WlrLayershell.namespace: "quickshell:mochiDesktop"
            WlrLayershell.layer: WlrLayer.Bottom
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            mask: Region { item: githubCard } // only the GitHub card takes the mouse
            visible: !GlobalStates.screenLocked

            // Clock + date/weather
            Column {
                x: 80 * win.s
                y: 64 * win.s
                spacing: 6 * win.s
                Row {
                    Text {
                        id: clockMain
                        text: { const h = DateTime.clock.hours % 12; return `${h === 0 ? 12 : h}:${String(DateTime.clock.minutes).padStart(2, "0")}`; }
                        color: Mochi.ink
                        font.family: Mochi.font; font.pixelSize: 150 * win.s; font.weight: Font.DemiBold
                        font.letterSpacing: -4 * win.s
                        lineHeight: 0.9
                    }
                    Text {
                        anchors.baseline: clockMain.baseline
                        text: DateTime.clock.hours >= 12 ? " pm" : " am"
                        color: Mochi.alert
                        font.family: Mochi.font; font.pixelSize: 44 * win.s; font.weight: Font.DemiBold
                    }
                }
                Text {
                    text: Qt.locale("en_GB").toString(DateTime.clock.date, "dddd, d MMMM").toLowerCase()
                        + (root.weatherText ? ` · ${root.weatherText}` : "")
                    color: Mochi.inkSoft
                    font.family: Mochi.font; font.pixelSize: 22 * win.s; font.weight: Font.Medium
                }
            }

            // Up next
            MochiCard {
                x: 1040 * win.s
                y: 70 * win.s
                width: 320 * win.s
                radius: 22 * win.s
                shadow: 5 * win.s
                implicitHeight: upCol.implicitHeight + 36 * win.s + Mochi.border * 2 + shadow
                ColumnLayout {
                    id: upCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 20 * win.s + Mochi.border; rightMargin: 20 * win.s; topMargin: 18 * win.s + Mochi.border }
                    spacing: 10 * win.s
                    Text {
                        text: "up next"
                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 * win.s; font.weight: Font.Medium
                    }
                    UpRow {
                        bar: Mochi.accent
                        title: root.nextItem?.title ?? "nothing planned"
                        sub: root.nextItem ? [root.whenText(root.nextItem.when), root.nextItem.place].filter(x => x).join(" · ") : "edit ~/.local/share/mochi/upnext.json"
                    }
                    UpRow {
                        bar: root.upnext.leetcodeDone ? Mochi.mint : Mochi.butter
                        title: "daily leetcode"
                        sub: root.upnext.leetcodeDone ? "done" : "not done yet"
                    }
                }
                component UpRow: RowLayout {
                    id: up
                    property color bar
                    property string title
                    property string sub
                    Layout.fillWidth: true
                    spacing: 12 * win.s
                    Rectangle { implicitWidth: 10 * win.s; implicitHeight: 36 * win.s; radius: 5 * win.s; color: up.bar }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            text: up.title; elide: Text.ElideRight
                            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17 * win.s; font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.fillWidth: true
                            text: up.sub; elide: Text.ElideRight
                            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14 * win.s
                        }
                    }
                }
            }

            // GitHub contributions (N04), centred below the clock row
            MochiGithubCard {
                id: githubCard
                s: win.s
                x: (win.width - width) / 2
                y: 330 * win.s
            }

            // Mascot (K10 moods) with a soft floor shadow, breathing gently
            Item {
                id: mascotBox
                x: 1060 * win.s
                y: 470 * win.s
                width: 300 * win.s
                height: 240 * win.s
                Rectangle { // floor shadow, as on the board (ink at 10%)
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.89
                    width: parent.width * 0.8
                    height: parent.height * 0.1
                    radius: height / 2
                    color: Qt.rgba(74 / 255, 53 / 255, 48 / 255, 0.10)
                }
                MochiSvg {
                    id: mascot
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: parent.height * 0.08
                    width: parent.width * 0.92
                    height: width * 150 / 190
                    svg: MochiArt.moods[MochiMood.mood]
                    transformOrigin: Item.Bottom
                    // calm breathing; a tiny hop when the mood changes
                    SequentialAnimation on scale {
                        loops: Animation.Infinite
                        running: win.visible
                        NumberAnimation { from: 1.0; to: 1.025; duration: 1800; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1.025; to: 1.0; duration: 1800; easing.type: Easing.InOutSine }
                    }
                    Behavior on svg {
                        SequentialAnimation {
                            NumberAnimation { target: mascot; property: "anchors.bottomMargin"; to: mascotBox.height * 0.14; duration: 120; easing.type: Easing.OutQuad }
                            PropertyAction {}
                            NumberAnimation { target: mascot; property: "anchors.bottomMargin"; to: mascotBox.height * 0.08; duration: 180; easing.type: Easing.OutBounce }
                        }
                    }
                }
            }
            Text {
                anchors.horizontalCenter: mascotBox.horizontalCenter
                y: 722 * win.s
                text: root.captions[MochiMood.mood] ?? ""
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15 * win.s
            }
        }
    }
}
