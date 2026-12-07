#!/usr/bin/env bash
# Undo mochi-splash.sh:  sudo bash ~/dotfiles/scripts/mochi-splash-undo.sh
# Puts back /etc/mkinitcpio.conf, /etc/mkinitcpio.d/linux.preset and the ESP refind.conf from
# /var/backups/mochi-splash/, rebuilds the initramfs and checks it the same way
# (exit 0, image(s) present and not empty). Removes the Mochi Plymouth theme and restores
# the previous default theme. The plymouth package stays installed (inactive without the hook).
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "run me with sudo: sudo bash $0" >&2
    exit 1
fi

ESP_REFIND="/boot/efi/EFI/refind"
REFIND_CONF="$ESP_REFIND/refind.conf"
MKCONF="/etc/mkinitcpio.conf"
PRESET="/etc/mkinitcpio.d/linux.preset"
BK="/var/backups/mochi-splash"
IMG="/boot/initramfs-linux.img"
FALLBACK_IMG="/boot/initramfs-linux-fallback.img"
THEME_DST="/usr/share/plymouth/themes/mochi"

say() { printf '\033[1m[mochi]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[mochi] %s\033[0m\n' "$*" >&2; exit 1; }

for f in mkinitcpio.conf linux.preset refind.conf; do
    [ -f "$BK/$f" ] || die "no backup $BK/$f; was mochi-splash.sh run? Nothing changed."
done

say "1/5 timeshift snapshot"
timeshift --create --comments "before mochi splash undo" --scripted || die "snapshot failed; nothing changed"

say "2/5 restoring $MKCONF, $PRESET, $REFIND_CONF"
cp -p "$BK/mkinitcpio.conf" "$MKCONF"
cp -p "$BK/linux.preset" "$PRESET"
cp -p "$BK/refind.conf" "$REFIND_CONF"

say "3/5 plymouth theme"
PREV="$(cat "$BK/previous-theme" 2>/dev/null || true)"
if [ -n "$PREV" ] && [ "$PREV" != "mochi" ] && command -v plymouth-set-default-theme >/dev/null; then
    plymouth-set-default-theme "$PREV" || say "    couldn't set $PREV back (harmless: the hook is gone)"
fi
rm -rf "$THEME_DST"

say "4/5 mkinitcpio -P"
if [ -e "$BK/.fallback-created-by-mochi" ] && ! grep -qE "^PRESETS=.*fallback" "$PRESET"; then
    rm -f "$FALLBACK_IMG"   # only the one the splash script added
fi
mkinitcpio -P || die "mkinitcpio -P failed. The restored files are in place; backups kept in $BK. Restore the Timeshift snapshot \"before mochi splash\" if Linux doesn't boot (GRUB: F8 / Esc)."
[ -s "$IMG" ] || die "$IMG missing or empty after the rebuild (backups kept in $BK)"
if grep -qE "^PRESETS=.*fallback" "$PRESET"; then
    [ -s "$FALLBACK_IMG" ] || die "$FALLBACK_IMG missing or empty after the rebuild (backups kept in $BK)"
fi
grep -qw plymouth <(grep '^HOOKS=' "$MKCONF") && die "HOOKS still has plymouth?"
say "    ok: $(du -h "$IMG" | cut -f1) $IMG"

say "5/5 cleaning up $BK"
rm -rf "$BK"
say "done: boot splash removed, everything as before. Reboot when convenient."
