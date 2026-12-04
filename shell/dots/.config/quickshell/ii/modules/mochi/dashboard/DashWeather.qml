pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.mochi

// N01 weather: ink-outlined icon, temperature, "condition · feels like · city",
// humidity / wind / sunset chips, next hours and next days. Data: end-4's Weather service
// (wttr.in j1; Mochi adds its hourly + daily parts, which are 3-hourly and 3 days long).
ColumnLayout {
    id: root
    spacing: 14
    readonly property var d: Weather.data ?? ({})

    function kind(code) {
        const c = Number(code);
        if (c === 113) return "sun";
        if (c === 116) return "partly";
        if (c === 119 || c === 122) return "cloud";
        if ([143, 248, 260].includes(c)) return "fog";
        if ([200, 386, 389, 392, 395].includes(c)) return "storm";
        if ([179, 182, 185, 227, 230, 311, 314, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377].includes(c)) return "snow";
        return "rain";
    }
    function icon(k, w, h) {
        const ink = Mochi.ink;
        const sun = (cx, cy, r) => `<circle cx="${cx}" cy="${cy}" r="${r}" fill="${Mochi.butter}" stroke="${ink}" stroke-width="4"/>`;
        const cloud = (fill) => `<path d="M30 78 h56 a16 16 0 0 0 0 -32 a22 22 0 0 0 -42 -6 a17 17 0 0 0 -14 38 Z" fill="${fill}" stroke="${ink}" stroke-width="4" stroke-linejoin="round"/>`;
        let body = "";
        if (k === "sun") body = sun(60, 50, 28) + `<path d="M60 6v10M60 84v10M16 50h10M94 50h10M29 19l7 7M84 74l7 7M29 81l7-7M84 26l7-7" stroke="${ink}" stroke-width="4" stroke-linecap="round"/>`;
        else if (k === "partly") body = sun(74, 34, 20) + `<path d="M74 4v6M98 34h6M92 14l-4 4M56 14l4 4" stroke="${ink}" stroke-width="4" stroke-linecap="round"/>` + cloud(Mochi.paper);
        else if (k === "cloud") body = cloud(Mochi.sky);
        else if (k === "fog") body = cloud(Mochi.paper) + `<path d="M24 88h64M34 96h44" stroke="${ink}" stroke-width="4" stroke-linecap="round"/>`;
        else if (k === "snow") body = cloud(Mochi.paper) + `<circle cx="42" cy="92" r="4" fill="${ink}"/><circle cx="60" cy="96" r="4" fill="${ink}"/><circle cx="78" cy="92" r="4" fill="${ink}"/>`;
        else if (k === "storm") body = cloud(Mochi.sky) + `<path d="M62 80 l-8 12 h10 l-6 10" fill="none" stroke="${ink}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>`;
        else body = cloud(Mochi.sky) + `<path d="M42 86l-4 10M62 86l-4 10M82 86l-4 10" stroke="${ink}" stroke-width="4" stroke-linecap="round"/>`;
        return MochiArt.svg(w ?? 120, h ?? 100, body);
    }
    function deg(t) { return `${String(t ?? "").replace(/°?[CF]$/, "")}°`; }
    function hourLabel(ms, first) {
        if (first) return "now";
        const h = new Date(ms).getHours();
        return `${h % 12 === 0 ? 12 : h % 12} ${h >= 12 ? "pm" : "am"}`;
    }
    // Upcoming 3-hourly slots: the current one, then the next five
    readonly property var hours: {
        const list = root.d.hourly ?? [];
        const now = Date.now();
        const start = Math.max(0, list.findIndex(h => h.when + 3 * 3600 * 1000 > now));
        return list.slice(start, start + 6);
    }

    // Hero
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 10; Layout.rightMargin: 10
        spacing: 20
        MochiSvg {
            Layout.preferredWidth: 120; Layout.preferredHeight: 100
            svg: root.icon(root.kind(root.d.wCode))
        }
        ColumnLayout {
            spacing: 2
            Text {
                text: root.deg(root.d.temp)
                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 64; font.weight: Font.DemiBold
            }
            Text {
                text: [root.d.desc, `feels like ${root.deg(root.d.tempFeelsLike)}`, String(root.d.city ?? "").toLowerCase()].filter(x => x && x.length).join(" · ")
                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 17
            }
        }
        Item { Layout.fillWidth: true }
        ColumnLayout {
            spacing: 6
            Pill { fill: Mochi.sky; text: `humidity ${root.d.humidity ?? "–"}` }
            Pill { fill: Mochi.mint; text: `wind ${root.d.wind ?? "–"}` }
            Pill { fill: Mochi.butter; text: `sunset ${String(root.d.sunset ?? "–").toLowerCase().replace(/^0/, "")}` }
        }
    }

    // Next hours
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: root.hours
            delegate: Rectangle {
                id: hourCard
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 92
                radius: 18
                color: index === 0 ? Mochi.butter : "transparent"
                border.width: Mochi.border; border.color: Mochi.ink
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 2
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.hourLabel(hourCard.modelData.when, hourCard.index === 0); color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13 }
                    MochiSvg { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 34; Layout.preferredHeight: 28; svg: root.icon(root.kind(hourCard.modelData.code)) }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.deg(hourCard.modelData.temp); color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 17; font.weight: Font.DemiBold }
                }
            }
        }
    }

    // Next days
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: root.d.days ?? []
            delegate: Rectangle {
                id: dayCard
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 52
                radius: 16
                color: Mochi.dough
                Column {
                    anchors.centerIn: parent
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: dayCard.index === 0 ? "today" : Qt.locale("en_GB").toString(new Date(`${dayCard.modelData.date}T12:00:00`), "ddd").toLowerCase()
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 13
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: `${dayCard.modelData.high}° / ${dayCard.modelData.low}°`
                        color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
    Item { Layout.fillHeight: true }
    Text {
        text: (root.d.days ?? []).length ? "3-hourly forecast · wttr.in gives 3 days" : "weather is loading…"
        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
    }

    component Pill: Rectangle {
        property alias text: pillText.text
        property color fill: Mochi.sky
        implicitWidth: pillText.implicitWidth + 24
        implicitHeight: 28
        radius: 12
        color: fill
        Text { id: pillText; anchors.centerIn: parent; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 }
    }
}
