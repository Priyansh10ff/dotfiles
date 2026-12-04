#!/usr/bin/env bash
# Mochi cleanup: frees disk space and removes the KDE Plasma desktop, keeping
# everything Hyprland, end-4, Mochi, SDDM, Dolphin and Windows boot need.
#
#   sudo bash ~/dotfiles/scripts/mochi-cleanup.sh
#
# Order: Timeshift snapshot -> plan with sizes -> one y/N -> package list saved ->
# KDE removal -> orphans -> caches -> old home folders -> old snapshots -> df before/after.
# Undo the package part with: sudo bash ~/dotfiles/scripts/mochi-cleanup-undo.sh
# Deleted home folders and caches can't come back (Timeshift doesn't cover /home).
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "run me with sudo: sudo bash $0" >&2
    exit 1
fi

USER_NAME="${SUDO_USER:-priyansh}"
[ "$USER_NAME" = "root" ] && USER_NAME=priyansh
USER_HOME="$(getent passwd "$USER_NAME" | cut -d: -f6)"
[ -d "$USER_HOME" ] || { echo "can't find home for $USER_NAME" >&2; exit 1; }
REPO="$USER_HOME/dotfiles"
DATE="$(date +%F)"
BACKUP_DIR="$USER_HOME/.local/share/mochi/backup"
PKG_LIST="$BACKUP_DIR/removed-packages-$DATE.txt"

say()  { printf '\033[1m[mochi-cleanup]\033[0m %s\n' "$*"; }
as_user() { sudo -u "$USER_NAME" -H -- "$@"; }

# ---------------------------------------------------------------------------
# Lists (checked with a dry run on 2026-12-04, see MOCHI-PROGRESS.md "V3 Task 1")
# ---------------------------------------------------------------------------

# Plasma pieces to remove. pacman -Rns also takes their now-unneeded dependencies.
# plasma-workspace, kwin, libplasma etc. stay: xdg-desktop-portal-kde (Dolphin-style
# file picker), plasma-nm and bluedevil (end-4's network/bluetooth settings) need them.
KDE_TARGETS=(
    discover drkonqi flatpak-kcm kate kdeplasma-addons kinfocenter kmenuedit konsole
    krdp kscreen ksshaskpass kup kwallet-pam kwrited oxygen oxygen-cursors oxygen-sounds
    plasma-browser-integration plasma-desktop plasma-disks plasma-firewall plasma-keyboard
    plasma-login-manager plasma-meta plasma-pa plasma-thunderbolt plasma-vault
    plasma-welcome plasma5support powerdevil print-manager spectacle
)

# Never removed. Installed ones are marked "explicitly installed" first, so neither
# -Rns nor the orphan step can take them as a side effect.
KEEP=(
    sddm dolphin kio kio-extras kio-fuse ark kimageformats
    kvantum qt5ct qt6ct breeze breeze-icons breeze-plus breeze-cursors darkly-bin
    plasma-integration kde-gtk-config xsettingsd
    xdg-desktop-portal xdg-desktop-portal-hyprland xdg-desktop-portal-gtk xdg-desktop-portal-kde
    polkit polkit-kde-agent polkit-qt5 polkit-qt6 gnome-keyring networkmanager bluez
    pipewire power-profiles-daemon asusctl
    bluedevil plasma-nm systemsettings kde-cli-tools plasma-systemmonitor
    kirigami kdialog syntax-highlighting layer-shell-qt
    flatpak python-pillow timeshift pacman-contrib
)

# ~/.cache entries kept (clipboard history db, shell caches, uv for end-4's python venv)
CACHE_KEEP=(quickshell mochi cliphist uv)

# Old home folders and clones. Checked: nothing in ~/.config, ~/.local, Hyprland or
# end-4's env points at them. dots-hyprland is the same commit as ~/dotfiles/shell.
HOME_DIRS=(
    "$USER_HOME/config-backup-before-caelestia"
    "$USER_HOME/pre-end4-backup"
    "$USER_HOME/ii-original-dots-backup"
    "$USER_HOME/dots-hyprland"
    "$USER_HOME/grub2-themes"
    "$USER_HOME/.local/state/caelestia"
)

# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------
is_installed() { pacman -Qq "$1" >/dev/null 2>&1; }
in_keep() { local p; for p in "${KEEP[@]}"; do [ "$p" = "$1" ] && return 0; done; return 1; }
pkg_size_mib() { # sum of installed sizes of the packages given on stdin
    xargs -r pacman -Qi 2>/dev/null | awk -F': ' '/^Installed Size/{split($2,a," "); v=a[1]; u=a[2];
        if(u=="KiB")v/=1024; else if(u=="GiB")v*=1024; else if(u=="B")v/=1048576; s+=v}
        END{printf "%.0f MiB", s}'
}
dir_size() { if [ -e "$1" ]; then { du -sh "$1" 2>/dev/null || true; } | cut -f1; else echo "0"; fi; }
snapshot_names() { timeshift --list 2>/dev/null | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}-[0-9]{2}-[0-9]{2}' | sort -u; }
avail_kib() { df --output=avail / | tail -1 | tr -d ' '; }

DF_BEFORE="$(df -h / | tail -1)"
AVAIL_BEFORE="$(avail_kib)"

# ---------------------------------------------------------------------------
# 1. Timeshift snapshot first
# ---------------------------------------------------------------------------
say "1/9 Timeshift snapshot \"before mochi cleanup\""
command -v timeshift >/dev/null || { echo "timeshift is not installed, aborting" >&2; exit 1; }
SNAPS_BEFORE="$(snapshot_names)"
if ! timeshift --create --comments "before mochi cleanup" --tags O; then
    echo "Timeshift snapshot failed, nothing was changed. Aborting." >&2
    exit 1
fi
SNAPS_AFTER="$(snapshot_names)"
NEW_SNAP="$(comm -13 <(echo "$SNAPS_BEFORE") <(echo "$SNAPS_AFTER") | head -1)"
OLD_SNAPS="$(echo "$SNAPS_AFTER" | grep -vx "${NEW_SNAP:-none}" || true)"
say "new snapshot: ${NEW_SNAP:-(could not tell which one; old snapshots will NOT be deleted)}"

# ---------------------------------------------------------------------------
# 2. Plan with sizes, one confirmation
# ---------------------------------------------------------------------------
say "2/9 plan"

# Protect KEEP from -Rns side effects, then compute the real removal list
KEEP_INSTALLED=()
for p in "${KEEP[@]}"; do is_installed "$p" && KEEP_INSTALLED+=("$p"); done

TARGETS=()
for p in "${KDE_TARGETS[@]}"; do is_installed "$p" && TARGETS+=("$p"); done

ORPHANS_NOW="$(pacman -Qtdq 2>/dev/null || true)"

echo
echo "  what                                   size        where"
echo "  -------------------------------------  ----------  ---------------------------------------"
printf "  %-37s  %-10s  %s\n" "KDE Plasma (${#TARGETS[@]} packages + their deps)" \
    "$(printf '%s\n' "${TARGETS[@]}" | pkg_size_mib)" "pacman -Rns (list saved for undo first)"
printf "  %-37s  %-10s  %s\n" "orphans now ($(echo "$ORPHANS_NOW" | grep -c . || true))" \
    "$(echo "$ORPHANS_NOW" | pkg_size_mib)" "pacman -Qtdq (+ any left after KDE), KEEP filtered"
printf "  %-37s  %-10s  %s\n" "pacman package cache" "$(dir_size /var/cache/pacman/pkg)" "paccache -rk1, paccache -ruk0 (keeps 1 version)"
printf "  %-37s  %-10s  %s\n" "paru / yay build caches" "$(du -shc "$USER_HOME/.cache/paru" "$USER_HOME/.cache/yay" 2>/dev/null | tail -1 | cut -f1)" "~/.cache/paru ~/.cache/yay"
printf "  %-37s  %-10s  %s\n" "systemd journal" "$(journalctl --disk-usage 2>/dev/null | grep -oE '[0-9.]+[KMGT]' | head -1)" "vacuum to 200M"
printf "  %-37s  %-10s  %s\n" "unused flatpak runtimes" "?" "flatpak uninstall --unused"
printf "  %-37s  %-10s  %s\n" "coredumps" "$(dir_size /var/lib/systemd/coredump)" "/var/lib/systemd/coredump"
printf "  %-37s  %-10s  %s\n" "other user caches" "?" "~/.cache/* except: ${CACHE_KEEP[*]}"
for d in "${HOME_DIRS[@]}"; do
    [ -e "$d" ] && printf "  %-37s  %-10s  %s\n" "old folder (CAN'T BE UNDONE)" "$(dir_size "$d")" "${d/#$USER_HOME/\~}"
done
if [ -n "$NEW_SNAP" ]; then
    for s in $OLD_SNAPS; do
        printf "  %-37s  %-10s  %s\n" "old Timeshift snapshot" "shared" "$s"
    done
    printf "  %-37s  %-10s  %s\n" "kept snapshot" "" "$NEW_SNAP (before mochi cleanup)"
fi
echo
echo "  Kept no matter what: ${KEEP[*]}"
echo "  The Hyprland session and the Mochi SDDM theme stay; its \"kde plasma\" button is hidden."
echo "  Deleted home folders and caches can't be restored (Timeshift doesn't cover /home)."
echo
read -r -p "Go ahead? [y/N] " answer
if [[ ! "$answer" =~ ^([yY]|[yY][eE][sS])$ ]]; then
    say "nothing changed (the new Timeshift snapshot stays; delete it with: sudo timeshift --delete)"
    exit 0
fi

# ---------------------------------------------------------------------------
# 3. Save the package list (reinstall with: pacman -S --needed - < file)
# ---------------------------------------------------------------------------
say "3/9 saving the removal list"
if [ ${#KEEP_INSTALLED[@]} -gt 0 ]; then
    pacman -D --asexplicit "${KEEP_INSTALLED[@]}" >/dev/null
fi
REMOVE_LIST=""
if [ ${#TARGETS[@]} -gt 0 ]; then
    REMOVE_LIST="$(pacman -Rs --print --print-format '%n' "${TARGETS[@]}")" # -n can't be combined with --print
fi
for p in $REMOVE_LIST; do
    if in_keep "$p"; then
        echo "refusing: the removal would take $p (in KEEP). Nothing removed." >&2
        exit 1
    fi
done
install -d -o "$USER_NAME" -g "$USER_NAME" "$BACKUP_DIR"
printf '%s\n' $REMOVE_LIST > "$PKG_LIST"
chown "$USER_NAME:$USER_NAME" "$PKG_LIST"
say "saved $(grep -c . "$PKG_LIST" || true) package names to $PKG_LIST"

# ---------------------------------------------------------------------------
# 4. Remove KDE
# ---------------------------------------------------------------------------
say "4/9 removing KDE Plasma"
if [ ${#TARGETS[@]} -gt 0 ]; then
    pacman -Rns --noconfirm "${TARGETS[@]}"
else
    say "nothing to remove"
fi

# Hide the "kde plasma" button in the installed Mochi SDDM theme (plasma-desktop is gone,
# so that session would start an empty desktop). mochi-root.sh applies the same rule.
if ! is_installed plasma-desktop && [ -f /usr/share/sddm/themes/mochi/theme.conf ]; then
    # refresh the installed theme from the repo first (single session button fills the row)
    if [ -f "$REPO/system/sddm/mochi/Main.qml" ]; then
        cp -r "$REPO/system/sddm/mochi/." /usr/share/sddm/themes/mochi/
        chown -R root:root /usr/share/sddm/themes/mochi
        find /usr/share/sddm/themes/mochi -type d -exec chmod 755 {} +
        find /usr/share/sddm/themes/mochi -type f -exec chmod 644 {} +
    fi
    sed -i 's/^secondarySession=.*/secondarySession=none/' /usr/share/sddm/themes/mochi/theme.conf
    say "SDDM theme: plasma button hidden (hyprland stays the default session)"
fi

# ---------------------------------------------------------------------------
# 5. Orphans (re-checked now, KEEP filtered out)
# ---------------------------------------------------------------------------
say "5/9 orphans"
ORPHANS=()
for p in $(pacman -Qtdq 2>/dev/null || true); do
    in_keep "$p" && { say "keeping orphan $p (in KEEP)"; continue; }
    ORPHANS+=("$p")
done
if [ ${#ORPHANS[@]} -gt 0 ]; then
    printf '%s\n' "${ORPHANS[@]}" >> "$PKG_LIST"
    pacman -Rns --noconfirm "${ORPHANS[@]}"
else
    say "no orphans"
fi

# ---------------------------------------------------------------------------
# 6. Caches
# ---------------------------------------------------------------------------
say "6/9 caches"
if command -v paccache >/dev/null; then
    paccache -rk1
    paccache -ruk0
else
    say "paccache missing (pacman-contrib), skipping the package cache"
fi
as_user rm -rf -- "$USER_HOME/.cache/paru" "$USER_HOME/.cache/yay"
journalctl --vacuum-size=200M
if command -v flatpak >/dev/null; then
    flatpak uninstall --system --unused -y --noninteractive || true
    as_user flatpak uninstall --user --unused -y --noninteractive || true
fi
find /var/lib/systemd/coredump -mindepth 1 -maxdepth 1 -type f -delete 2>/dev/null || true
if [ -d "$USER_HOME/.cache" ]; then
    keep_args=()
    for k in "${CACHE_KEEP[@]}"; do keep_args+=(! -name "$k"); done
    as_user find "$USER_HOME/.cache" -mindepth 1 -maxdepth 1 "${keep_args[@]}" -exec rm -rf -- {} +
fi

# ---------------------------------------------------------------------------
# 7. Old home folders and clones (as the user, only real folders inside home)
# ---------------------------------------------------------------------------
say "7/9 old folders"
for d in "${HOME_DIRS[@]}"; do
    case "$d" in "$USER_HOME"/?*) ;; *) say "skip $d (outside home)"; continue ;; esac
    if [ -L "$d" ]; then say "skip $d (symlink)"; continue; fi
    if [ -d "$d" ]; then
        as_user rm -rf -- "$d"
        say "removed ${d/#$USER_HOME/\~}"
    fi
done

# ---------------------------------------------------------------------------
# 8. Old Timeshift snapshots (all except the one from step 1)
# ---------------------------------------------------------------------------
say "8/9 old snapshots"
if [ -n "$NEW_SNAP" ]; then
    for s in $OLD_SNAPS; do
        say "deleting snapshot $s"
        timeshift --delete --snapshot "$s" || say "could not delete $s, leaving it"
    done
else
    say "skipped: couldn't identify the new snapshot, so none are deleted"
fi

# ---------------------------------------------------------------------------
# 9. Result
# ---------------------------------------------------------------------------
say "9/9 done"
AVAIL_AFTER="$(avail_kib)"
echo "  before: $DF_BEFORE"
echo "  after:  $(df -h / | tail -1)"
echo "  freed:  $(( (AVAIL_AFTER - AVAIL_BEFORE) / 1024 / 1024 )) GiB"
echo
echo "  The new snapshot (${NEW_SNAP:-before mochi cleanup}) still holds a copy of KDE and the old files,"
echo "  so that space comes back only when it's deleted. After a few days, if everything works:"
echo "      sudo timeshift --delete"
echo "  Package undo: sudo bash $REPO/scripts/mochi-cleanup-undo.sh"
echo "  Reboot now and check that the Mochi login screen and Hyprland still come up."
