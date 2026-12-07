#!/usr/bin/env python3
"""rEFInd background for the A06 wake-up story: mochi fast asleep under the two tiles.

Takes the Mochi rEFInd background (greeting, countdown pill, peeking mochi in the
bottom-right corner), paints that corner mochi out with the image's own 11px dot pattern,
and draws a sleeping mochi ("z z") peeking up at the bottom centre, under the tiles and
the countdown pill. The result is a static PNG; rEFInd's timeout / default are untouched.

    python3 scripts/make-mochi-refind-background.py IN.png OUT.png

Needs Pillow and rsvg-convert (librsvg). Run on the original background
(git show 87be0612:system/refind/theme-mochi/background.png).
"""
import subprocess
import sys
import tempfile

from PIL import Image

PERIOD = 11              # dot pattern period (x and y)
CLEAN = (200, 240)       # top-left of a clean area (nothing but background)
CORNER = (1700, 1200)    # the old peeking mochi lives right/below of this
MARGIN = 8
INK = "#4a3530"

# 300x240 art (same body as every Mochi board), scaled 1.5, centred at x 1280,
# body top (art y 40) at y 1380, so it peeks up from the bottom edge.
SCALE, CX, TOP = 1.5, 1280, 1380
ART = f"""<svg xmlns="http://www.w3.org/2000/svg" width="2560" height="1600" viewBox="0 0 2560 1600">
<g transform="translate({CX - 150 * SCALE} {TOP - 40 * SCALE}) scale({SCALE})">
<path d="M30 200 C 20 110 80 40 150 40 C 220 40 280 110 270 200 C 230 215 70 215 30 200 Z" fill="#fffaf5" stroke="{INK}" stroke-width="7"/>
<ellipse cx="88" cy="152" rx="15" ry="8" fill="#ffb3a7"/><ellipse cx="212" cy="152" rx="15" ry="8" fill="#ffb3a7"/>
<path d="M103 123 q 12 10 24 0 M173 123 q 12 10 24 0" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>
<path d="M141 150 q 9 7 18 0" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>
<text x="236" y="58" font-family="Fredoka, Nunito, sans-serif" font-size="30" font-weight="600" fill="{INK}">z</text>
<text x="262" y="30" font-family="Fredoka, Nunito, sans-serif" font-size="20" font-weight="600" fill="{INK}">z</text>
</g></svg>"""


def main(src: str, dst: str) -> None:
    im = Image.open(src).convert("RGB")
    px = im.load()
    w, h = im.size
    cx, cy = CLEAN

    def pattern(x: int, y: int):
        return px[cx + (x - cx) % PERIOD, cy + (y - cy) % PERIOD]

    xs, ys = [], []
    for y in range(CORNER[1], h):
        for x in range(CORNER[0], w):
            if px[x, y] != pattern(x, y):
                xs.append(x)
                ys.append(y)
    if xs:
        x0, x1 = max(CORNER[0], min(xs) - MARGIN), min(w - 1, max(xs) + MARGIN)
        y0, y1 = max(CORNER[1], min(ys) - MARGIN), min(h - 1, max(ys) + MARGIN)
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                px[x, y] = pattern(x, y)
        print(f"painted out x {x0}-{x1}, y {y0}-{y1}")

    with tempfile.NamedTemporaryFile(suffix=".png") as tmp:
        subprocess.run(["rsvg-convert", "-w", str(w), "-h", str(h), "-o", tmp.name, "-"],
                       input=ART.encode(), check=True)
        art = Image.open(tmp.name).convert("RGBA")
    out = Image.alpha_composite(im.convert("RGBA"), art).convert("RGB")
    out.save(dst, optimize=True)
    print(f"wrote {dst}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
