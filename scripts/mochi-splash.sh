#!/usr/bin/env bash
# Mochi boot splash (MOCHI-ALIVE A06 step 2). Optional. Run once, after mochi-root.sh:
#     sudo bash ~/dotfiles/scripts/mochi-splash.sh
# Undo:  sudo bash ~/dotfiles/scripts/mochi-splash-undo.sh
#
# What it changes (everything is backed up to /var/backups/mochi-splash/ first):
#   1. Timeshift snapshot "before mochi splash" (aborts if that fails; nothing changed yet)
#   2. installs plymouth if missing (pacman -S --needed, no upgrade)
#   3. backs up /etc/mkinitcpio.conf, /etc/mkinitcpio.d/linux.preset and the ESP refind.conf
#   4. installs the theme to /usr/share/plymouth/themes/mochi and makes it the default
#   5. adds the `plymouth` hook right after `systemd` (or `udev`); no other hook is moved
#      or removed, MODULES is not touched (no NVIDIA modules in early KMS)
#   6. enables the "fallback" initramfs preset (needed for the no-splash entry below)
#   7. adds `splash` to the Arch Linux entry's options in refind.conf (root=UUID=… unchanged)
#   8. runs mkinitcpio -P and checks: exit 0, initramfs-linux.img and
#      initramfs-linux-fallback.img exist and are not empty. On any failure it puts all
#      three files back, rebuilds, and exits with a message.
#   9. adds a rEFInd sub-entry "boot without splash (fallback initramfs)" under Arch Linux
#      (select Arch Linux and press F2 / Insert to see it)
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "run me with sudo: sudo bash $0" >&2
    exit 1
fi

USER_NAME="${SUDO_USER:-priyansh}"
USER_HOME="$(getent passwd "$USER_NAME" | cut -d: -f6)"
REPO="$USER_HOME/dotfiles"
THEME_SRC="$REPO/system/plymouth/mochi"
THEME_DST="/usr/share/plymouth/themes/mochi"
ESP_REFIND="/boot/efi/EFI/refind"
REFIND_CONF="$ESP_REFIND/refind.conf"
MKCONF="/etc/mkinitcpio.conf"
PRESET="/etc/mkinitcpio.d/linux.preset"
BK="/var/backups/mochi-splash"
IMG="/boot/initramfs-linux.img"
FALLBACK_IMG="/boot/initramfs-linux-fallback.img"

say() { printf '\033[1m[mochi]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[mochi] %s\033[0m\n' "$*" >&2; exit 1; }

# ---- checks before touching anything -----------------------------------------
[ -f "$THEME_SRC/mochi.plymouth" ] || die "can't find $THEME_SRC (is the repo at $REPO?)"
[ -f "$REFIND_CONF" ] || die "no $REFIND_CONF (is the ESP mounted at /boot/efi?)"
[ -f "$MKCONF" ] && [ -f "$PRESET" ] || die "missing $MKCONF or $PRESET"
[ -e "$BK/mkinitcpio.conf" ] && die "already installed (backups in $BK). Undo first: sudo bash $REPO/scripts/mochi-splash-undo.sh"
[ "$(grep -c '^HOOKS=' "$MKCONF")" -eq 1 ] || die "expected exactly one HOOKS= line in $MKCONF"
HOOKS_OLD="$(grep '^HOOKS=' "$MKCONF")"
echo "$HOOKS_OLD" | grep -qw plymouth && die "HOOKS already has plymouth; not touching it"
echo "$HOOKS_OLD" | grep -qE '[( ](systemd|udev)[ )]' || die "HOOKS has neither systemd nor udev: $HOOKS_OLD"
# the Arch Linux entry and its options line
ARCH_OPTS="$(awk '/^menuentry "Arch Linux"/{f=1} f&&/^[[:space:]]*options[[:space:]]+"/{print; exit} f&&/^}/{exit}' "$REFIND_CONF")"
[ -n "$ARCH_OPTS" ] || die "no options line in the \"Arch Linux\" entry of $REFIND_CONF"
echo "$ARCH_OPTS" | grep -q 'root=' || die "the Arch Linux options have no root=: $ARCH_OPTS"
OPTS_VALUE="$(echo "$ARCH_OPTS" | sed -E 's/^[[:space:]]*options[[:space:]]+"(.*)"[[:space:]]*$/\1/')"
ROOT_OLD="$(echo "$OPTS_VALUE" | grep -oE 'root=[^ ]+')"

say "will change: HOOKS (+plymouth), the linux preset (+fallback), refind.conf (+splash, +no-splash sub-entry)"
say "current HOOKS: $HOOKS_OLD"
say "current Arch options: $OPTS_VALUE"

# ---- 1. snapshot ---------------------------------------------------------------
say "1/9 timeshift snapshot (this can take a minute)"
timeshift --create --comments "before mochi splash" --scripted || die "snapshot failed; nothing was changed"

# ---- 2. plymouth ---------------------------------------------------------------
say "2/9 plymouth"
if pacman -Q plymouth >/dev/null 2>&1; then
    say "    already installed"
else
    pacman -S --needed --noconfirm plymouth || die "installing plymouth failed; nothing else was changed"
fi

# ---- 3. backups ----------------------------------------------------------------
say "3/9 backups -> $BK"
install -d -m 700 "$BK"
cp -p "$MKCONF" "$BK/mkinitcpio.conf"
cp -p "$PRESET" "$BK/linux.preset"
cp -p "$REFIND_CONF" "$BK/refind.conf"
[ -e "$FALLBACK_IMG" ] || touch "$BK/.fallback-created-by-mochi"
PREV_THEME="$(plymouth-set-default-theme 2>/dev/null || true)"
echo "$PREV_THEME" > "$BK/previous-theme"

restore() {
    cp -p "$BK/mkinitcpio.conf" "$MKCONF"
    cp -p "$BK/linux.preset" "$PRESET"
    cp -p "$BK/refind.conf" "$REFIND_CONF"
}
fail() {
    printf '\033[1;31m[mochi] %s\033[0m\n' "$*" >&2
    say "putting the backups back and rebuilding the initramfs…"
    restore
    if [ -e "$BK/.fallback-created-by-mochi" ]; then rm -f "$FALLBACK_IMG"; fi
    if mkinitcpio -P && [ -s "$IMG" ]; then
        say "restored: $MKCONF, $PRESET and refind.conf are as before, initramfs rebuilt"
        rm -rf "$BK"
    else
        printf '\033[1;31m[mochi] the rebuild after restoring failed too. Backups stay in %s.\n' "$BK" >&2
        printf 'Boot via rEFInd still works with the old files; or restore the Timeshift snapshot "before mochi splash".\033[0m\n' >&2
    fi
    exit 1
}

# ---- 4. theme ------------------------------------------------------------------
say "4/9 theme -> $THEME_DST"
install -d -m 755 "$THEME_DST"
for f in mochi.plymouth mochi.script background.png mochi.png dot.png; do
    install -m 644 "$THEME_SRC/$f" "$THEME_DST/$f"
done
plymouth-set-default-theme mochi || fail "plymouth-set-default-theme mochi failed"

# ---- 5. hook -------------------------------------------------------------------
say "5/9 plymouth hook"
if echo "$HOOKS_OLD" | grep -qE '[( ]systemd[ )]'; then
    sed -i -E '/^HOOKS=/ s/([( ])systemd([ )])/\1systemd plymouth\2/' "$MKCONF"
else
    sed -i -E '/^HOOKS=/ s/([( ])udev([ )])/\1udev plymouth\2/' "$MKCONF"
fi
HOOKS_NEW="$(grep '^HOOKS=' "$MKCONF")"
# the only difference may be the one inserted word
[ "$(echo "$HOOKS_NEW" | sed 's/ plymouth//')" = "$HOOKS_OLD" ] || fail "unexpected HOOKS change: $HOOKS_NEW"
[ "$(echo "$HOOKS_NEW" | grep -ow plymouth | wc -l)" -eq 1 ] || fail "plymouth hook not added exactly once"
grep -q '^MODULES=' "$MKCONF" && [ "$(grep '^MODULES=' "$MKCONF")" = "$(grep '^MODULES=' "$BK/mkinitcpio.conf")" ] || fail "MODULES changed?"
say "    $HOOKS_NEW"

# ---- 6. fallback preset ----------------------------------------------------------
say "6/9 fallback initramfs preset"
if grep -qE "^PRESETS=.*fallback" "$PRESET"; then
    say "    already enabled"
else
    sed -i -E "s/^PRESETS=\('default'\)$/PRESETS=('default' 'fallback')/" "$PRESET"
    grep -qE "^PRESETS=\('default' 'fallback'\)$" "$PRESET" || fail "couldn't enable the fallback preset (PRESETS line looks different)"
    grep -q '^fallback_image=' "$PRESET" || printf '\n# Mochi splash: fallback image for the "boot without splash" entry\nfallback_image="%s"\nfallback_options="-S autodetect"\n' "$FALLBACK_IMG" >> "$PRESET"
fi

# ---- 7. splash in the Arch Linux options -------------------------------------------
say "7/9 add splash to the Arch Linux entry"
if echo "$OPTS_VALUE" | grep -qw splash; then
    say "    already there"
else
    awk '
        /^menuentry "Arch Linux"/ { f = 1 }
        f && !done && /^[[:space:]]*options[[:space:]]+"/ { sub(/"[[:space:]]*$/, " splash\""); done = 1 }
        f && /^}/ { f = 0 }
        { print }
    ' "$BK/refind.conf" > "$REFIND_CONF.mochi-tmp" && mv "$REFIND_CONF.mochi-tmp" "$REFIND_CONF"
fi
NEW_OPTS="$(awk '/^menuentry "Arch Linux"/{f=1} f&&/^[[:space:]]*options[[:space:]]+"/{print; exit} f&&/^}/{exit}' "$REFIND_CONF")"
echo "$NEW_OPTS" | grep -qw splash || fail "splash not in the Arch options: $NEW_OPTS"
echo "$NEW_OPTS" | grep -qF "$ROOT_OLD" || fail "root= changed: $NEW_OPTS"
say "   $NEW_OPTS"

# ---- 8. build + verify ---------------------------------------------------------
say "8/9 mkinitcpio -P (takes a moment)"
mkinitcpio -P || fail "mkinitcpio -P failed"
[ -s "$IMG" ] || fail "$IMG missing or empty"
[ -s "$FALLBACK_IMG" ] || fail "$FALLBACK_IMG missing or empty"
say "    ok: $(du -h "$IMG" | cut -f1) $IMG, $(du -h "$FALLBACK_IMG" | cut -f1) $FALLBACK_IMG"

# ---- 9. no-splash sub-entry --------------------------------------------------------
say "9/9 rEFInd sub-entry \"boot without splash (fallback initramfs)\""
if ! grep -q 'boot without splash (fallback initramfs)' "$REFIND_CONF"; then
    awk -v opts="$OPTS_VALUE" -v img="${FALLBACK_IMG#/boot}" '
        /^menuentry "Arch Linux"/ { f = 1 }
        f && /^}/ {
            print "    submenuentry \"boot without splash (fallback initramfs)\" {"
            print "        initrd  /boot" img
            print "        options \"" opts "\""
            print "    }"
            f = 0
        }
        { print }
    ' "$REFIND_CONF" > "$REFIND_CONF.mochi-tmp" && mv "$REFIND_CONF.mochi-tmp" "$REFIND_CONF"
fi
grep -q 'boot without splash (fallback initramfs)' "$REFIND_CONF" || fail "couldn't add the sub-entry"
grep -q '^timeout 30' "$REFIND_CONF" && grep -q '^default_selection "Windows"' "$REFIND_CONF" \
    || say "    note: refind.conf timeout/default lines look different from the Mochi ones (left as they were)"

echo
say "done. reboot to see it."
say "undo:  sudo bash $REPO/scripts/mochi-splash-undo.sh   (backups: $BK)"
say "if Linux ever doesn't come up: in rEFInd select Arch Linux, press F2 (or Insert) and pick"
say "    \"boot without splash (fallback initramfs)\". GRUB is still there too (F8 / Esc at power-on)."
say "note: re-running mochi-root.sh keeps this refind.conf (it skips the swap while the splash is installed)."
