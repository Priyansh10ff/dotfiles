pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.modules.common
import qs.modules.mochi

// A07 workspace flavours: the accent follows the focused monitor's active workspace,
// cycling every four (peach, custard, matcha, blueberry). Paper, ink, dough, fonts and
// layout never change. end-4's accent roles follow in memory only (colors.json untouched).
// Not covered (log): hyprbars buttons are global, GTK/Qt apps keep peach.
Singleton {
    id: root

    readonly property var flavours: [
        { name: "peach", accent: "#ffb3a7", deep: "#e07a6a", dim: "#f39a8c", tint: "#f7e9de" },
        { name: "custard", accent: "#ffd66b", deep: "#c99a1e", dim: "#f2c34c", tint: "#f8eedb" },
        { name: "matcha", accent: "#a8d8b9", deep: "#5fa27a", dim: "#8cc6a0", tint: "#edf0e2" },
        { name: "blueberry", accent: "#9cc7f0", deep: "#5b93cc", dim: "#82b4e6", tint: "#e9ecf1" },
    ]

    // last normal workspace (special workspaces have ids < 1: keep the previous flavour)
    property int workspace: 1
    readonly property int liveWorkspace: Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1
    onLiveWorkspaceChanged: if (liveWorkspace >= 1) workspace = liveWorkspace

    readonly property int index: MochiConfig.flavours ? (Math.max(1, workspace) - 1) % 4 : 0
    readonly property var current: flavours[index]
    readonly property string name: current.name
    readonly property color target: current.accent  // jump straight to it (SVG art, end-4)
    readonly property color tint: current.tint       // A04 wallpaper tint

    // animated accent for Mochi.accent (300ms slide)
    property color accent: "#ffb3a7"
    onTargetChanged: {
        fade.from = accent;
        fade.to = target;
        fade.restart();
        syncEnd4();
    }
    ColorAnimation { id: fade; target: root; property: "accent"; duration: 300; easing.type: Easing.InOutQuad }
    Component.onCompleted: { accent = target; syncEnd4(); }

    // end-4 roles that hold the peach accent in Mochi's colors.json
    function syncEnd4() {
        const m = Appearance.m3colors;
        const f = root.current;
        const set = (k, v) => { if (!Qt.colorEqual(m[k], v)) m[k] = v; };
        set("m3primaryContainer", f.accent);
        set("m3primaryFixed", f.accent);
        set("m3inversePrimary", f.accent);
        set("m3primaryFixedDim", f.dim);
        set("m3primary", f.deep);
        set("m3surfaceTint", f.deep);
    }
    // end-4 re-applies colors.json now and then (e.g. on file change): put the flavour back
    Connections {
        target: Appearance.m3colors
        function onM3primaryContainerChanged() {
            if (!Qt.colorEqual(Appearance.m3colors.m3primaryContainer, root.current.accent)) Qt.callLater(root.syncEnd4);
        }
    }

    IpcHandler {
        target: "mochiFlavour"
        function status(): string {
            return `workspace ${root.workspace} · ${root.name} · accent ${root.accent} · end-4 primaryContainer ${Appearance.m3colors.m3primaryContainer}`;
        }
    }
}
