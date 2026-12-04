#!/usr/bin/env python3
"""Generate the Mochi Kvantum theme (K11 shapes for Qt apps) into the mochi-kvantum stow package.

Usage:  python3 scripts/make-mochi-kvantum.py
Output: home/mochi-kvantum/.config/Kvantum/Mochi/{Mochi.kvconfig,Mochi.svg}

Every framed element is a 9-slice: <name>-<state> (interior) plus
<name>-<state>-{top,bottom,left,right,topleft,topright,bottomleft,bottomright}.
Corners are quarter circles with the ink border drawn inside, so a corner box of R px
gives radius R. No blur, no gradients, no drop shadows.
"""
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
OUT = REPO / "home/mochi-kvantum/.config/Kvantum/Mochi"

INK, SOFT, PAPER, DOUGH, DOUGH2 = "#4a3530", "#8a6f66", "#fffaf5", "#f7e9de", "#f0dfd2"
LINE, DIS, ACCENT, ACCENT2, ALERT = "#e5d2c4", "#c9b2a6", "#ffb3a7", "#f39a8c", "#e07a6a"
BUTTER, MINT, SKY, WHITE = "#ffe8a3", "#cfe8d4", "#cfe3f5", "#ffffff"
NONE = "none"

parts = []
cursor = [0]          # elements are laid out in a column so ids never overlap


def place(h):
    y = cursor[0]
    cursor[0] += h + 8
    return y


def nine(name, fill, border, r, bw=3, ox=0):
    """9-slice rounded box: corner size r, border width bw (inside)."""
    L = 12                         # edge/interior length in the svg
    y0 = place(2 * r + L)
    x0 = ox
    xs, ys = (x0, x0 + r, x0 + r + L), (y0, y0 + r, y0 + r + L)
    g = []
    f = fill if fill != NONE else "none"

    def rect(i, x, y, w, h, color):
        if color != "none":
            g.append(f'<rect id="{i}" x="{x}" y="{y}" width="{w}" height="{h}" fill="{color}"/>')

    # interior
    if fill != NONE:
        g.append(f'<rect id="{name}" x="{xs[1]}" y="{ys[1]}" width="{L}" height="{L}" fill="{f}"/>')
    else:
        g.append(f'<rect id="{name}" x="{xs[1]}" y="{ys[1]}" width="{L}" height="{L}" fill="#000000" fill-opacity="0"/>')
    # edges: fill band + ink line on the outer side
    for side, (x, y, w, h, bx, by, bwid, bhei) in {
        "top": (xs[1], ys[0], L, r, xs[1], ys[0], L, bw),
        "bottom": (xs[1], ys[2], L, r, xs[1], ys[2] + r - bw, L, bw),
        "left": (xs[0], ys[1], r, L, xs[0], ys[1], bw, L),
        "right": (xs[2], ys[1], r, L, xs[2] + r - bw, ys[1], bw, L),
    }.items():
        inner = []
        if fill != NONE:
            inner.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{f}"/>')
        else:
            inner.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#000000" fill-opacity="0"/>')
        if border != NONE and bw > 0:
            inner.append(f'<rect x="{bx}" y="{by}" width="{bwid}" height="{bhei}" fill="{border}"/>')
        g.append(f'<g id="{name}-{side}">{"".join(inner)}</g>')
    # corners
    h = bw / 2
    for corner, (cx, cy, sx, sy) in {
        "topleft": (xs[1], ys[1], -1, -1), "topright": (xs[2], ys[1], 1, -1),
        "bottomleft": (xs[1], ys[2], -1, 1), "bottomright": (xs[2], ys[2], 1, 1),
    }.items():
        # quarter disc centred on (cx, cy) with radius r, pointing towards (sx, sy)
        p0 = (cx + sx * r, cy)
        p1 = (cx, cy + sy * r)
        sweep = 1 if (sx * sy) < 0 else 0
        if corner in ("topleft", "bottomright"):
            sweep = 1
        else:
            sweep = 0
        bx0, by0 = min(cx, cx + sx * r), min(cy, cy + sy * r)
        inner = [f'<rect x="{bx0}" y="{by0}" width="{r}" height="{r}" fill="#000000" fill-opacity="0"/>']

        def disc(rad, color):
            # filled quarter disc centred on (cx, cy); fills only, so Qt's element bounds stay the r x r box
            a = (cx + sx * rad, cy)
            b = (cx, cy + sy * rad)
            return f'<path d="M{cx} {cy} L{a[0]} {a[1]} A{rad} {rad} 0 0 {sweep} {b[0]} {b[1]} Z" fill="{color}"/>'
        def ring(color):
            # quarter annulus between r - bw and r (the ink border), fill only
            ri = r - bw
            a, b = (cx + sx * r, cy), (cx, cy + sy * r)
            bi, ai = (cx, cy + sy * ri), (cx + sx * ri, cy)
            return (f'<path d="M{a[0]} {a[1]} A{r} {r} 0 0 {sweep} {b[0]} {b[1]} L{bi[0]} {bi[1]} '
                    f'A{ri} {ri} 0 0 {1 - sweep} {ai[0]} {ai[1]} Z" fill="{color}"/>')
        if fill != NONE:
            inner.append(disc(r - (bw if border != NONE else 0), f))
        if border != NONE and bw > 0:
            inner.append(ring(border))
        g.append(f'<g id="{name}-{corner}">{"".join(inner)}</g>')
    parts.append("\n".join(g))


def states(base, spec, r, bw=3):
    """spec: state -> (fill, border)"""
    for st, (fill, border) in spec.items():
        nine(f"{base}-{st}", fill, border, r, bw)


def icon(idn, body, size=16):
    y = place(size)
    parts.append(f'<g id="{idn}" transform="translate(0 {y})"><rect width="{size}" height="{size}" fill="#000000" fill-opacity="0"/>{body}</g>')


# ---------------------------------------------------------------- elements
BTN = {"normal": (PAPER, INK), "focused": (DOUGH, INK), "pressed": (ACCENT, INK),
       "toggled": (ACCENT, INK), "disabled": (PAPER, DIS)}
states("button", BTN, 10)
states("combo", BTN, 10)
# tool buttons: paper pills with an ink ring (K12 back/forward), disabled ones get a soft ring
states("tbutton", {"normal": (PAPER, INK), "focused": (DOUGH, INK), "pressed": (ACCENT, INK),
                   "toggled": (ACCENT, INK), "disabled": (PAPER, DIS)}, 10)
states("lineedit", {"normal": (WHITE, INK), "focused": (WHITE, INK), "pressed": (WHITE, INK),
                    "toggled": (WHITE, INK), "disabled": (PAPER, DIS)}, 10)
states("itemview", {"normal": (NONE, NONE), "focused": (DOUGH2, NONE), "pressed": (ACCENT, INK),
                    "toggled": (ACCENT, INK), "disabled": (NONE, NONE)}, 9, 2)
states("menu", {"normal": (PAPER, INK)}, 12)
states("menuitem", {"normal": (NONE, NONE), "focused": (ACCENT, INK), "pressed": (ACCENT, INK),
                    "toggled": (ACCENT, INK)}, 8, 2)
states("menubaritem", {"normal": (NONE, NONE), "focused": (DOUGH2, NONE), "pressed": (ACCENT, INK),
                       "toggled": (ACCENT, INK)}, 8, 2)
states("tooltip", {"normal": (INK, INK)}, 8)
states("tab", {"normal": (NONE, NONE), "focused": (DOUGH2, NONE), "pressed": (PAPER, INK),
               "toggled": (PAPER, INK), "disabled": (NONE, NONE)}, 10)
states("tabframe", {"normal": (PAPER, INK)}, 10)
states("header", {"normal": (DOUGH, LINE), "focused": (DOUGH2, LINE), "pressed": (ACCENT, LINE)}, 2, 1)
states("scrollbarslider", {"normal": (SOFT, NONE), "focused": (INK, NONE), "pressed": (INK, NONE),
                           "disabled": (DIS, NONE)}, 4, 0)
states("scrollbargroove", {"normal": (LINE, NONE), "focused": (LINE, NONE), "disabled": (LINE, NONE)}, 4, 0)
states("progress", {"normal": (WHITE, INK), "disabled": (PAPER, DIS)}, 8)
states("progress-pattern", {"normal": (ACCENT, NONE)}, 5, 0)
states("slider", {"normal": (WHITE, INK), "focused": (WHITE, INK), "pressed": (WHITE, INK),
                  "toggled": (ACCENT, INK), "disabled": (PAPER, DIS)}, 5, 2)
states("common", {"normal": (NONE, LINE)}, 8, 2)
states("groupbox", {"normal": (NONE, LINE)}, 12, 2)

# slider handle: paper disc with ink ring
for st, fill in {"normal": PAPER, "focused": DOUGH, "pressed": ACCENT, "toggled": ACCENT, "disabled": PAPER}.items():
    ring = DIS if st == "disabled" else INK
    icon(f"slidercursor-{st}", f'<circle cx="11" cy="11" r="9.5" fill="{fill}" stroke="{ring}" stroke-width="3"/>', 22)

# check boxes and radios (K11: rounded square / circle, ink ring, accent when on)
for st, (box, ring) in {"normal": (WHITE, INK), "focused": (DOUGH, INK), "pressed": (ACCENT, INK),
                        "disabled": (PAPER, DIS)}.items():
    icon(f"checkbox-{st}", f'<rect x="1.5" y="1.5" width="21" height="21" rx="7" fill="{box}" stroke="{ring}" stroke-width="3"/>', 24)
    icon(f"checkbox-checked-{st}", f'<rect x="1.5" y="1.5" width="21" height="21" rx="7" fill="{ACCENT if st != "disabled" else PAPER}" stroke="{ring}" stroke-width="3"/>'
         f'<path d="M7 12.5 l3.5 3.5 l6.5 -7" fill="none" stroke="{ring}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>', 24)
    icon(f"checkbox-tristate-{st}", f'<rect x="1.5" y="1.5" width="21" height="21" rx="7" fill="{BUTTER}" stroke="{ring}" stroke-width="3"/>'
         f'<path d="M7.5 12 h9" stroke="{ring}" stroke-width="3" stroke-linecap="round"/>', 24)
    icon(f"radio-{st}", f'<circle cx="12" cy="12" r="10.5" fill="{box}" stroke="{ring}" stroke-width="3"/>', 24)
    icon(f"radio-checked-{st}", f'<circle cx="12" cy="12" r="10.5" fill="{ACCENT if st != "disabled" else PAPER}" stroke="{ring}" stroke-width="3"/>'
         f'<circle cx="12" cy="12" r="4" fill="{ring}"/>', 24)

# arrows (chevrons) for combos, spin boxes, scroll bars, menus and tree expanders
CHEV = {"down": "M4 6 l4 4 l4 -4", "up": "M4 10 l4 -4 l4 4", "left": "M10 4 l-4 4 l4 4", "right": "M6 4 l4 4 l-4 4"}
for name in ("arrow", "tarrow"):
    for d, path in CHEV.items():
        for st in ("normal", "focused", "pressed", "toggled", "disabled"):
            c = DIS if st == "disabled" else INK
            icon(f"{name}-{d}-{st}", f'<path d="{path}" fill="none" stroke="{c}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>')
for st in ("normal", "focused", "pressed", "toggled", "disabled"):
    c = DIS if st == "disabled" else INK
    icon(f"tree-plus-{st}", f'<path d="{CHEV["right"]}" fill="none" stroke="{c}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>')
    icon(f"tree-minus-{st}", f'<path d="{CHEV["down"]}" fill="none" stroke="{c}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>')
    icon(f"menuitem-{st}", f'<path d="{CHEV["right"]}" fill="none" stroke="{c}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>')
    icon(f"spin-plus-{st}", f'<path d="M8 3.5 v9 M3.5 8 h9" stroke="{c}" stroke-width="2.4" stroke-linecap="round"/>')
    icon(f"spin-minus-{st}", f'<path d="M3.5 8 h9" stroke="{c}" stroke-width="2.4" stroke-linecap="round"/>')

svg = ('<svg xmlns="http://www.w3.org/2000/svg" width="120" height="%d" viewBox="0 0 120 %d">\n' % (cursor[0], cursor[0])
       + "\n".join(parts) + "\n</svg>\n")

KV = f"""[%General]
author=priyansh10ff
comment=Mochi: dough, paper and ink. Thick outlines, rounded pills, no blur or shadows.
x11drag=menubar_and_primary_toolbar
alt_mnemonic=true
left_tabs=false
attach_active_tab=false
mirror_doc_tabs=true
group_toolbar_buttons=false
toolbar_item_spacing=4
toolbar_interior_spacing=4
spread_progressbar=true
composite=true
menu_shadow_depth=0
tooltip_shadow_depth=0
spread_menuitems=true
splitter_width=3
scroll_width=8
scroll_arrows=false
scroll_min_extent=48
slider_width=10
slider_handle_width=22
slider_handle_length=22
tickless_slider_handle_size=22
center_toolbar_handle=true
check_size=22
textless_progressbar=false
progressbar_thickness=10
menubar_mouse_tracking=true
toolbutton_style=0
double_click=false
translucent_windows=false
blurring=false
popup_blurring=false
vertical_spin_indicators=false
spin_button_width=22
fill_rubberband=false
merge_menubar_with_toolbar=false
small_icon_size=16
large_icon_size=32
button_icon_size=16
toolbar_icon_size=22
combo_as_lineedit=true
animate_states=false
button_contents_shift=false
combo_menu=true
hide_combo_checkboxes=true
combo_focus_rect=false
groupbox_top_label=true
inline_spin_indicators=true
joined_inactive_tabs=false
layout_spacing=6
layout_margin=8
scrollbar_in_view=true
transient_scrollbar=false
transient_groove=false
submenu_overlap=0
tooltip_delay=-1
tree_branch_line=false
no_window_pattern=true
respect_DE=true
scrollable_menu=false
submenu_delay=150
no_inactiveness=true
reduce_window_opacity=0
reduce_menu_opacity=0
click_behavior=0
contrast=1.00
dialog_button_layout=0
intensity=1.00
saturation=1.00
shadowless_popup=true
drag_from_buttons=false
menu_blur_radius=0
tooltip_blur_radius=0

[GeneralColors]
window.color={DOUGH}
base.color={PAPER}
alt.base.color={DOUGH}
button.color={PAPER}
light.color={WHITE}
mid.light.color={DOUGH2}
dark.color={INK}
mid.color={LINE}
highlight.color={ACCENT}
inactive.highlight.color={ACCENT}
text.color={INK}
window.text.color={INK}
button.text.color={INK}
disabled.text.color={DIS}
tooltip.text.color={PAPER}
highlight.text.color={INK}
link.color=#4f84bb
link.visited.color=#a85f8a
progress.indicator.text.color={INK}

[Hacks]
transparent_ktitle_label=true
transparent_dolphin_view=false
transparent_pcmanfm_sidepane=false
blur_translucent=false
transparent_menutitle=true
respect_darkness=false
kcapacitybar_as_progressbar=true
force_size_grip=false
iconless_pushbutton=false
iconless_menu=false
disabled_icon_opacity=60
normal_default_pushbutton=true
single_top_toolbar=false
tint_on_mouseover=0
no_selection_tint=true
transparent_arrow_button=true
middle_click_scroll=false
opaque_colors=true
kinetic_scrolling=false
scroll_jump_workaround=true
centered_forms=false
noninteger_translucency=false
style_vertical_toolbars=false

[PanelButtonCommand]
frame=true
frame.element=button
frame.top=10
frame.bottom=10
frame.left=10
frame.right=10
interior=true
interior.element=button
indicator.size=12
indicator.element=arrow
text.normal.color={INK}
text.focus.color={INK}
text.press.color={INK}
text.toggle.color={INK}
text.disabled.color={DIS}
text.shadow=0
text.margin.top=0
text.margin.bottom=0
text.margin.left=6
text.margin.right=6
text.iconspacing=6
text.bold=false
min_height=+0.2font
frame.expansion=0

[PanelButtonTool]
inherits=PanelButtonCommand

[ToolbarButton]
inherits=PanelButtonCommand
frame.element=tbutton
interior.element=tbutton
indicator.element=tarrow
text.margin.left=2
text.margin.right=2

[Dock]
inherits=PanelButtonCommand
frame=false
interior=false

[DockTitle]
inherits=PanelButtonCommand
frame=false
interior=false
text.bold=true

[IndicatorSpinBox]
inherits=PanelButtonCommand
frame=false
interior=false
indicator.element=spin
indicator.size=12

[RadioButton]
inherits=PanelButtonCommand
frame=false
interior.element=radio

[CheckBox]
inherits=PanelButtonCommand
frame=false
interior.element=checkbox

[Focus]
frame=false

[GenericFrame]
inherits=PanelButtonCommand
frame=true
interior=false
frame.element=common
interior.element=common
frame.top=8
frame.bottom=8
frame.left=8
frame.right=8

[LineEdit]
inherits=PanelButtonCommand
frame.element=lineedit
interior.element=lineedit

[ToolbarLineEdit]
inherits=LineEdit

[DropDownButton]
inherits=PanelButtonCommand
frame=false
interior=false
indicator.element=arrow

[IndicatorArrow]
indicator.element=arrow
indicator.size=12

[ToolboxTab]
inherits=PanelButtonCommand

[Tab]
inherits=PanelButtonCommand
frame.element=tab
interior.element=tab
indicator.element=tab
text.margin.left=10
text.margin.right=10

[TabFrame]
inherits=PanelButtonCommand
frame.element=tabframe
interior.element=tabframe

[TreeExpander]
inherits=PanelButtonCommand
indicator.size=12
indicator.element=tree

[HeaderSection]
inherits=PanelButtonCommand
frame.element=header
interior.element=header
frame.top=2
frame.bottom=2
frame.left=2
frame.right=2

[SizeGrip]
indicator.element=resize-grip

[Toolbar]
inherits=PanelButtonCommand
frame=false
interior=false
indicator.size=0

[Slider]
inherits=PanelButtonCommand
frame.element=slider
interior.element=slider
frame.top=5
frame.bottom=5
frame.left=5
frame.right=5
focusFrame=false

[SliderCursor]
inherits=PanelButtonCommand
frame=false
interior.element=slidercursor

[Progressbar]
inherits=PanelButtonCommand
frame.element=progress
interior.element=progress
frame.top=5
frame.bottom=5
frame.left=5
frame.right=5
text.margin=0

[ProgressbarContents]
inherits=PanelButtonCommand
frame=true
frame.element=progress-pattern
interior.element=progress-pattern
frame.top=5
frame.bottom=5
frame.left=5
frame.right=5

[ItemView]
inherits=PanelButtonCommand
frame.element=itemview
interior.element=itemview
frame.top=9
frame.bottom=9
frame.left=9
frame.right=9
text.margin.top=2
text.margin.bottom=2
text.margin.left=4
text.margin.right=4

[Splitter]
frame=false
interior=false
indicator.size=0

[Scrollbar]
inherits=PanelButtonCommand
frame=false
interior=false
indicator.element=arrow
indicator.size=0

[ScrollbarSlider]
inherits=PanelButtonCommand
frame.element=scrollbarslider
interior.element=scrollbarslider
frame.top=4
frame.bottom=4
frame.left=4
frame.right=4
indicator.size=0

[ScrollbarGroove]
inherits=PanelButtonCommand
frame.element=scrollbargroove
interior.element=scrollbargroove
frame.top=4
frame.bottom=4
frame.left=4
frame.right=4

[Menu]
inherits=PanelButtonCommand
frame.element=menu
interior.element=menu
frame.top=12
frame.bottom=12
frame.left=12
frame.right=12
text.shadow=0

[MenuItem]
inherits=PanelButtonCommand
frame.element=menuitem
interior.element=menuitem
indicator.element=menuitem
frame.top=8
frame.bottom=8
frame.left=8
frame.right=8
text.margin.top=0
text.margin.bottom=0

[MenuBar]
inherits=PanelButtonCommand
frame=false
interior=false

[MenuBarItem]
inherits=PanelButtonCommand
frame.element=menubaritem
interior.element=menubaritem
frame.top=8
frame.bottom=8
frame.left=8
frame.right=8

[TitleBar]
inherits=PanelButtonCommand
frame=false
interior=false

[ComboBox]
inherits=PanelButtonCommand
frame.element=combo
interior.element=combo

[GroupBox]
inherits=GenericFrame
frame.element=groupbox
frame.top=12
frame.bottom=12
frame.left=12
frame.right=12
text.bold=true

[TabBarFrame]
inherits=GenericFrame
frame=false
interior=false

[ToolTip]
inherits=GenericFrame
frame.element=tooltip
interior.element=tooltip
interior=true
frame.top=8
frame.bottom=8
frame.left=8
frame.right=8
text.normal.color={PAPER}
text.focus.color={PAPER}

[StatusBar]
inherits=GenericFrame
frame=false
interior=false

[Window]
frame=false
interior=false
"""


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "Mochi.svg").write_text(svg)
    (OUT / "Mochi.kvconfig").write_text(KV)
    print(f"wrote {OUT}/Mochi.svg ({cursor[0]}px tall) and Mochi.kvconfig")


if __name__ == "__main__":
    main()
