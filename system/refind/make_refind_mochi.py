#!/usr/bin/env python3
"""Generate the Mochi rEFInd theme (docs/mochi-kit K09) for rog-arch.

Usage:  python make_refind_mochi.py [--preview]
Output: ~/dotfiles/system/refind/theme-mochi/*.png
        (installed to /boot/efi/EFI/refind/themes/mochi/ by scripts/mochi-root.sh)
Needs:  python-pillow, Fredoka (home/mochi), refind (for the real OS logos)

The "void" theme (make_refind_theme.py, theme/) is kept as it is.

How rEFInd draws a big tile: the selection image (9/8 of big_icon_size) is drawn first,
then the OS icon on top, centred. So the icon is a card with a transparent inside:
unselected it shows the dough background, selected it shows the accent card + paper
ring from selection_big.png underneath.
"""
import glob
import os
import sys
from PIL import Image, ImageDraw, ImageFont

INK = (74, 53, 48)
INK_SOFT = (138, 111, 102)
PAPER = (255, 250, 245)
DOUGH = (247, 233, 222)
ACCENT = (255, 179, 167)
BUTTER = (255, 232, 163)

ICON = 320                       # must match big_icon_size in refind.conf (brief: 320px tiles)
SEL = ICON * 9 // 8              # rEFInd selection tile size
TIMEOUT = 30
ENTRIES = [("arch", "arch linux", "os_arch.png"),
           ("windows", "windows", "os_win8.png")]

HOME = os.path.expanduser("~")
REPO = os.path.join(HOME, "dotfiles")
OUT_DIR = os.path.join(REPO, "system/refind/theme-mochi")
FONT = os.path.join(REPO, "home/mochi/.local/share/fonts/fredoka/Fredoka-Variable.ttf")
ICON_SRC = os.environ.get("REFIND_ICONS", "/usr/share/refind/icons")

# Card geometry inside the 320px icon (room for the 10px hard shadow below)
M = 18
CARD = (M, 8, ICON - M, ICON - M - 2)        # x0, y0, x1, y1
RADIUS = 38
BORDER = 4
SHADOW = 10


def fredoka(size, weight=600):
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([weight, 100])
    except Exception:
        pass
    return f


def fallback_font():
    import subprocess
    return subprocess.run(["fc-match", "-f", "%{file}", ":charset=2190 2192:weight=bold"], capture_output=True, text=True).stdout.strip()


def screen_size():
    for f in glob.glob("/sys/class/drm/card*-eDP-*/modes"):
        line = open(f).readline().strip()
        if "x" in line:
            w, h = line.split("x")
            return int(w), int(h.rstrip("i"))
    return 2560, 1600


def supersample(draw_fn, size, k=4):
    """Draw at k x size and downscale, for smooth curves (PIL has no AA for shapes)."""
    big = Image.new("RGBA", (size[0] * k, size[1] * k), (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(big), k, big)
    return big.resize(size, Image.LANCZOS)


def make_tile(label, logo_file):
    def draw(d, k, img):
        x0, y0, x1, y1 = (v * k for v in CARD)
        d.rounded_rectangle([x0, y0 + SHADOW * k, x1, y1 + SHADOW * k], RADIUS * k, fill=INK + (255,))
        # transparent inside: punch the card area back out, then draw only the outline
        d.rounded_rectangle([x0, y0, x1, y1], RADIUS * k, fill=(0, 0, 0, 0))
        d.rounded_rectangle([x0, y0, x1, y1], RADIUS * k, outline=INK + (255,), width=BORDER * k)
        f = fredoka(28 * k)
        w = d.textlength(label, font=f)
        d.text(((ICON * k - w) / 2, (CARD[3] - 70) * k), label, font=f, fill=INK + (255,))
    tile = supersample(draw, (ICON, ICON))
    logo = Image.open(os.path.join(ICON_SRC, logo_file)).convert("RGBA").resize((130, 130), Image.LANCZOS)
    tile.alpha_composite(logo, ((ICON - 130) // 2, CARD[1] + 52))
    return tile


def make_selection():
    off = (SEL - ICON) // 2      # icon is centred on the selection tile

    def draw(d, k, img):
        x0, y0, x1, y1 = ((v + off) * k for v in CARD)
        ring = 9
        # paper ring with a thin ink edge (K09: selected tile gets a ring)
        d.rounded_rectangle([x0 - ring * k, y0 - ring * k, x1 + ring * k, y1 + SHADOW * k + ring * k],
                            (RADIUS + ring) * k, fill=INK + (255,))
        d.rounded_rectangle([x0 - (ring - 3) * k, y0 - (ring - 3) * k, x1 + (ring - 3) * k, y1 + SHADOW * k + (ring - 3) * k],
                            (RADIUS + ring - 3) * k, fill=PAPER + (255,))
        d.rounded_rectangle([x0, y0 + SHADOW * k, x1, y1 + SHADOW * k], RADIUS * k, fill=INK + (255,))
        d.rounded_rectangle([x0, y0, x1, y1], RADIUS * k, fill=ACCENT + (255,))
    return supersample(draw, (SEL, SEL))


def draw_dots(im, step=12, r=1.6):
    dot = Image.new("RGBA", (step * 4, step * 4), (0, 0, 0, 0))
    ImageDraw.Draw(dot).ellipse([step * 2 - r * 4, step * 2 - r * 4, step * 2 + r * 4, step * 2 + r * 4],
                                fill=(120, 80, 60, 20))
    dot = dot.resize((step, step), Image.LANCZOS)
    for x in range(0, im.width, step):
        for y in range(0, im.height, step):
            im.alpha_composite(dot, (x, y))


def peeking_mochi(scale):
    w, h = round(170 * scale), round(140 * scale)

    def draw(d, k, img):
        s = scale * k
        # body: M10 140 C 6 70 40 22 85 22 C 130 22 164 70 160 140 Z (approximated with an ellipse cap)
        d.chord([10 * s, 22 * s, 160 * s, 258 * s], 180, 360, fill=PAPER + (255,), outline=INK + (255,), width=round(4 * s))
        d.rectangle([12 * s, 139 * s, 158 * s, 141 * s], fill=PAPER + (255,))
        for cx in (66, 104):
            d.ellipse([(cx - 6) * s, 70 * s, (cx + 6) * s, 82 * s], fill=INK + (255,))
        d.arc([76 * s, 86 * s, 94 * s, 100 * s], 20, 160, fill=INK + (255,), width=round(4 * s))
        for cx in (48, 122):
            d.ellipse([(cx - 10) * s, 88 * s, (cx + 10) * s, 100 * s], fill=ACCENT + (255,))
    return supersample(draw, (w, h))


def make_background(W, H):
    s = W / 1440
    im = Image.new("RGBA", (W, H), DOUGH + (255,))
    draw_dots(im, step=max(8, round(6 * s)))
    d = ImageDraw.Draw(im)
    cy = H // 2                                    # rEFInd centres the icon row vertically
    top = cy - SEL // 2

    def centred(text, y, f, fill):
        w = d.textlength(text, font=f)
        d.text(((W - w) / 2, y), text, font=f, fill=fill)

    centred("good evening", top - round(150 * s), fredoka(round(44 * s)), INK)
    centred("where are we going today?", top - round(84 * s), fredoka(round(18 * s), 400), INK_SOFT)

    # "windows starts in 30" pill
    f = fredoka(round(17 * s), 500)
    a, b, c = "windows starts in", str(TIMEOUT), " to pick · enter to go"
    arrows = "← →"                                 # Fredoka has no arrow glyphs
    fa = ImageFont.truetype(fallback_font(), round(17 * s))
    gap, circ = round(14 * s), round(44 * s)
    wa, wc = d.textlength(a, font=f), d.textlength(arrows, font=fa) + d.textlength(c, font=f)
    pw = round(22 * s) * 2 + wa + gap + circ + gap + wc
    ph = round(68 * s)
    px, py = (W - pw) / 2, top + SEL + round(46 * s)
    bw = max(3, round(3 * s * 0.75))
    d.rounded_rectangle([px, py + round(5 * s), px + pw, py + ph + round(5 * s)], ph / 2, fill=INK)
    d.rounded_rectangle([px, py, px + pw, py + ph], ph / 2, fill=PAPER, outline=INK, width=bw)
    tx = px + round(22 * s)
    ty = py + ph / 2
    d.text((tx, ty), a, font=f, fill=INK, anchor="lm")
    cx = tx + wa + gap
    d.ellipse([cx, ty - circ / 2, cx + circ, ty + circ / 2], fill=BUTTER, outline=INK, width=bw)
    d.text((cx + circ / 2, ty), b, font=fredoka(round(17 * s), 600), fill=INK, anchor="mm")
    ax = cx + circ + gap
    d.text((ax, ty), arrows, font=fa, fill=INK_SOFT, anchor="lm")
    d.text((ax + d.textlength(arrows, font=fa), ty), c, font=f, fill=INK_SOFT, anchor="lm")

    # peeking mochi, bottom right (board: left 1210, top 700 at 1440x900)
    m = peeking_mochi(s)
    im.alpha_composite(m, (round(1210 * s), H - m.height))

    d.text((round(40 * s), H - round(34 * s) - round(14 * s)), "refind · mochi theme",
           font=fredoka(round(14 * s), 400), fill=INK_SOFT)
    return im


def main():
    W, H = screen_size()
    os.makedirs(OUT_DIR, exist_ok=True)
    bg = make_background(W, H)
    bg.convert("RGB").save(os.path.join(OUT_DIR, "background.png"), optimize=True)
    sel = make_selection()
    sel.save(os.path.join(OUT_DIR, "selection_big.png"))
    Image.new("RGBA", (64, 64), (0, 0, 0, 0)).save(os.path.join(OUT_DIR, "selection_small.png"))
    tiles = []
    for key, label, src in ENTRIES:
        t = make_tile(label, src)
        t.save(os.path.join(OUT_DIR, f"os_{key}.png"))
        tiles.append(t)
    print(f"screen {W}x{H}\ntheme -> {OUT_DIR}")

    if "--preview" in sys.argv:                    # mock of rEFInd's layout (8px between tiles)
        pv = bg.copy()
        x0 = (W + 8 - (SEL + 8) * len(tiles)) // 2
        y0 = (H - SEL) // 2
        for i, t in enumerate(tiles):
            x = x0 + i * (SEL + 8)
            if i == len(tiles) - 1:                # Windows = default selection
                pv.alpha_composite(sel, (x, y0))
            pv.alpha_composite(t, (x + (SEL - ICON) // 2, y0 + (SEL - ICON) // 2))
        pv.convert("RGB").save(os.path.join(OUT_DIR, "preview.png"))
        print("preview -> " + os.path.join(OUT_DIR, "preview.png"))


if __name__ == "__main__":
    main()
