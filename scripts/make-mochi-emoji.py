#!/usr/bin/env python3
"""Generate the Mochi launcher's emoji data (glyph, CLDR name, keywords, group).

Source: GTK 4's built-in English emoji data (/org/gtk/libgtk/emoji/en.data, from
Unicode CLDR). end-4's fuzzel-emoji.sh list runs names and keywords together with
no separator, so it can't give a clean name for the preview row.

Output: shell/dots/.config/quickshell/ii/modules/mochi/launcher/emoji-en.json
Run:    python3 scripts/make-mochi-emoji.py
"""
import json
import pathlib

import gi

gi.require_version("Gtk", "4.0")
from gi.repository import Gio, GLib, Gtk  # noqa: E402,F401  (importing Gtk registers its resources)

# GTK groups: 0 smileys, 1 people, 2 components (hair/skin, skipped), 3 nature, 4 food,
# 5 travel, 6 activities, 7 objects, 8 symbols, 9 flags
SKIP_GROUPS = {2}
SKIN_PLACEHOLDERS = {0, 0x1F3FB}  # GTK marks "has skin tones" with these

data = Gio.resources_lookup_data("/org/gtk/libgtk/emoji/en.data", 0)
items = GLib.Variant.new_from_bytes(GLib.VariantType.new("a(aussasasu)"), data, True).unpack()

out = []
for codepoints, name, _, keywords, _, group in items:
    if group in SKIP_GROUPS:
        continue
    cps = [c for c in codepoints if c not in SKIN_PLACEHOLDERS]
    # Single text-default symbols need VS16 to render as emoji
    if len(cps) == 1 and cps[0] < 0x1F000:
        cps.append(0xFE0F)
    out.append({
        "e": "".join(chr(c) for c in cps),
        "n": name.lower(),
        "k": " ".join(k.lower() for k in keywords if k.lower() not in name.lower().split()),
        "g": group,
    })

dest = pathlib.Path(__file__).resolve().parent.parent / \
    "shell/dots/.config/quickshell/ii/modules/mochi/launcher/emoji-en.json"
dest.write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
print(f"{len(out)} emoji -> {dest}")
