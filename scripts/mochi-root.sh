#!/usr/bin/env bash
# Mochi: every root step in one place. Run once:  sudo bash ~/dotfiles/scripts/mochi-root.sh
# Then reboot. Undo everything with:              sudo bash ~/dotfiles/scripts/mochi-root-undo.sh
#
# What it does (only adds files, plus swaps refind.conf after backing it up):
#   0. Timeshift snapshot "before mochi root"
#   1. SDDM:     /usr/share/sddm/themes/mochi/ (A06: stretch + yawn, greeting by time) + /etc/sddm.conf.d/50-mochi-theme.conf
#   2. rEFInd:   /boot/efi/EFI/refind/themes/mochi/ (A06: mochi asleep under the tiles) + refind.conf from hosts/rog-arch
#                (old one kept as refind.conf.before-mochi; the "void" theme stays installed)
#   3. sudoers:  /etc/sudoers.d/50-mochi-efibootmgr (only "efibootmgr -n XXXX", for the boot-to-Windows button)
#   4. udev:     /etc/udev/rules.d/91-mochi-charge-limit.rules (battery stops charging at 80%)
#   5. packages: installs any missing ones from the list below (pacman -S --needed, no upgrade),
#                incl. kvantum for the Mochi Qt style; then switches Qt apps to it (user's kdeglobals)
#
# It never touches partitions, kernels, initramfs, PAM, fstab, the Windows partition
# or the bootloader binaries. Safe to re-run.
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "run me with sudo: sudo bash $0" >&2
    exit 1
fi

USER_NAME="${SUDO_USER:-priyansh}"
USER_HOME="$(getent passwd "$USER_NAME" | cut -d: -f6)"
REPO="$USER_HOME/dotfiles"
ESP_REFIND="/boot/efi/EFI/refind"
PACKAGES=(qt6-svg qt6-declarative python-pillow timeshift kvantum)

say() { printf '\033[1m[mochi]\033[0m %s\n' "$*"; }

[ -d "$REPO/system/sddm/mochi" ] || { echo "can't find $REPO/system/sddm/mochi" >&2; exit 1; }

# ---- 0. snapshot first ----------------------------------------------------
say "0/6 timeshift snapshot (this can take a minute)"
timeshift --create --comments "before mochi root" --scripted
say "    snapshot done (see: sudo timeshift --list)"

# ---- packages (before the themes), so the themes below can render ---------
say "1/6 packages"
missing=()
for p in "${PACKAGES[@]}"; do pacman -Qq "$p" >/dev/null 2>&1 || missing+=("$p"); done
if [ "${#missing[@]}" -gt 0 ]; then
    say "    installing: ${missing[*]}"
    pacman -S --needed --noconfirm "${missing[@]}"
else
    say "    nothing missing"
fi

# ---- 1. SDDM theme ----------------------------------------------------------
say "2/6 SDDM theme -> /usr/share/sddm/themes/mochi"
install -d -m 755 /usr/share/sddm/themes/mochi
cp -r "$REPO/system/sddm/mochi/." /usr/share/sddm/themes/mochi/
chown -R root:root /usr/share/sddm/themes/mochi
find /usr/share/sddm/themes/mochi -type d -exec chmod 755 {} +
find /usr/share/sddm/themes/mochi -type f -exec chmod 644 {} +
# Plasma removed by mochi-cleanup.sh: hide the "kde plasma" session button
if ! pacman -Qq plasma-desktop >/dev/null 2>&1; then
    sed -i 's/^secondarySession=.*/secondarySession=none/' /usr/share/sddm/themes/mochi/theme.conf
fi
if [ ! -d /etc/sddm.conf.d ]; then
    install -d -m 755 /etc/sddm.conf.d
    touch /etc/sddm.conf.d/.created-by-mochi
fi
cat > /etc/sddm.conf.d/50-mochi-theme.conf <<'EOF'
# Mochi login theme. Delete this file to go back to the default SDDM theme.
[Theme]
Current=mochi
EOF
chmod 644 /etc/sddm.conf.d/50-mochi-theme.conf
say "    wrote /etc/sddm.conf.d/50-mochi-theme.conf (Current=mochi)"

# ---- 2. rEFInd theme -------------------------------------------------------
say "3/6 rEFInd theme -> $ESP_REFIND/themes/mochi"
[ -f "$ESP_REFIND/refind.conf" ] || { echo "no $ESP_REFIND/refind.conf, skipping rEFInd" >&2; }
if [ -f "$ESP_REFIND/refind.conf" ]; then
    NEWCONF="$REPO/hosts/rog-arch/refind.conf"
    # sanity checks: never install a config that lost the 30s timeout, the Windows default or an entry
    grep -q '^timeout 30$' "$NEWCONF"
    grep -q '^default_selection "Windows"$' "$NEWCONF"
    grep -q 'loader  /EFI/Microsoft/Boot/bootmgfw.efi' "$NEWCONF"
    grep -q 'loader  /boot/vmlinuz-linux' "$NEWCONF"
    install -d -m 755 "$ESP_REFIND/themes/mochi"
    for f in background.png selection_big.png selection_small.png os_arch.png os_windows.png; do
        install -m 644 "$REPO/system/refind/theme-mochi/$f" "$ESP_REFIND/themes/mochi/$f"
    done
    if [ ! -f "$ESP_REFIND/refind.conf.before-mochi" ]; then
        cp -p "$ESP_REFIND/refind.conf" "$ESP_REFIND/refind.conf.before-mochi"
        say "    backed up refind.conf -> refind.conf.before-mochi"
    fi
    if [ -d /var/backups/mochi-splash ]; then
        # mochi-splash.sh added "splash" and a sub-entry to the live refind.conf: keep it
        say "    boot splash installed: keeping the current refind.conf (theme files updated)"
    else
        install -m 755 "$NEWCONF" "$ESP_REFIND/refind.conf"
        say "    installed refind.conf (theme paths -> themes/mochi; timeout 30, Windows default, entries unchanged)"
    fi
fi

# ---- 3. sudoers for the boot-to-Windows button ---------------------------
say "4/6 sudoers drop-in for 'efibootmgr -n XXXX' (BootNext only)"
tmp="$(mktemp)"
cat > "$tmp" <<EOF
# Mochi power menu "windows" tile: lets $USER_NAME set a one-shot BootNext without a password.
# Only "efibootmgr -n" with a 4-digit hex entry is allowed. Delete this file to remove it.
$USER_NAME ALL=(root) NOPASSWD: /usr/bin/efibootmgr -n [0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]
EOF
visudo -cf "$tmp" >/dev/null
install -m 440 -o root -g root "$tmp" /etc/sudoers.d/50-mochi-efibootmgr
rm -f "$tmp"
say "    wrote /etc/sudoers.d/50-mochi-efibootmgr"

# ---- 4. battery charge limit -----------------------------------------------
say "5/6 battery charge limit 80%"
cat > /etc/udev/rules.d/91-mochi-charge-limit.rules <<'EOF'
# Mochi: stop charging BAT0 at 80% (quick settings shows "charge limit 80%"). Delete to undo.
ACTION=="add|change", SUBSYSTEM=="power_supply", KERNEL=="BAT0", ATTR{charge_control_end_threshold}="80"
EOF
chmod 644 /etc/udev/rules.d/91-mochi-charge-limit.rules
if [ -w /sys/class/power_supply/BAT0/charge_control_end_threshold ]; then
    echo 80 > /sys/class/power_supply/BAT0/charge_control_end_threshold || true
fi
say "    wrote /etc/udev/rules.d/91-mochi-charge-limit.rules (now: $(cat /sys/class/power_supply/BAT0/charge_control_end_threshold 2>/dev/null || echo '?')%)"

# ---- Qt style: Kvantum + Mochi theme (user file, written as the user) -----
if [ -f /usr/lib/qt6/plugins/styles/libkvantum.so ] && [ -d "$USER_HOME/.config/Kvantum/Mochi" ]; then
    say "6/6 Qt apps -> Kvantum 'Mochi' style (was: $(sudo -u "$USER_NAME" kreadconfig6 --file "$USER_HOME/.config/kdeglobals" --group KDE --key widgetStyle))"
    sudo -u "$USER_NAME" kwriteconfig6 --file "$USER_HOME/.config/kdeglobals" --group KDE --key widgetStyle kvantum
    sudo -u "$USER_NAME" sh -c "printf '[General]\\ntheme=Mochi\\n' > '$USER_HOME/.config/Kvantum/kvantum.kvconfig'"
fi

say "done. Reboot to see the new rEFInd and SDDM themes."
say "undo: sudo bash $REPO/scripts/mochi-root-undo.sh"
