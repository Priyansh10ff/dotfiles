#!/usr/bin/env bash
# Reverses scripts/mochi-root.sh:  sudo bash ~/dotfiles/scripts/mochi-root-undo.sh
# Packages it installed are left in place (removing packages is never automated here).
# The Timeshift snapshot "before mochi root" is kept; restore it with timeshift if you want a full rollback.
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "run me with sudo: sudo bash $0" >&2
    exit 1
fi
ESP_REFIND="/boot/efi/EFI/refind"
say() { printf '\033[1m[mochi undo]\033[0m %s\n' "$*"; }

# 1. SDDM
if [ -f /etc/sddm.conf.d/50-mochi-theme.conf ]; then
    rm -f /etc/sddm.conf.d/50-mochi-theme.conf
    say "removed /etc/sddm.conf.d/50-mochi-theme.conf (SDDM uses its default theme again)"
fi
if [ -f /etc/sddm.conf.d/.created-by-mochi ]; then
    rm -f /etc/sddm.conf.d/.created-by-mochi
    rmdir /etc/sddm.conf.d 2>/dev/null && say "removed empty /etc/sddm.conf.d" || true
fi
if [ -f /usr/share/sddm/themes/mochi/metadata.desktop ] && grep -q '^Theme-Id=mochi$' /usr/share/sddm/themes/mochi/metadata.desktop; then
    rm -r /usr/share/sddm/themes/mochi
    say "removed /usr/share/sddm/themes/mochi"
fi

# 2. rEFInd: restore the old config first, then drop the theme folder
if [ -f "$ESP_REFIND/refind.conf.before-mochi" ]; then
    cp -p "$ESP_REFIND/refind.conf.before-mochi" "$ESP_REFIND/refind.conf"
    rm -f "$ESP_REFIND/refind.conf.before-mochi"
    say "restored refind.conf from refind.conf.before-mochi (void theme)"
fi
if [ -d "$ESP_REFIND/themes/mochi" ] && ! grep -q 'themes/mochi/' "$ESP_REFIND/refind.conf"; then
    for f in background.png selection_big.png selection_small.png os_arch.png os_windows.png; do
        rm -f "$ESP_REFIND/themes/mochi/$f"
    done
    rmdir "$ESP_REFIND/themes/mochi" 2>/dev/null || true
    say "removed $ESP_REFIND/themes/mochi"
fi

# 3. sudoers
if [ -f /etc/sudoers.d/50-mochi-efibootmgr ]; then
    rm -f /etc/sudoers.d/50-mochi-efibootmgr
    say "removed /etc/sudoers.d/50-mochi-efibootmgr"
fi

# 4. charge limit
if [ -f /etc/udev/rules.d/91-mochi-charge-limit.rules ]; then
    rm -f /etc/udev/rules.d/91-mochi-charge-limit.rules
    [ -w /sys/class/power_supply/BAT0/charge_control_end_threshold ] && echo 100 > /sys/class/power_supply/BAT0/charge_control_end_threshold || true
    say "removed the 80% charge limit rule (back to 100%)"
fi

# 5. Qt style back to end-4's Darkly (kvantum package stays installed)
USER_NAME="${SUDO_USER:-priyansh}"
USER_HOME="$(getent passwd "$USER_NAME" | cut -d: -f6)"
if [ "$(sudo -u "$USER_NAME" kreadconfig6 --file "$USER_HOME/.config/kdeglobals" --group KDE --key widgetStyle)" = "kvantum" ]; then
    sudo -u "$USER_NAME" kwriteconfig6 --file "$USER_HOME/.config/kdeglobals" --group KDE --key widgetStyle Darkly
    say "Qt apps back to the Darkly style"
fi

say "done. Reboot to see the old login and boot screens."
