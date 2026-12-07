pragma Singleton
import QtQuick
import Quickshell

// Mochi design tokens (docs/mochi-kit, K11). Literal values on purpose:
// they must not change when end-4 regenerates matugen colours.
// accent is the one live token: it follows the workspace flavour (A07, MochiFlavour).
Singleton {
    readonly property color ink: "#4a3530"
    readonly property color inkSoft: "#8a6f66"
    readonly property color paper: "#fffaf5"
    readonly property color dough: "#f7e9de"
    readonly property color accent: MochiFlavour.accent
    readonly property color alert: "#e07a6a"
    readonly property color butter: "#ffe8a3"
    readonly property color mint: "#cfe8d4"
    readonly property color sky: "#cfe3f5"
    readonly property color line: "#e5d2c4"
    readonly property color disabled: "#c9b2a6"

    readonly property int border: 3
    readonly property int radiusCard: 28
    readonly property int radiusControl: 22
    readonly property int shadowSmall: 5
    readonly property int shadowLarge: 8

    readonly property string font: "Fredoka"
    readonly property string monoFont: "JetBrainsMono Nerd Font" // K11: terminal and code
    readonly property string emojiFont: "Noto Color Emoji"
}
