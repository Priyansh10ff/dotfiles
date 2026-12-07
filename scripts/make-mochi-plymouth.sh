#!/usr/bin/env bash
# Renders the Mochi Plymouth theme images (A06 step 2) into system/plymouth/mochi/.
# Needs rsvg-convert. Same mochi, same spot as the rEFInd background (2560x1600 design,
# art scaled 1.5, body top at y 1380, centred): mochi.png is the part above the bottom edge.
set -euo pipefail
OUT="$(cd "$(dirname "$0")/.." && pwd)/system/plymouth/mochi"
INK="#4a3530"
mkdir -p "$OUT"

# background: dough with the 12px dot texture
rsvg-convert -w 2560 -h 1600 -o "$OUT/background.png" - <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="2560" height="1600" viewBox="0 0 2560 1600">
<defs><pattern id="d" width="12" height="12" patternUnits="userSpaceOnUse"><circle cx="5.5" cy="5.5" r="2.9" fill="$INK" fill-opacity="0.055"/></pattern></defs>
<rect width="2560" height="1600" fill="#f7e9de"/><rect width="2560" height="1600" fill="url(#d)"/></svg>
SVG

# mochi opening one eye: 450x280 = art y 0..186.7 at scale 1.5
rsvg-convert -w 450 -h 280 -o "$OUT/mochi.png" - <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="450" height="280" viewBox="0 0 300 186.667">
<path d="M30 200 C 20 110 80 40 150 40 C 220 40 280 110 270 200 C 230 215 70 215 30 200 Z" fill="#fffaf5" stroke="$INK" stroke-width="7"/>
<ellipse cx="88" cy="152" rx="15" ry="8" fill="#ffb3a7"/><ellipse cx="212" cy="152" rx="15" ry="8" fill="#ffb3a7"/>
<path d="M103 125 q 12 9 24 0" fill="none" stroke="$INK" stroke-width="7" stroke-linecap="round"/>
<circle cx="185" cy="123" r="9" fill="$INK"/>
<path d="M141 150 q 9 7 18 0" fill="none" stroke="$INK" stroke-width="6" stroke-linecap="round"/></svg>
SVG

# one loading dot
rsvg-convert -w 26 -h 26 -o "$OUT/dot.png" - <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="26" height="26" viewBox="0 0 26 26"><circle cx="13" cy="13" r="12" fill="$INK"/></svg>
SVG
echo "rendered into $OUT"
