#!/usr/bin/env python3
"""Five extra Mochi wallpapers (2560x1600): sakura, tea time, beach, space, rainy day.

Usage:  python3 scripts/make-mochi-wallpapers.py
Output: home/mochi/.local/share/mochi/wallpapers/<name>.svg  (the editable source)
                                                  <name>.png  (rendered with rsvg-convert)
They are only added, never applied: pick one in end-4's wallpaper picker (or right-click the
desktop > change wallpaper) and browse to ~/.local/share/mochi/wallpapers/.

To change one: edit its scene function below (or the .svg directly) and run this again.
Style: K11 Mochi tokens: ink outlines, flat fills, solid shadows, 12px dot texture, no gradients.
The bottom-right corner is kept clear for the live desktop mascot.
"""
import math
import os
import random
import subprocess

W, H = 2560, 1600
INK, PAPER, DOUGH = "#4a3530", "#fffaf5", "#f7e9de"
ACCENT, ALERT, BUTTER, MINT, SKY = "#ffb3a7", "#e07a6a", "#ffe8a3", "#cfe8d4", "#cfe3f5"
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "home/mochi/.local/share/mochi/wallpapers")
SW = 9  # outline width


def dots(alpha=0.055, color=INK):
    return (f'<defs><pattern id="dots" width="12" height="12" patternUnits="userSpaceOnUse">'
            f'<circle cx="6" cy="6" r="1.7" fill="{color}" fill-opacity="{alpha}"/></pattern></defs>'
            f'<rect width="{W}" height="{H}" fill="url(#dots)"/>')


def mochi(x, y, s=1.0, fill=PAPER, face="happy", blush=ACCENT, flip=False, extra=""):
    """a mochi standing with its base centre at (x, y); s=1 is 150 px wide"""
    eyes = {
        "happy": '<circle cx="56" cy="68" r="6" fill="#4a3530"/><circle cx="94" cy="68" r="6" fill="#4a3530"/>'
                 '<path d="M68 84 Q75 91 82 84" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>',
        "sleep": '<path d="M48 70 Q56 76 64 70 M86 70 Q94 76 102 70" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>'
                 '<path d="M70 86 Q75 89 80 86" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>',
        "wink": '<circle cx="56" cy="68" r="6" fill="#4a3530"/><path d="M86 70 Q94 63 102 70" fill="none" stroke="#4a3530" stroke-width="4" stroke-linecap="round"/>'
                '<path d="M66 83 Q75 94 84 83 Z" fill="#e07a6a" stroke="#4a3530" stroke-width="3.5" stroke-linejoin="round"/>',
        "wow": '<circle cx="56" cy="66" r="7" fill="#4a3530"/><circle cx="94" cy="66" r="7" fill="#4a3530"/>'
               '<ellipse cx="75" cy="88" rx="6" ry="7" fill="#4a3530"/>',
    }[face]
    t = f'translate({x - 75 * s} {y - 124 * s}) scale({s})'
    if flip:
        t += ' translate(150 0) scale(-1 1)'
    return (f'<g transform="{t}">'
            f'<path d="M14 122 C 8 60 40 14 75 14 C 110 14 142 60 136 122 C 112 130 38 130 14 122 Z" fill="{fill}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
            f'<ellipse cx="40" cy="84" rx="10" ry="6" fill="{blush}"/><ellipse cx="110" cy="84" rx="10" ry="6" fill="{blush}"/>'
            f'{eyes}{extra}</g>')


def star(x, y, r, fill=BUTTER, sw=6):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.45
        pts.append(f"{x + rr * math.cos(a):.1f},{y + rr * math.sin(a):.1f}")
    return f'<polygon points="{" ".join(pts)}" fill="{fill}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'


def blossom(x, y, r, fill=ACCENT, rot=0):
    petals = "".join(
        f'<ellipse cx="0" cy="{-r * 0.62:.1f}" rx="{r * 0.42:.1f}" ry="{r * 0.55:.1f}" transform="rotate({i * 72})" fill="{fill}" stroke="{INK}" stroke-width="5"/>'
        for i in range(5))
    return f'<g transform="translate({x} {y}) rotate({rot})">{petals}<circle r="{r * 0.22:.1f}" fill="{BUTTER}" stroke="{INK}" stroke-width="4"/></g>'


def petal(x, y, s, rot, fill=ACCENT):
    return (f'<path transform="translate({x} {y}) rotate({rot}) scale({s})" d="M0 0 C 14 -18 34 -10 30 8 C 26 22 8 22 0 0 Z" '
            f'fill="{fill}" stroke="{INK}" stroke-width="{4 / s:.1f}" stroke-linejoin="round"/>')


def cloud(x, y, s=1.0, fill=PAPER):
    return (f'<path transform="translate({x} {y}) scale({s})" d="M0 60 h220 a40 40 0 0 0 -10 -78 a58 58 0 0 0 -108 -18 a44 44 0 0 0 -82 40 a30 30 0 0 0 -20 56 Z" '
            f'fill="{fill}" stroke="{INK}" stroke-width="{SW / s:.1f}" stroke-linejoin="round"/>')


def svg(bg, body, dot_alpha=0.055, dot_color=INK):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
            f'<rect width="{W}" height="{H}" fill="{bg}"/>{dots(dot_alpha, dot_color)}{body}</svg>')


# ------------------------------------------------------------------ 1. sakura picnic
def sakura():
    rnd = random.Random(7)
    b = []
    # branch from the top-right corner
    b.append(f'<path d="M2600 120 C 2300 150 2100 260 1880 300 C 1760 322 1660 300 1560 330" fill="none" stroke="{INK}" stroke-width="34" stroke-linecap="round"/>')
    b.append(f'<path d="M2600 120 C 2300 150 2100 260 1880 300 C 1760 322 1660 300 1560 330" fill="none" stroke="#8a6f66" stroke-width="20" stroke-linecap="round"/>')
    b.append(f'<path d="M2140 230 C 2100 330 2040 400 1980 440" fill="none" stroke="{INK}" stroke-width="22" stroke-linecap="round"/>')
    b.append(f'<path d="M2140 230 C 2100 330 2040 400 1980 440" fill="none" stroke="#8a6f66" stroke-width="10" stroke-linecap="round"/>')
    for x, y, r, rot in [(1580, 320, 44, 10), (1680, 290, 38, 40), (1790, 330, 50, 0), (1900, 280, 42, 25), (2010, 250, 54, 50),
                         (2130, 220, 40, 15), (2250, 180, 50, 35), (2380, 150, 44, 5), (2490, 120, 40, 60), (1990, 450, 46, 20),
                         (2060, 380, 36, 45), (2300, 230, 34, 10), (1730, 360, 30, 30), (2440, 200, 32, 70)]:
        b.append(blossom(x, y, r, ACCENT if rnd.random() > 0.3 else "#ffd3cb", rot))
    # a little mochi sitting on the branch
    b.append(mochi(1890, 296, 0.75, PAPER, "sleep"))
    # falling petals
    for _ in range(34):
        x, y = rnd.uniform(900, 2520), rnd.uniform(420, 1350)
        b.append(petal(x, y, rnd.uniform(0.7, 1.3), rnd.uniform(0, 360), ACCENT if rnd.random() > 0.4 else "#ffd3cb"))
    # picnic blanket bottom-left with two mochis and a dango
    b.append(f'<g transform="translate(120 1360) skewX(-18)">'
             f'<rect x="0" y="0" width="760" height="220" rx="26" fill="{BUTTER}" stroke="{INK}" stroke-width="{SW}"/>'
             + "".join(f'<rect x="{30 + i * 90}" y="0" width="44" height="220" fill="{ACCENT}" fill-opacity="0.45"/>' for i in range(8))
             + "".join(f'<rect x="0" y="{24 + j * 66}" width="760" height="30" fill="{ACCENT}" fill-opacity="0.35"/>' for j in range(3))
             + f'<rect x="0" y="0" width="760" height="220" rx="26" fill="none" stroke="{INK}" stroke-width="{SW}"/></g>')
    b.append(mochi(330, 1440, 1.5, PAPER, "happy"))
    b.append(mochi(560, 1452, 1.15, "#ffd3cb", "wink"))
    # dango skewer
    b.append(f'<g transform="translate(760 1300) rotate(18)"><line x1="0" y1="-120" x2="0" y2="120" stroke="{INK}" stroke-width="9" stroke-linecap="round"/>'
             f'<circle cy="-70" r="40" fill="#ffd3cb" stroke="{INK}" stroke-width="{SW}"/><circle cy="0" r="40" fill="{PAPER}" stroke="{INK}" stroke-width="{SW}"/>'
             f'<circle cy="70" r="40" fill="{MINT}" stroke="{INK}" stroke-width="{SW}"/></g>')
    return svg("#fbe8e3", "".join(b))


# ------------------------------------------------------------------ 2. tea time
def tea():
    b = []
    # saucer + big cup bottom-left; a mochi bathing in the tea
    b.append(f'<ellipse cx="560" cy="1540" rx="520" ry="80" fill="{PAPER}" stroke="{INK}" stroke-width="{SW}"/>')
    b.append(f'<path d="M940 1170 C 1110 1150 1140 1380 960 1400" fill="none" stroke="{INK}" stroke-width="58" stroke-linecap="round"/>')
    b.append(f'<path d="M940 1170 C 1110 1150 1140 1380 960 1400" fill="none" stroke="{PAPER}" stroke-width="34" stroke-linecap="round"/>')
    b.append(f'<path d="M180 1110 H 960 C 960 1360 860 1520 570 1520 C 280 1520 180 1360 180 1110 Z" fill="{PAPER}" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>')
    b.append(f'<path d="M260 1260 q 60 -30 120 0 t 120 0 t 120 0 t 120 0 t 120 0" fill="none" stroke="{ACCENT}" stroke-width="22" stroke-linecap="round"/>')
    b.append(mochi(570, 1100, 2.3, "#e9f3e5", "sleep"))
    b.append(f'<ellipse cx="570" cy="1112" rx="392" ry="54" fill="#d9b48f" stroke="{INK}" stroke-width="{SW}"/>')
    b.append(f'<path d="M300 1112 q 40 -12 80 0 M720 1104 q 40 -12 80 0" fill="none" stroke="{PAPER}" stroke-width="8" stroke-linecap="round" stroke-opacity="0.8"/>')
    # steam curls
    for x, d in [(430, 0), (580, 30), (730, 10)]:
        b.append(f'<path d="M{x} {790 - d} c -40 -50 40 -90 0 -140 c -40 -50 40 -90 0 -140" fill="none" stroke="{INK}" stroke-width="10" stroke-linecap="round" stroke-opacity="0.55"/>')
    # tea bag tag hanging over the rim
    b.append(f'<path d="M900 1112 C 940 1150 960 1200 990 1250" fill="none" stroke="{INK}" stroke-width="5"/>'
             f'<rect x="960" y="1240" width="80" height="96" rx="12" fill="{MINT}" stroke="{INK}" stroke-width="7"/>')
    # cookies + a sugar cube friend
    for x, y, r in [(1330, 1470, 92), (1520, 1500, 74)]:
        b.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#e8c08f" stroke="{INK}" stroke-width="{SW}"/>'
                 + "".join(f'<circle cx="{x + dx}" cy="{y + dy}" r="9" fill="{INK}"/>' for dx, dy in [(-30, -20), (24, -32), (10, 20), (-20, 34), (40, 14)]))
    b.append(f'<g transform="translate(1180 1330) rotate(-6)"><rect width="130" height="130" rx="20" fill="{PAPER}" stroke="{INK}" stroke-width="{SW}"/>'
             f'<circle cx="46" cy="60" r="7" fill="{INK}"/><circle cx="86" cy="60" r="7" fill="{INK}"/>'
             f'<path d="M56 80 Q66 90 76 80" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>'
             f'<ellipse cx="30" cy="80" rx="10" ry="6" fill="{ACCENT}"/><ellipse cx="102" cy="80" rx="10" ry="6" fill="{ACCENT}"/></g>')
    # a few hearts floating up with the steam
    for x, y, s in [(880, 640, 1.0), (980, 520, 0.7), (360, 560, 0.8)]:
        b.append(f'<path transform="translate({x} {y}) scale({s})" d="M0 20 C -40 -14 -14 -46 0 -20 C 14 -46 40 -14 0 20 Z" fill="{ACCENT}" stroke="{INK}" stroke-width="{7 / s:.1f}" stroke-linejoin="round"/>')
    return svg("#fdf1d8", "".join(b))


# ------------------------------------------------------------------ 3. beach day
def beach():
    b = []
    # sea band and sand
    b.append(f'<path d="M0 860 C 400 820 800 900 1280 860 S 2160 820 2560 870 V 1600 H 0 Z" fill="#a9d3ea" stroke="{INK}" stroke-width="{SW}"/>')
    for y in (960, 1060):
        b.append(f'<path d="M{80} {y} ' + " ".join(f"q 60 -26 120 0" for _ in range(20)) + f'" fill="none" stroke="{PAPER}" stroke-width="10" stroke-linecap="round" stroke-opacity="0.85"/>')
    b.append(f'<path d="M0 1240 C 500 1180 900 1300 1500 1250 S 2300 1200 2560 1260 V 1600 H 0 Z" fill="{BUTTER}" stroke="{INK}" stroke-width="{SW}"/>')
    # sun top-right with rays
    b.append("".join(f'<line x1="{2230 + 150 * math.cos(a):.0f}" y1="{240 + 150 * math.sin(a):.0f}" x2="{2230 + 205 * math.cos(a):.0f}" y2="{240 + 205 * math.sin(a):.0f}" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>'
                     for a in [i * math.pi / 6 for i in range(12)]))
    b.append(f'<circle cx="2230" cy="240" r="115" fill="{BUTTER}" stroke="{INK}" stroke-width="{SW}"/>')
    b.append(cloud(1350, 200, 1.1))
    b.append(cloud(700, 300, 0.8))
    # mochi floating on a swim ring in the sea
    b.append(f'<ellipse cx="1500" cy="1000" rx="170" ry="54" fill="{ALERT}" stroke="{INK}" stroke-width="{SW}"/>'
             + "".join(f'<path d="M{1500 + 170 * math.cos(a):.0f} {1000 + 54 * math.sin(a):.0f} L {1500 + 100 * math.cos(a):.0f} {1000 + 30 * math.sin(a):.0f}" stroke="{PAPER}" stroke-width="30"/>' for a in (0.5, 2.2, 3.8, 5.3)))
    b.append(mochi(1500, 1000, 1.35, PAPER, "happy"))
    b.append(f'<path d="M1330 1000 A 170 54 0 0 0 1670 1000" fill="none" stroke="{INK}" stroke-width="{SW}"/>')
    # umbrella + a sunhat mochi on the sand (left)
    b.append(f'<line x1="520" y1="760" x2="560" y2="1430" stroke="{INK}" stroke-width="16" stroke-linecap="round"/>')
    b.append(f'<path d="M180 820 Q 520 560 880 760 Q 790 720 700 780 Q 620 720 530 790 Q 440 730 350 800 Q 270 760 180 820 Z" fill="{ACCENT}" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>')
    b.append(mochi(420, 1460, 1.6, PAPER, "wink",
                   extra=f'<ellipse cx="75" cy="30" rx="88" ry="16" fill="{BUTTER}" stroke="{INK}" stroke-width="4"/><path d="M38 30 C 40 -10 110 -10 112 30 Z" fill="{BUTTER}" stroke="{INK}" stroke-width="4"/><path d="M40 22 H110" stroke="{ALERT}" stroke-width="7"/>'))
    # bucket, shells, starfish
    b.append(f'<path d="M780 1360 L 800 1480 H 900 L 920 1360 Z" fill="{MINT}" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>'
             f'<path d="M780 1360 Q 850 1290 920 1360" fill="none" stroke="{INK}" stroke-width="7"/>')
    b.append(star(1050, 1450, 52, ACCENT, 7))
    b.append(f'<path d="M1240 1440 q 40 -70 80 0 z" fill="{PAPER}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
             f'<path d="M1262 1440 l 18 -40 l 18 40" fill="none" stroke="{INK}" stroke-width="4"/>')
    # gulls
    for x, y in [(1000, 470), (1100, 420), (1800, 520)]:
        b.append(f'<path d="M{x} {y} q 30 -30 60 0 q 30 -30 60 0" fill="none" stroke="{INK}" stroke-width="9" stroke-linecap="round"/>')
    return svg("#e4f1fa", "".join(b))


# ------------------------------------------------------------------ 4. space trip (a dark one)
def space():
    rnd = random.Random(3)
    b = []
    for _ in range(70):   # tiny stars
        b.append(f'<circle cx="{rnd.uniform(0, W):.0f}" cy="{rnd.uniform(0, H):.0f}" r="{rnd.choice([3, 4, 5])}" fill="{PAPER}" fill-opacity="{rnd.uniform(0.4, 0.9):.2f}"/>')
    for x, y, r in [(400, 260, 34), (1200, 180, 24), (1700, 420, 30), (900, 760, 20), (2350, 860, 26), (200, 980, 22)]:
        b.append(star(x, y, r, BUTTER, 6))
    # ringed planet top-right
    b.append(f'<g transform="translate(2050 420) rotate(-16)">'
             f'<path d="M-330 0 A 330 80 0 0 0 330 0" fill="none" stroke="{INK}" stroke-width="40"/>'
             f'<path d="M-330 0 A 330 80 0 0 0 330 0" fill="none" stroke="{MINT}" stroke-width="22"/>'
             f'<circle r="190" fill="{ACCENT}" stroke="{INK}" stroke-width="{SW}"/>'
             f'<path d="M-150 -70 q 150 40 300 0 M-180 20 q 180 40 360 0" fill="none" stroke="{ALERT}" stroke-width="18" stroke-linecap="round"/>'
             f'<path d="M-330 0 A 330 80 0 0 1 330 0" fill="none" stroke="{INK}" stroke-width="40"/>'
             f'<path d="M-330 0 A 330 80 0 0 1 330 0" fill="none" stroke="{MINT}" stroke-width="22"/></g>')
    # little moon with craters bottom-left, an astronaut mochi standing on it
    b.append(f'<circle cx="430" cy="1700" r="560" fill="#d8d3e8" stroke="{INK}" stroke-width="{SW}"/>')
    for x, y, r in [(250, 1260, 50), (520, 1220, 34), (680, 1320, 44), (380, 1380, 28)]:
        b.append(f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{r * 0.6:.0f}" fill="#bdb5d6" stroke="{INK}" stroke-width="6"/>')
    b.append(mochi(470, 1170, 1.7, PAPER, "wow"))
    b.append(f'<circle cx="470" cy="1072" r="150" fill="{SKY}" fill-opacity="0.25" stroke="{INK}" stroke-width="{SW}"/>'
             f'<path d="M380 1000 q 30 -40 80 -50" fill="none" stroke="{PAPER}" stroke-width="14" stroke-linecap="round"/>')
    b.append(f'<line x1="560" y1="1180" x2="760" y2="980" stroke="{INK}" stroke-width="9"/>'
             f'<path d="M760 980 L 900 1010 L 770 1060 Z" fill="{BUTTER}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>')
    # a rocket zooming across the middle
    b.append(f'<g transform="translate(1250 860) rotate(-30)">'
             f'<path d="M-150 -40 Q -210 0 -150 40 Z" fill="{BUTTER}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
             f'<path d="M-130 -54 H 80 Q 170 -54 200 0 Q 170 54 80 54 H -130 Z" fill="{PAPER}" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>'
             f'<circle cx="60" r="26" fill="{SKY}" stroke="{INK}" stroke-width="7"/>'
             f'<path d="M-90 -54 L -140 -110 L -40 -54 Z M-90 54 L -140 110 L -40 54 Z" fill="{ALERT}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/></g>')
    # a shooting star
    b.append(f'<path d="M1500 220 L 1850 330" stroke="{PAPER}" stroke-width="8" stroke-linecap="round" stroke-opacity="0.6"/>' + star(1500, 220, 28, BUTTER, 6))
    return svg("#3d3654", "".join(b), dot_alpha=0.07, dot_color=PAPER)


# ------------------------------------------------------------------ 5. rainy day
def rain():
    rnd = random.Random(11)
    b = []
    b.append(cloud(380, 140, 1.5, "#eef0f4"))
    b.append(cloud(1260, 90, 1.2, "#eef0f4"))
    b.append(cloud(1880, 200, 1.4, "#eef0f4"))
    for _ in range(120):   # rain streaks
        x, y = rnd.uniform(60, 2500), rnd.uniform(380, 1300)
        if 150 < x < 1140 and y > 640:      # dry under the umbrella
            continue
        b.append(f'<line x1="{x:.0f}" y1="{y:.0f}" x2="{x - 14:.0f}" y2="{y + 44:.0f}" stroke="#7fa6c4" stroke-width="7" stroke-linecap="round"/>')
    # puddles
    for x, y, rx in [(560, 1500, 330), (1500, 1530, 240)]:
        b.append(f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{rx * 0.16:.0f}" fill="{SKY}" stroke="{INK}" stroke-width="{SW}"/>'
                 f'<ellipse cx="{x}" cy="{y}" rx="{rx * 0.55:.0f}" ry="{rx * 0.07:.0f}" fill="none" stroke="{PAPER}" stroke-width="6"/>')
    # a big umbrella with two mochis sharing it
    b.append(f'<path d="M640 760 C 640 1100 650 1300 660 1420" fill="none" stroke="{INK}" stroke-width="16" stroke-linecap="round"/>'
             f'<path d="M660 1420 q 0 50 -46 50" fill="none" stroke="{INK}" stroke-width="16" stroke-linecap="round"/>')
    b.append(f'<path d="M180 900 Q 640 500 1100 900 Q 1020 850 940 900 Q 870 840 790 900 Q 720 845 640 900 Q 560 845 490 900 Q 410 840 340 900 Q 260 850 180 900 Z" '
             f'fill="{ALERT}" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>'
             f'<path d="M640 560 Q 560 700 490 900 M640 560 Q 720 700 790 900" fill="none" stroke="{INK}" stroke-width="6"/>')
    b.append(mochi(500, 1470, 1.55, PAPER, "happy"))
    b.append(mochi(780, 1470, 1.25, MINT, "sleep"))
    # rain boots on the little one
    b.append(f'<path d="M720 1450 h 40 v 30 h -50 z M800 1450 h 40 v 30 h -50 z" fill="{BUTTER}" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>')
    # a frog mochi in the puddle and a paper boat
    b.append(mochi(1500, 1530, 0.95, "#b9dcb0", "wink",
                   extra=f'<circle cx="46" cy="26" r="20" fill="#b9dcb0" stroke="{INK}" stroke-width="5"/><circle cx="104" cy="26" r="20" fill="#b9dcb0" stroke="{INK}" stroke-width="5"/>'
                         f'<circle cx="46" cy="26" r="7" fill="{INK}"/><circle cx="104" cy="26" r="7" fill="{INK}"/>'))
    b.append(f'<g transform="translate(1200 1470)"><path d="M-90 0 H 90 L 60 40 H -60 Z" fill="{PAPER}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
             f'<path d="M-50 0 L 0 -80 L 50 0 Z" fill="{PAPER}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/></g>')
    # snail friend
    b.append(f'<g transform="translate(1850 1440)"><path d="M-80 40 H 90 Q 120 40 110 10 Q 100 -10 90 10" fill="{BUTTER}" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>'
             f'<circle cx="-10" cy="0" r="56" fill="{ACCENT}" stroke="{INK}" stroke-width="{SW}"/>'
             f'<path d="M-10 0 m 0 -30 a 30 30 0 1 1 -28 22 a 18 18 0 1 1 22 -6" fill="none" stroke="{INK}" stroke-width="6"/>'
             f'<line x1="98" y1="8" x2="112" y2="-36" stroke="{INK}" stroke-width="5"/><circle cx="112" cy="-40" r="7" fill="{INK}"/></g>')
    return svg("#e6ebf1", "".join(b))


SCENES = {"sakura-picnic": sakura, "tea-time": tea, "beach-day": beach, "space-trip": space, "rainy-day": rain}


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, fn in SCENES.items():
        s = os.path.join(OUT, f"{name}.svg")
        with open(s, "w") as f:
            f.write(fn())
        subprocess.run(["rsvg-convert", "-w", str(W), "-h", str(H), "-o", os.path.join(OUT, f"{name}.png"), s], check=True)
        print(name)


if __name__ == "__main__":
    main()
