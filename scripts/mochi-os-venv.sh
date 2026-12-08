#!/usr/bin/env bash
# Mochi OS: the private Python venv for the link between laptops (MOCHI-OS-3). No sudo.
#   bash ~/dotfiles/scripts/mochi-os-venv.sh
# Installs into ~/.local/share/mochi/venv only (never the system): spake2 (pairing codes),
# zeroconf (finding friends on the same Wi-Fi), cryptography (keys, certificates), psutil (task manager),
# pillow + piexif (photo demo), segno (QR codes), dbus-fast (Bluetooth for walk-away lock and the phone demo).
set -euo pipefail
V="$HOME/.local/share/mochi/venv"
[ -x "$V/bin/python" ] || python3 -m venv "$V"
"$V/bin/pip" install --disable-pip-version-check -q --upgrade "spake2>=0.9,<1" "zeroconf>=0.150" "cryptography>=44" "psutil>=5.9" "pillow>=11" "piexif>=1.1" "segno>=1.6" "dbus-fast>=2.40"
"$V/bin/python" -c "import spake2, zeroconf, cryptography, psutil, PIL, piexif, segno, dbus_fast; print('mochi venv ready:', '$V')"
