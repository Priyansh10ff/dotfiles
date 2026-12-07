pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import qs
import qs.services
import qs.modules.common
import qs.modules.mochi

// K03 quick settings. Replaces end-4's right sidebar; keeps its IPC target
// ("sidebarRight") and global shortcuts. Opens from the taskbar status line.
Scope {
    id: root

    // Charge limit from sysfs (shown only when one is set below 100%)
    property string chargeLimit: ""
    FileView {
        id: limitFile
        path: "/sys/class/power_supply/BAT0/charge_control_end_threshold"
        printErrors: false
        onLoaded: root.chargeLimit = limitFile.text().trim()
    }
    property string hostName: ""
    FileView {
        id: hostFile
        path: "/etc/hostname"
        printErrors: false
        onLoaded: root.hostName = hostFile.text().trim()
    }

    function fmtDuration(s) {
        if (!s || s <= 0) return "";
        const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60);
        return h > 0 ? `${h}h ${m}m` : `${m}m`;
    }

    PanelWindow {
        id: win
        visible: GlobalStates.sidebarRightOpen
        WlrLayershell.namespace: "quickshell:sidebarRight"
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        anchors { right: true; bottom: true }
        margins { right: 40; bottom: 104 }
        implicitWidth: 430
        implicitHeight: card.implicitHeight

        onVisibleChanged: {
            if (visible) {
                MochiState.notificationCenterOpen = false; // N02: one panel at a time
                limitFile.reload();
                GlobalFocusGrab.addDismissable(win);
                card.forceActiveFocus();
            } else {
                GlobalFocusGrab.removeDismissable(win);
            }
        }
        Connections {
            target: GlobalFocusGrab
            function onDismissed() { GlobalStates.sidebarRightOpen = false; }
        }

        MochiCard {
            id: card
            anchors.fill: parent
            radius: 30
            implicitHeight: col.implicitHeight + 44 + Mochi.border * 2 + shadow
            focus: true
            Keys.onEscapePressed: GlobalStates.sidebarRightOpen = false

            ColumnLayout {
                id: col
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 22 + Mochi.border }
                spacing: 16

                // User row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14
                    Rectangle {
                        implicitWidth: 52; implicitHeight: 52; radius: 26
                        color: Mochi.butter
                        border.width: Mochi.border; border.color: Mochi.ink
                        MochiArchLogo { anchors.centerIn: parent; implicitSize: 28 } // N02 (was the initial)
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            text: Quickshell.env("USER") ?? ""
                            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 18; font.weight: Font.DemiBold
                        }
                        Text {
                            text: `up ${DateTime.uptime.replace(/,/g, "")} · ${root.hostName}`
                            color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
                        }
                    }
                    RoundIconButton {
                        fill: Mochi.paper
                        svg: MochiArt.svg(24, 24, `<g fill="none" stroke="#4a3530" stroke-width="2.4" stroke-linecap="round"><circle cx="12" cy="12" r="3.5"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M4.9 19.1L7 17M17 7l2.1-2.1"/></g>`)
                        tip: "settings"
                        onClicked: {
                            GlobalStates.sidebarRightOpen = false;
                            Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("settings.qml")]);
                        }
                    }
                    RoundIconButton {
                        fill: Mochi.accent
                        svg: MochiArt.svg(24, 24, `<g fill="none" stroke="#4a3530" stroke-width="2.6" stroke-linecap="round"><path d="M12 3v8"/><path d="M6.3 7.3a8 8 0 1 0 11.4 0"/></g>`)
                        tip: "power"
                        onClicked: {
                            GlobalStates.sidebarRightOpen = false;
                            GlobalStates.sessionOpen = true;
                        }
                    }
                }

                // Toggles
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10

                    MochiChip {
                        Layout.fillWidth: true
                        title: "wi-fi"
                        on: Network.wifiEnabled
                        status: Network.ethernet ? "ethernet" : !Network.wifiEnabled ? "off"
                            : Network.wifiStatus === "connected" ? (Network.networkName || "connected") : Network.wifiStatus
                        onClicked: Network.toggleWifi()
                        onRightClicked: { GlobalStates.sidebarRightOpen = false; Quickshell.execDetached(["bash", "-c", Config.options.apps.network]); }
                    }
                    MochiChip {
                        Layout.fillWidth: true
                        title: "bluetooth"
                        on: BluetoothStatus.enabled
                        status: !BluetoothStatus.available ? "unavailable" : !BluetoothStatus.enabled ? "off"
                            : BluetoothStatus.activeDeviceCount > 0 ? `on · ${BluetoothStatus.firstActiveDevice?.name ?? "connected"}`
                            : "on · no devices"
                        onClicked: if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
                        onRightClicked: { GlobalStates.sidebarRightOpen = false; Quickshell.execDetached(["bash", "-c", Config.options.apps.bluetooth]); }
                    }
                    MochiChip {
                        Layout.fillWidth: true
                        title: "power"
                        on: true
                        onColor: PowerProfiles.profile === PowerProfile.Performance ? Mochi.accent
                            : PowerProfiles.profile === PowerProfile.PowerSaver ? Mochi.mint : Mochi.butter
                        status: PowerProfiles.profile === PowerProfile.Performance ? "performance"
                            : PowerProfiles.profile === PowerProfile.PowerSaver ? "power saver" : "balanced"
                        onClicked: {
                            if (PowerProfiles.hasPerformanceProfile) {
                                PowerProfiles.profile = PowerProfiles.profile === PowerProfile.PowerSaver ? PowerProfile.Balanced
                                    : PowerProfiles.profile === PowerProfile.Balanced ? PowerProfile.Performance
                                    : PowerProfile.PowerSaver;
                            } else {
                                PowerProfiles.profile = PowerProfiles.profile === PowerProfile.Balanced ? PowerProfile.PowerSaver : PowerProfile.Balanced;
                            }
                        }
                    }
                    MochiChip {
                        Layout.fillWidth: true
                        title: "do not disturb"
                        on: Notifications.silent
                        status: Notifications.silent ? "on" : "off"
                        onClicked: Notifications.silent = !Notifications.silent
                    }
                    MochiChip {
                        Layout.fillWidth: true
                        title: "night light"
                        on: Hyprsunset.temperatureActive
                        onColor: Mochi.butter
                        status: Hyprsunset.temperatureActive ? "on"
                            : Hyprsunset.automatic ? `from ${root.fmtTime(Hyprsunset.from)}` : "off"
                        onClicked: Hyprsunset.toggleTemperature()
                    }
                    MochiChip {
                        Layout.fillWidth: true
                        title: "gpu mode"
                        on: MochiMood.gpuAwake
                        onColor: Mochi.accent
                        status: `hybrid · ${MochiMood.gpuAwake ? "awake" : "asleep"}`
                    }
                }

                // Sliders
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    SliderRow {
                        label: "volume"
                        value: Audio.sink?.audio?.volume ?? 0
                        fill: Mochi.accent
                        onMoved: v => { if (Audio.sink?.audio) Audio.sink.audio.volume = v; }
                    }
                    SliderRow {
                        id: brightRow
                        readonly property var monitor: Brightness.getMonitorForScreen(win.screen)
                        label: "brightness"
                        value: monitor?.brightness ?? 0
                        fill: Mochi.butter
                        onMoved: v => monitor?.setBrightness(Math.max(0.01, v))
                    }
                }

                // Media card
                Rectangle {
                    visible: MprisController.activePlayer !== null
                    Layout.fillWidth: true
                    implicitHeight: 72 + Mochi.border
                    radius: 20
                    color: Mochi.dough
                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        spacing: 14
                        Rectangle {
                            implicitWidth: 48; implicitHeight: 48; radius: 12
                            color: Mochi.mint
                            border.width: Mochi.border; border.color: Mochi.ink
                            clip: true
                            Image {
                                anchors.fill: parent
                                anchors.margins: Mochi.border
                                source: MprisController.activePlayer?.trackArtUrl ?? ""
                                fillMode: Image.PreserveAspectCrop
                                visible: status === Image.Ready
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                Layout.fillWidth: true
                                text: (MprisController.activePlayer?.trackTitle || "nothing playing")
                                elide: Text.ElideRight
                                color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 15; font.weight: Font.DemiBold
                            }
                            Text {
                                Layout.fillWidth: true
                                text: `${MprisController.activePlayer?.trackArtist || "unknown"} · ${(MprisController.activePlayer?.identity ?? "").toLowerCase()}`
                                elide: Text.ElideRight
                                color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                            }
                        }
                        RoundIconButton {
                            fill: Mochi.accent
                            svg: MprisController.isPlaying
                                ? MochiArt.svg(24, 24, `<g fill="#4a3530"><rect x="7" y="6" width="3.5" height="12" rx="1.2"/><rect x="13.5" y="6" width="3.5" height="12" rx="1.2"/></g>`)
                                : MochiArt.svg(24, 24, `<path d="M8 5.5v13l10.5-6.5z" fill="#4a3530" stroke="#4a3530" stroke-width="1.5" stroke-linejoin="round"/>`)
                            tip: MprisController.isPlaying ? "pause" : "play"
                            onClicked: MprisController.togglePlaying()
                        }
                    }
                }

                // Battery line
                RowLayout {
                    visible: Battery.available
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: {
                            const pct = `battery ${Math.round(Battery.percentage * 100)}%`;
                            if (Battery.isCharging) {
                                const t = root.fmtDuration(Battery.timeToFull);
                                return t ? `${pct} · full in ${t}` : `${pct} · charging`;
                            }
                            const t = root.fmtDuration(Battery.timeToEmpty);
                            return t ? `${pct} · ${t} left` : pct;
                        }
                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
                    }
                    Text {
                        visible: root.chargeLimit !== "" && root.chargeLimit !== "100"
                        text: `charge limit ${root.chargeLimit}%`
                        color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 14
                    }
                }

                Text {
                    text: "no notifications here any more, they live under the clock"
                    color: Mochi.inkSoft; font.family: Mochi.font; font.pixelSize: 13
                }
            }
        }
    }

    function fmtTime(hhmm) {
        const [h, m] = hhmm.split(":").map(Number);
        const ap = h >= 12 ? "pm" : "am";
        const h12 = h % 12 === 0 ? 12 : h % 12;
        return m ? `${h12}:${String(m).padStart(2, "0")} ${ap}` : `${h12} ${ap}`;
    }

    component SliderRow: RowLayout {
        id: srow
        property string label
        property real value
        property color fill
        signal moved(real v)
        Layout.fillWidth: true
        spacing: 12
        Text {
            Layout.preferredWidth: 76
            text: srow.label
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14; font.weight: Font.Medium
        }
        MochiBar {
            Layout.fillWidth: true
            barHeight: 22
            value: srow.value
            fill: srow.fill
            onMoved: v => srow.moved(v)
        }
        Text {
            Layout.preferredWidth: 30
            horizontalAlignment: Text.AlignRight
            text: Math.round(srow.value * 100)
            color: Mochi.ink; font.family: Mochi.font; font.pixelSize: 14
        }
    }

    component RoundIconButton: Rectangle {
        id: rb
        property string svg
        property color fill: Mochi.paper
        property string tip: ""
        signal clicked()
        implicitWidth: 40; implicitHeight: 40; radius: 20
        color: rbMouse.pressed ? Qt.darker(fill, 1.06) : fill
        border.width: Mochi.border; border.color: Mochi.ink
        MochiSvg { anchors.centerIn: parent; width: 18; height: 18; svg: rb.svg }
        MouseArea {
            id: rbMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rb.clicked()
        }
    }

    IpcHandler {
        target: "sidebarRight"
        function toggle(): void { GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen }
        function close(): void { GlobalStates.sidebarRightOpen = false }
        function open(): void { GlobalStates.sidebarRightOpen = true }
    }
    GlobalShortcut {
        name: "sidebarRightToggle"
        description: "Toggles right sidebar on press"
        onPressed: GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen
    }
    GlobalShortcut {
        name: "sidebarRightOpen"
        description: "Opens right sidebar on press"
        onPressed: GlobalStates.sidebarRightOpen = true
    }
    GlobalShortcut {
        name: "sidebarRightClose"
        description: "Closes right sidebar on press"
        onPressed: GlobalStates.sidebarRightOpen = false
    }
}
