import QtQuick
import Quickshell
import Quickshell.Widgets

// The system's own Arch logo (N02): icon theme first, then the archlinux-logo pixmap.
IconImage {
    id: root
    readonly property string resolved: {
        for (const name of ["distributor-logo-archlinux", "archlinux-logo", "archlinux"]) {
            const p = Quickshell.iconPath(name, true);
            if (p && p.length) return p;
        }
        return "file:///usr/share/pixmaps/archlinux-logo.svg";
    }
    source: resolved
    asynchronous: false
}
