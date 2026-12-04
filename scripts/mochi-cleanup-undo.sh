#!/usr/bin/env bash
# Reverses the package part of scripts/mochi-cleanup.sh:
#   sudo bash ~/dotfiles/scripts/mochi-cleanup-undo.sh [removed-packages-YYYY-MM-DD.txt]
# Reinstalls every package the cleanup removed (KDE Plasma and the orphans), from the
# list it saved, and shows the "kde plasma" button in the Mochi SDDM theme again.
# Deleted home folders and caches can't come back. For anything else (system files,
# old state), roll back with Timeshift:  sudo timeshift --restore
# (pick the "before mochi cleanup" snapshot).
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "run me with sudo: sudo bash $0" >&2
    exit 1
fi
USER_NAME="${SUDO_USER:-priyansh}"
[ "$USER_NAME" = "root" ] && USER_NAME=priyansh
USER_HOME="$(getent passwd "$USER_NAME" | cut -d: -f6)"
say() { printf '\033[1m[mochi-cleanup undo]\033[0m %s\n' "$*"; }

LIST="${1:-}"
if [ -z "$LIST" ]; then
    LIST="$(ls -1 "$USER_HOME"/.local/share/mochi/backup/removed-packages-*.txt 2>/dev/null | sort | tail -1 || true)"
fi
[ -n "$LIST" ] && [ -f "$LIST" ] || { echo "no removed-packages list found (pass its path)" >&2; exit 1; }

REPO_PKGS=(); AUR_PKGS=()
while read -r p; do
    [ -z "$p" ] && continue
    if pacman -Si "$p" >/dev/null 2>&1; then REPO_PKGS+=("$p"); else AUR_PKGS+=("$p"); fi
done < <(sort -u "$LIST")

say "reinstalling ${#REPO_PKGS[@]} packages from $LIST (downloads them; no system upgrade)"
if [ ${#REPO_PKGS[@]} -gt 0 ]; then
    pacman -S --needed --noconfirm "${REPO_PKGS[@]}"
fi
if [ ${#AUR_PKGS[@]} -gt 0 ]; then
    say "not in the repos (AUR or -debug), reinstall them yourself if you want them:"
    echo "    paru -S --needed ${AUR_PKGS[*]}"
fi

THEME_CONF=/usr/share/sddm/themes/mochi/theme.conf
if pacman -Qq plasma-desktop >/dev/null 2>&1 && [ -f "$THEME_CONF" ]; then
    sed -i 's/^secondarySession=.*/secondarySession=Plasma (Wayland)/' "$THEME_CONF"
    say "SDDM theme: \"kde plasma\" button back"
fi

say "done. Deleted home folders and caches can't be restored."
say "For a full rollback: sudo timeshift --restore (snapshot \"before mochi cleanup\"), then reboot."
