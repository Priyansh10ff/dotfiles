pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.mochi
import qs.modules.mochi.settings

// MOCHI-NOTIF: notification settings. Do not disturb, how long popups stay, quiet hours,
// mochi's own catch cards, and a rule per app: on / quiet (history only) / off (dropped).
// Rules live in ~/.config/mochi/config.json "notifs"; services/Notifications.qml applies them.
ColumnLayout {
    id: page
    spacing: 12

    readonly property var notifs: MochiSettingsState.value({ key: "notifs", default: {} }) ?? {}
    readonly property var rules: notifs.apps ?? {}
    readonly property var quiet: notifs.quietHours ?? {}
    property string filter: ""
    property string show: "all"

    // writes one part of "notifs"; the whole object goes into the settings' local copy so
    // switches and pills move at once, before config.json comes back
    function setNotifs(key, v) {
        const n = Object.assign({}, notifs); n[key] = v;
        const p = Object.assign({}, MochiSettingsState.pending); p["notifs"] = n; MochiSettingsState.pending = p;
        Quickshell.execDetached(["mochi-config", "set", "notifs." + key, JSON.stringify(v)]);
        pendingClear.restart();
    }
    function setRule(name, mode) {
        const r = Object.assign({}, rules);
        if (mode === "on") delete r[name.toLowerCase()]; else r[name.toLowerCase()] = mode;
        setNotifs("apps", r);
    }
    Timer { id: pendingClear; interval: 2500; onTriggered: { const p = Object.assign({}, MochiSettingsState.pending); delete p["notifs"]; MochiSettingsState.pending = p; } }
    function hh(h) { h = ((Number(h) % 24) + 24) % 24; return h === 0 ? "12 am" : h < 12 ? `${h} am` : h === 12 ? "12 pm" : `${h - 12} pm`; }

    // how many notifications each app sent this session (lowercase name -> count)
    readonly property var sent: {
        const c = {};
        for (const n of Notifications.list) {
            const k = (n.appName || "").toLowerCase();
            if (k) c[k] = (c[k] ?? 0) + 1;
        }
        return c;
    }
    // every launcher app, plus anything that sent a notification or has a rule but no launcher entry
    readonly property var apps: {
        const seen = {}, out = [];
        const add = (name, icon, extra) => {
            const k = name.trim().toLowerCase();
            if (!k || seen[k]) return;
            seen[k] = true;
            out.push({ name: name.trim(), key: k, icon: icon || "", ids: extra ?? [] });
        };
        for (const n of Notifications.list) {
            const e = DesktopEntries.heuristicLookup(n.appName);
            add(e?.name ?? n.appName, e?.icon ?? n.appIcon, e ? [e.id.toLowerCase(), n.appName.toLowerCase()] : []);
        }
        for (const e of DesktopEntries.applications.values)
            if (!e.noDisplay) add(e.name, e.icon, [e.id.toLowerCase()]);
        for (const k of Object.keys(rules)) add(k, "", []);
        return out.sort((a, b) => {
            const sa = page.countFor(a) > 0, sb = page.countFor(b) > 0;
            if (sa !== sb) return sa ? -1 : 1;
            return a.name.localeCompare(b.name);
        });
    }
    function countFor(a) { return [a.key, ...a.ids].reduce((s, k) => Math.max(s, sent[k] ?? 0), 0); }
    function modeFor(a) { for (const k of [a.key, ...a.ids]) if (rules[k]) return rules[k]; return "on"; }
    readonly property var shown: {
        const f = filter.trim().toLowerCase();
        return apps.filter(a => (!f || a.key.includes(f))
            && (show === "all" || (show === "sent something" && countFor(a) > 0) || (show === "changed" && modeFor(a) !== "on")));
    }

    component Card: Rectangle {
        default property alias body: inner.data
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + 26
        radius: 22; color: Mochi.paper; border.width: Mochi.border; border.color: Mochi.ink
        RowLayout { id: inner; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 20; rightMargin: 18 } spacing: 14 }
    }
    component Label2: ColumnLayout {
        property string title: ""
        property string sub: ""
        Layout.fillWidth: true; spacing: 1
        Text { text: parent.title; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 16; font.weight: Font.DemiBold }
        Text { visible: !!parent.sub; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: parent.sub; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12 }
    }
    component Step: Row {
        property int value: 0
        signal changed(int v)
        spacing: 4
        OsButton { text: "−"; width: 34; onClicked: parent.changed((parent.value + 23) % 24) }
        Text { width: 58; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: page.hh(parent.value); color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 }
        OsButton { text: "+"; width: 34; onClicked: parent.changed((parent.value + 1) % 24) }
    }

    // ---- everywhere ----
    GridLayout {
        Layout.fillWidth: true
        columns: 2; columnSpacing: 12; rowSpacing: 12
        Card {
            Label2 { title: "do not disturb"; sub: "no popups; everything still goes to the list" }
            StyledSwitch { checked: Notifications.silent; onClicked: Notifications.silent = checked }
        }
        Card {
            Label2 { title: "popups stay"; sub: "unless the app asks for longer" }
            MochiSlider { from: 3; to: 20; stepSize: 1; value: Math.round((Config.options.notifications.timeout ?? 7000) / 1000)
                onMoved: x => Config.options.notifications.timeout = Math.round(x) * 1000 }
            Text { text: Math.round((Config.options.notifications.timeout ?? 7000) / 1000) + " s"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14 }
        }
        Card {
            Label2 { title: "quiet hours"; sub: page.quiet.enable ? "only urgent ones pop up" : "no popups at night, urgent ones still do" }
            Step { visible: page.quiet.enable === true; value: page.quiet.from ?? 22; onChanged: v => page.setNotifs("quietHours", Object.assign({}, page.quiet, { from: v })) }
            Text { visible: page.quiet.enable === true; text: "to"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13 }
            Step { visible: page.quiet.enable === true; value: page.quiet.to ?? 8; onChanged: v => page.setNotifs("quietHours", Object.assign({}, page.quiet, { to: v })) }
            StyledSwitch { checked: page.quiet.enable === true
                onClicked: page.setNotifs("quietHours", Object.assign({ from: 22, to: 8 }, page.quiet, { enable: checked })) }
        }
        Card {
            Label2 { title: "mochi's catch cards"; sub: "trap and sixth-sense cards. questions always ask." }
            MochiPills {
                options: ["cards", "fade", "quiet"]
                labels: ({ cards: "stay", fade: "fade 15 s", quiet: "log only" })
                current: page.notifs.guardCards ?? "cards"
                onPicked: o => page.setNotifs("guardCards", o)
            }
        }
    }

    // ---- per app ----
    RowLayout {
        Layout.fillWidth: true; Layout.topMargin: 6
        spacing: 12
        Text { text: "apps"; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 20; font.weight: Font.DemiBold }
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 38; radius: 19
            color: Mochi.paper; border.width: 2.5; border.color: Mochi.ink
            TextInput {
                id: fin
                anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                verticalAlignment: Text.AlignVCenter
                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15
                onTextChanged: page.filter = text
                Text { visible: !fin.text; anchors.verticalCenter: parent.verticalCenter; text: "find an app"; color: Mochi.inkSoft; font: fin.font }
            }
        }
        MochiPills { options: ["all", "sent something", "changed"]; current: page.show; onPicked: o => page.show = o }
    }
    Text {
        Layout.fillWidth: true
        text: "on = normal · quiet = straight to the list, no popup · off = dropped, never shown"
        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 12
    }
    ListView {
        Layout.fillWidth: true; Layout.fillHeight: true
        clip: true; spacing: 8
        boundsBehavior: Flickable.StopAtBounds
        model: page.shown
        delegate: Rectangle {
            id: ar
            required property var modelData
            readonly property string mode: page.modeFor(modelData)
            readonly property int count: page.countFor(modelData)
            width: ListView.view.width
            implicitHeight: 56; radius: 18
            color: mode === "off" ? Mochi.dough : Mochi.paper; border.width: 2.5; border.color: Mochi.ink
            RowLayout {
                anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
                spacing: 12
                Image {
                    Layout.preferredWidth: 30; Layout.preferredHeight: 30
                    sourceSize: Qt.size(30, 30)
                    source: Quickshell.iconPath(ar.modelData.icon, "dialog-information")
                    opacity: ar.mode === "off" ? 0.45 : 1
                }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: ar.modelData.name; color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15 }
                    Text { text: ar.count ? `sent ${ar.count} since the shell started` : "nothing yet"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 11 }
                }
                MochiPills {
                    options: ["on", "quiet", "off"]
                    current: ar.mode
                    onPicked: o => page.setRule(ar.modelData.name, o)
                }
            }
        }
        Text { anchors.centerIn: parent; visible: page.shown.length === 0; text: "no apps here"; color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 15 }
    }
}
