#!/usr/bin/env python3
"""Generate a custom rEFInd theme + refind.conf for rog-arch.

Usage:  python make_refind_theme.py [--preview]
Output: ~/dotfiles/system/refind/theme/*.png and ~/dotfiles/system/refind/refind.conf
Needs:  python-pillow, fontconfig (fc-match), refind (for source logos)
"""
import glob, os, subprocess, sys
from PIL import Image, ImageDraw, ImageFont

# ---------- tweak these ----------
ACCENT  = (255, 43, 43)      # selection brackets (ROG red)
BG      = (10, 10, 10)
CARD    = (17, 17, 17)
BORDER  = (38, 38, 38)
FG      = (237, 237, 237)
DIM     = (95, 95, 95)
GRID    = (24, 24, 24)
ICON    = 320                # must match big_icon_size in refind.conf
TIMEOUT = 30
HOST    = "ROG-ARCH"
ENTRIES = [("arch", "ARCH LINUX", "01", "os_arch.png"),
           ("windows", "WINDOWS", "02", "os_win8.png")]
# ---------------------------------

HOME = os.path.expanduser("~")
OUT_DIR = os.path.join(HOME, "dotfiles/system/refind/theme")
CONF = os.path.join(HOME, "dotfiles/system/refind/refind.conf")
ICON_SRC = os.environ.get("REFIND_ICONS", "/usr/share/refind/icons")


def font(bold=False):
    q = "monospace:bold" if bold else "monospace"
    path = subprocess.run(["fc-match", "-f", "%{file}", q],
                          capture_output=True, text=True).stdout.strip()
    return path


def screen_size():
    for f in glob.glob("/sys/class/drm/card*-eDP-*/modes"):
        line = open(f).readline().strip()
        if "x" in line:
            w, h = line.split("x")
            return int(w), int(h.rstrip("i"))
    return 2560, 1600


def spaced(text, n=2):
    return (" " * (n - 1)).join(text) if n > 1 else text


def silhouette(src, size):
    """Turn a logo into a flat single-colour shape (drops shadows)."""
    im = Image.open(src).convert("RGBA")
    a = im.getchannel("A").point(lambda v: 255 if v > 170 else 0)
    bbox = a.getbbox()
    a = a.crop(bbox)
    scale = size / max(a.size)
    a = a.resize((max(1, round(a.width * scale)), max(1, round(a.height * scale))),
                 Image.LANCZOS)
    flat = Image.new("RGBA", a.size, FG + (0,))
    flat.putalpha(a)
    return flat


def make_tile(label, idx, logo_file, regular, bold):
    im = Image.new("RGBA", (ICON, ICON), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    m = 20                                   # transparent margin around the card
    d.rectangle([m, m, ICON - m - 1, ICON - m - 1], fill=CARD, outline=BORDER, width=2)
    d.text((m + 16, m + 12), idx, font=ImageFont.truetype(regular, 16), fill=DIM)
    logo = silhouette(os.path.join(ICON_SRC, logo_file), 112)
    im.alpha_composite(logo, ((ICON - logo.width) // 2, m + 62 + (112 - logo.height) // 2))
    f = ImageFont.truetype(bold, 20)
    t = spaced(label, 1)
    w = d.textlength(t, font=f)
    d.text(((ICON - w) / 2, ICON - m - 52), t, font=f, fill=FG)
    return im


def make_selection():
    tile = ICON * 9 // 8                     # rEFInd draws selection at 9/8 of icon size
    im = Image.new("RGBA", (tile, tile), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    i, L, t = 14, 52, 4                       # inset, bracket length, thickness
    c = ACCENT + (255,)
    a, b = i, tile - i                        # outer edges of the frame
    for x in (a, b - L):                      # horizontal arms
        d.rectangle([x, a, x + L - 1, a + t - 1], fill=c)
        d.rectangle([x, b - t, x + L - 1, b - 1], fill=c)
    for y in (a, b - L):                      # vertical arms
        d.rectangle([a, y, a + t - 1, y + L - 1], fill=c)
        d.rectangle([b - t, y, b - 1, y + L - 1], fill=c)
    return im


def make_background(W, H, regular, bold):
    s = H / 1600
    im = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(im)
    step = max(24, round(40 * s))
    for x in range(step, W, step):
        for y in range(step, H, step):
            d.point((x, y), fill=GRID)
    pad = round(64 * s)
    fb, fr, fs = (ImageFont.truetype(bold, round(22 * s)),
                  ImageFont.truetype(regular, round(16 * s)),
                  ImageFont.truetype(regular, round(15 * s)))
    # top-left identity
    d.rectangle([pad, pad + round(4 * s), pad + round(10 * s), pad + round(24 * s)], fill=ACCENT)
    d.text((pad + round(22 * s), pad), spaced(HOST, 1), font=fb, fill=FG)
    d.text((pad + round(22 * s), pad + round(36 * s)), "uefi // select system", font=fr, fill=DIM)
    # top-right
    t = "BOOT"
    d.text((W - pad - d.textlength(t, font=fr), pad + round(4 * s)), t, font=fr, fill=DIM)
    # bottom bar
    y = H - pad - round(16 * s)
    d.line([pad, y - round(20 * s), W - pad, y - round(20 * s)], fill=(28, 28, 28), width=max(1, round(s)))
    hint = "[<] [>]  select      [enter]  boot"
    d.text((pad, y), hint, font=fs, fill=DIM)
    auto = f"auto -> windows in {TIMEOUT}s"
    d.text((W - pad - d.textlength(auto, font=fs), y), auto, font=fs, fill=DIM)
    return im


CONF_TEXT = f"""# ---- behaviour ----
timeout {TIMEOUT}
default_selection "Windows"
scanfor manual
showtools apple_recovery
hideui label,hints,arrows,badges,editor,safemode,hwtest,singleuser

# ---- look ----
resolution max
big_icon_size {ICON}
banner themes/void/background.png
banner_scale fillscreen
selection_big themes/void/selection_big.png
selection_small themes/void/selection_small.png

# ---- entries ----
menuentry "Arch Linux" {{
    icon    /EFI/refind/themes/void/os_arch.png
    volume  65dca3c2-4a6b-4022-83fe-598eebaa403b
    loader  /boot/vmlinuz-linux
    initrd  /boot/initramfs-linux.img
    options "root=UUID=839c06d0-f45b-4214-8052-f3eee7a0cedc rw loglevel=3 quiet"
}}

menuentry "Windows" {{
    icon    /EFI/refind/themes/void/os_windows.png
    loader  /EFI/Microsoft/Boot/bootmgfw.efi
}}
"""


def main():
    regular, bold = font(), font(True)
    W, H = screen_size()
    os.makedirs(OUT_DIR, exist_ok=True)
    bg = make_background(W, H, regular, bold)
    bg.save(os.path.join(OUT_DIR, "background.png"), optimize=True)
    sel = make_selection()
    sel.save(os.path.join(OUT_DIR, "selection_big.png"))
    Image.new("RGBA", (64, 64), (0, 0, 0, 0)).save(os.path.join(OUT_DIR, "selection_small.png"))
    tiles = []
    for key, label, idx, src in ENTRIES:
        t = make_tile(label, idx, src, regular, bold)
        t.save(os.path.join(OUT_DIR, f"os_{key}.png"))
        tiles.append(t)
    with open(CONF, "w") as f:
        f.write(CONF_TEXT)
    print(f"screen {W}x{H} | font {os.path.basename(bold)}")
    print(f"theme  -> {OUT_DIR}\nconfig -> {CONF}")

    if "--preview" in sys.argv:              # rough mock of how rEFInd lays it out
        pv = bg.convert("RGBA")
        tile = ICON * 9 // 8
        x0 = (W - tile * len(tiles)) // 2
        y0 = (H - tile) // 2
        for i, t in enumerate(tiles):
            x = x0 + i * tile
            if i == len(tiles) - 1:          # Windows = default selection
                pv.alpha_composite(sel, (x, y0))
            pv.alpha_composite(t, (x + (tile - ICON) // 2, y0 + (tile - ICON) // 2))
        pv.convert("RGB").save(os.path.join(OUT_DIR, "preview.png"))
        print("preview -> " + os.path.join(OUT_DIR, "preview.png"))


if __name__ == "__main__":
    main()
