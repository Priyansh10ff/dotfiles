#!/usr/bin/env python3
"""Mochi: theme GTK, Qt, fuzzel, hyprlock and terminals with the fixed Mochi palette.

end-4 normally renders its matugen templates from the wallpaper. Mochi turns that
off (enableAppsAndShell = false) and renders the same templates here with fixed colours.
Stdlib only.
"""
import json
import os
import re
import sys
import tomllib
from pathlib import Path

HOME = Path.home()
MOCHI = HOME / ".local/share/mochi"
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config"))
STATE = Path(os.environ.get("XDG_STATE_HOME", HOME / ".local/state")) / "quickshell/user/generated"

colors = json.loads((MOCHI / "colors.json").read_text())
colors.setdefault("source_color", colors["primary"])


def kitty_palette():
    pal = {}
    for line in (MOCHI / "kitty-theme.conf").read_text().splitlines():
        parts = line.split()
        if len(parts) == 2 and parts[1].startswith("#"):
            pal[parts[0]] = parts[1]
    return pal


TOKEN = re.compile(r"\{\{\s*colors\.([a-z_]+)\.(default|light|dark)\.(hex_stripped|hex|red|green|blue)\s*\}\}")


def render(text, wallpaper):
    missing = set()

    def sub(m):
        name, _, fmt = m.groups()
        if name not in colors:
            missing.add(name)
            return m.group(0)
        hx = colors[name]
        if fmt == "hex":
            return hx
        if fmt == "hex_stripped":
            return hx.lstrip("#")
        i = {"red": 1, "green": 3, "blue": 5}[fmt]
        return str(int(hx[i:i + 2], 16))

    out = TOKEN.sub(sub, text).replace("{{image}}", wallpaper)
    return out, missing


FIXED_GTK = {"#374B3E": "#cfe8d4", "#D1E9D6": "#4a3530", "#B5CCBA": "#4f8f5e"}


def style_on(key, default=True):
    """MOCHI-STYLE switches in ~/.config/mochi/config.json ("appStyle": {...}); missing = default."""
    try:
        v = (json.loads((CONFIG / "mochi/config.json").read_text()).get("appStyle") or {}).get(key, default)
    except Exception:
        return default
    return v is not False if default else v is True


def add_shapes(css, folder, name):
    """MOCHI-STYLE layer 1: the Mochi shapes block (pill buttons, K11 switches...) next to gtk.css.
    Written as a file in the same folder so Flatpak apps (which see ~/.config/gtk-*) get it too."""
    target = folder / "mochi-shapes.css"
    if not style_on("shapes"):
        if target.exists():
            target.unlink()
        return css
    src = MOCHI / "gtk"
    try:
        block = (src / "common.css").read_text() + (src / ("gtk4-extra.css" if name == "gtk4" else "gtk3-extra.css")).read_text()
    except OSError:
        return css
    folder.mkdir(parents=True, exist_ok=True)
    target.write_text(block)
    return css.rstrip() + "\n\n/* Mochi shapes (MOCHI-STYLE): switch off with appStyle.shapes = false */\n@import 'mochi-shapes.css';\n"


def render_matugen_templates():
    cfg_path = CONFIG / "matugen/config.toml"
    if not cfg_path.exists():
        print(f"mochi: no {cfg_path}, skipping templates")
        return
    cfg = tomllib.loads(cfg_path.read_text())
    wallpaper = ""
    try:
        wallpaper = json.loads((CONFIG / "illogical-impulse/config.json").read_text())["background"]["wallpaperPath"]
    except Exception:
        pass
    for name, t in cfg.get("templates", {}).items():
        if name in ("m3colors", "wallpaper"):  # colors.json is copied as-is; wallpaper path is end-4's
            continue
        src = Path(os.path.expanduser(t["input_path"]))
        dst = Path(os.path.expanduser(t["output_path"]))
        if not src.exists():
            continue
        out, missing = render(src.read_text(), wallpaper)
        if name in ("gtk3", "gtk4"):
            # end-4's GTK templates hard-code dark "success" colours; use Mochi mint instead
            for dark, mochi in FIXED_GTK.items():
                out = out.replace(dark, mochi)
        if missing:
            print(f"mochi: {name}: unknown colours {sorted(missing)}, left as-is", file=sys.stderr)
        if name in ("gtk3", "gtk4"):
            out = add_shapes(out, dst.parent, name)
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_text(out)
        print(f"mochi: rendered {name}")


def write_terminal_sequences():
    # fish/zsh print this file on every new shell, so it must hold Mochi colours too
    pal = kitty_palette()
    esc = lambda body: f"\x1b]{body}\x1b\\"
    seq = [esc(f"4;{n};{pal[f'color{n}']}") for n in list(range(16)) + list(range(232, 256)) if f"color{n}" in pal]
    seq += [
        esc(f"10;{pal['foreground']}"),
        esc(f"11;{pal['background']}"),
        esc(f"12;{pal['cursor']}"),
        esc(f"17;{pal['selection_background']}"),
        esc(f"19;{pal['selection_foreground']}"),
    ]
    out = STATE / "terminal/sequences.txt"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("".join(seq))
    print("mochi: wrote terminal sequences")


def write_kdeglobals():
    """Qt apps (Dolphin, KDE settings) read their colours from kdeglobals."""
    ink, ink_soft, paper, dough = "#4a3530", "#8a6f66", "#fffaf5", "#f7e9de"
    common = {
        "ForegroundNormal": ink, "ForegroundInactive": ink_soft, "ForegroundActive": "#e07a6a",
        "ForegroundLink": "#4f84bb", "ForegroundVisited": "#a85f8a", "ForegroundNegative": "#d9604f",
        "ForegroundNeutral": "#b07d12", "ForegroundPositive": "#4f8f5e",
        "DecorationFocus": ink, "DecorationHover": "#e07a6a",
    }
    groups = {
        "Colors:Window": {"BackgroundNormal": dough, "BackgroundAlternate": "#f0dfd2"},
        "Colors:View": {"BackgroundNormal": paper, "BackgroundAlternate": dough},
        "Colors:Button": {"BackgroundNormal": paper, "BackgroundAlternate": "#ffe8a3"},
        "Colors:Header": {"BackgroundNormal": paper, "BackgroundAlternate": dough},
        "Colors:Selection": {"BackgroundNormal": "#ffb3a7", "BackgroundAlternate": "#f39a8c",
                             "ForegroundNormal": ink, "ForegroundInactive": "#6e554d"},
        "Colors:Tooltip": {"BackgroundNormal": ink, "BackgroundAlternate": "#6e554d",
                           "ForegroundNormal": paper, "ForegroundInactive": "#e5d2c4"},
        "Colors:Complementary": {"BackgroundNormal": ink, "BackgroundAlternate": "#6e554d",
                                 "ForegroundNormal": paper, "ForegroundInactive": "#e5d2c4"},
    }
    path = CONFIG / "kdeglobals"
    lines = path.read_text().splitlines() if path.exists() else []

    # Drop the colour groups we own, keep every other section untouched
    kept, skip = [], False
    for line in lines:
        m = re.match(r"^\[(.+)\]$", line.strip())
        if m:
            skip = m.group(1) in groups or m.group(1).startswith("Colors:Header][")
        if not skip:
            kept.append(line)
    while kept and not kept[-1].strip():
        kept.pop()

    for name, vals in groups.items():
        kept += ["", f"[{name}]"]
        for k, v in {**common, **vals}.items():
            kept.append(f"{k}={v}")
    path.write_text("\n".join(kept) + "\n")
    print("mochi: wrote kdeglobals colours")


if __name__ == "__main__":
    render_matugen_templates()
    write_terminal_sequences()
    write_kdeglobals()
