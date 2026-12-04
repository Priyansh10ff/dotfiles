#!/usr/bin/env python3
"""Remove the static bottom-right mochi from a Mochi wallpaper.

The live desktop mascot (K01/K10) sits exactly where the wallpapers draw a big
sleeping mochi, so the desktop uses a copy with that one painted out. The fill is
the wallpaper's own 12px dot pattern, taken from a clean 12x12 tile, so the patch
is invisible.

    python3 scripts/make-mochi-desktop-wallpaper.py IN.png OUT.png

Used for wallpaper.png -> wallpaper-desktop.png and
wallpaper-night.png -> wallpaper-night-desktop.png (home/mochi/.local/share/mochi/).
"""
import sys

from PIL import Image

PERIOD = 12                 # dot pattern repeats every 12px in x and y
CLEAN = (1104, 504)         # top-left of a 12x12 tile with nothing but background
REGION = (1700, 900)        # search area: from here to the bottom-right corner
MARGIN = 8                  # extra pixels around the found art (anti-aliasing)


def main(src: str, dst: str) -> None:
    im = Image.open(src).convert("RGB")
    px = im.load()
    w, h = im.size
    cx, cy = CLEAN
    tile = [[px[cx + i, cy + j] for j in range(PERIOD)] for i in range(PERIOD)]

    def pattern(x: int, y: int):
        return tile[(x - cx) % PERIOD][(y - cy) % PERIOD]

    xs, ys = [], []
    for y in range(REGION[1], h):
        for x in range(REGION[0], w):
            if px[x, y] != pattern(x, y):
                xs.append(x)
                ys.append(y)
    if not xs:
        sys.exit(f"{src}: nothing to remove in the bottom-right corner")

    x0, x1 = max(REGION[0], min(xs) - MARGIN), min(w - 1, max(xs) + MARGIN)
    y0, y1 = max(REGION[1], min(ys) - MARGIN), min(h - 1, max(ys) + MARGIN)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px[x, y] = pattern(x, y)
    im.save(dst, optimize=True)
    print(f"{dst}: patched x {x0}-{x1}, y {y0}-{y1}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
