#!/usr/bin/env python3
"""Generate the Mochi icon theme (K12 folders) into the mochi-icons stow package.

Usage:  python3 scripts/make-mochi-icons.py
Output: home/mochi-icons/.local/share/icons/Mochi/
Only folders/places are drawn; everything else comes from the inherited theme.
"""
import os
import shutil
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
OUT = REPO / "home/mochi-icons/.local/share/icons/Mochi"
INHERITS = "breeze-plus,breeze,hicolor"   # the icon theme active before Mochi

INK, PAPER = "#4a3530", "#fffaf5"
SKY, MINT, BUTTER, ACCENT = "#cfe3f5", "#cfe8d4", "#ffe8a3", "#ffb3a7"

# K12 folder outline (72x58 board path), moved down 7px to sit in a 72x72 square
FOLDER = "M3 19 a8 8 0 0 1 8 -8 h16 l6 7 h28 a8 8 0 0 1 8 8 v28 a8 8 0 0 1 -8 8 h-50 a8 8 0 0 1 -8 -8 Z"
# open variant: back sheet + a front flap tilted forward
OPEN_BACK = "M3 19 a8 8 0 0 1 8 -8 h16 l6 7 h28 a8 8 0 0 1 8 8 v6 h-66 Z"
OPEN_FRONT = "M7 30 h58 a5 5 0 0 1 4.8 6.4 l-5.6 19 a8 8 0 0 1 -7.7 5.6 h-49 a8 8 0 0 1 -8 -8 v-17 a6 6 0 0 1 7.5 -6 Z"


def glyph(kind, sw):
    """Small ink glyph centred around (36, 41)."""
    s = f'stroke="{INK}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round" fill="none"'
    g = {
        "download": f'<path d="M36 30 v18 M28 41 l8 8 l8 -8" {s}/>',
        "music": f'<path d="M33 49 v-17 l11 -3 v15" {s}/><circle cx="30" cy="49" r="4" fill="{INK}"/><circle cx="41" cy="45" r="4" fill="{INK}"/>',
        "documents": f'<path d="M27 33 h18 M27 40 h18 M27 47 h11" {s}/>',
        "pictures": f'<circle cx="30" cy="34" r="3.2" fill="{INK}"/><path d="M24 50 l8 -9 l5 5 l4 -4 l8 8 Z" fill="{INK}" stroke="{INK}" stroke-width="{max(1, sw - 2)}" stroke-linejoin="round"/>',
        "videos": f'<path d="M31 32 l13 8.5 l-13 8.5 Z" fill="{INK}" stroke="{INK}" stroke-width="{max(1, sw - 2)}" stroke-linejoin="round"/>',
        "desktop": f'<rect x="25" y="31" width="22" height="14" rx="3" {s}/><path d="M32 50 h8" {s}/>',
        "templates": f'<rect x="26" y="31" width="20" height="18" rx="3" {s} stroke-dasharray="4 4"/>',
        "publicshare": f'<circle cx="28" cy="41" r="3.4" fill="{INK}"/><circle cx="44" cy="33" r="3.4" fill="{INK}"/><circle cx="44" cy="49" r="3.4" fill="{INK}"/><path d="M28 41 L44 33 M28 41 L44 49" {s}/>',
        "home": f'<path d="M26 41 l10 -9 l10 9 M29 39 v10 h14 v-10" {s}/>',
    }
    return g.get(kind, "")


def folder_svg(fill, kind=None, small=False, open_=False):
    sw = 5 if small else 3            # thicker ink at 16-24px so the outline survives
    gw = 5 if small else 3.4
    if open_:
        body = (f'<path d="{OPEN_BACK}" fill="{fill}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
                f'<path d="{OPEN_FRONT}" fill="{PAPER}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
    else:
        body = f'<path d="{FOLDER}" fill="{fill}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
    if kind and not (small and kind in ("templates", "publicshare", "documents")):
        body += glyph(kind, gw)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="72" height="72" viewBox="0 0 72 72">{body}</svg>\n'


# name -> (fill, glyph, open)
ICONS = {
    "folder": (SKY, None, False),
    "inode-directory": (SKY, None, False),  # Dolphin uses the mimetype icon for plain folders
    "folder-open": (SKY, None, True),
    "folder-drag-accept": (ACCENT, None, True),
    "folder-documents": (MINT, "documents", False),
    "folder-text": (MINT, "documents", False),
    "folder-download": (BUTTER, "download", False),
    "folder-downloads": (BUTTER, "download", False),
    "folder-music": (ACCENT, "music", False),
    "folder-sound": (ACCENT, "music", False),
    "folder-pictures": (SKY, "pictures", False),
    "folder-picture": (SKY, "pictures", False),
    "folder-images": (SKY, "pictures", False),
    "folder-image": (SKY, "pictures", False),
    "folder-videos": (MINT, "videos", False),
    "folder-video": (MINT, "videos", False),
    "folder-desktop": (BUTTER, "desktop", False),
    "user-desktop": (BUTTER, "desktop", False),
    "folder-templates": (ACCENT, "templates", False),
    "folder-publicshare": (MINT, "publicshare", False),
    "folder-public": (MINT, "publicshare", False),
    "user-home": (SKY, "home", False),
    "folder-home": (SKY, "home", False),
}
FIXED = [16, 22, 24, 32, 48, 64]


def main():
    if OUT.exists():
        shutil.rmtree(OUT)            # only ever our own generated folder
    dirs = []
    (OUT / "scalable/places").mkdir(parents=True)
    dirs.append(("scalable/places", "Size=64\nMinSize=8\nMaxSize=512\nType=Scalable"))
    for size in FIXED:
        d = OUT / f"{size}x{size}/places"
        d.mkdir(parents=True)
        dirs.append((f"{size}x{size}/places", f"Size={size}\nType=Fixed"))
    for name, (fill, kind, open_) in ICONS.items():
        (OUT / f"scalable/places/{name}.svg").write_text(folder_svg(fill, kind, False, open_))
        for size in FIXED:
            if size <= 24:
                (OUT / f"{size}x{size}/places/{name}.svg").write_text(folder_svg(fill, kind, True, open_))
            else:
                os.symlink(f"../../scalable/places/{name}.svg", OUT / f"{size}x{size}/places/{name}.svg")
    index = ["[Icon Theme]", "Name=Mochi", "Comment=Mochi folders (K12) over Breeze Plus",
             f"Inherits={INHERITS}", "Example=folder", "",
             "DesktopDefault=48", "DesktopSizes=16,22,24,32,48,64",
             "ToolbarDefault=22", "ToolbarSizes=16,22,24,32,48",
             "SmallDefault=16", "SmallSizes=16,22,24,32,48",
             "PanelDefault=32", "PanelSizes=16,22,24,32,48,64", "",
             "Directories=" + ",".join(d for d, _ in dirs), ""]
    for d, spec in dirs:
        index += [f"[{d}]", spec, "Context=Places", ""]
    (OUT / "index.theme").write_text("\n".join(index))
    print(f"wrote {len(ICONS)} icons x {len(FIXED) + 1} sizes -> {OUT}")


if __name__ == "__main__":
    main()
