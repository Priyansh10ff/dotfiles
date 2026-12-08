#!/usr/bin/env bash
# Mochi OS prep: installs the system packages the Mochi OS features need.
# It only ADDS packages. It removes nothing and changes no settings.
#   sudo bash ~/dotfiles/scripts/mochi-os-prep.sh
#   sudo bash ~/dotfiles/scripts/mochi-os-prep.sh --no-snapshot   (skip the Timeshift snapshot)
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then echo "run with sudo"; exit 1; fi

if [ "${1:-}" != "--no-snapshot" ]; then
    if command -v timeshift >/dev/null; then
        echo "== taking a Timeshift snapshot first =="
        timeshift --create --comments "before mochi os prep" || { echo "snapshot failed, stopping (use --no-snapshot to skip)"; exit 1; }
    else
        echo "timeshift not found, continuing without a snapshot"
    fi
fi

# batch 1: laptop only        batch 2: security set                              batch 3: link between laptops
PKGS=(jq socat python hwdata  bubblewrap mitmproxy nmap podman passt qemu-base   waypipe avahi nvidia-container-toolkit)

ok=(); failed=()
for p in "${PKGS[@]}"; do
    if pacman -Qi "$p" >/dev/null 2>&1; then ok+=("$p (already installed)"); continue; fi
    if pacman -S --needed --noconfirm "$p"; then ok+=("$p"); else failed+=("$p"); fi
done

echo
echo "== installed or already present =="; printf '  %s\n' "${ok[@]}"
if [ ${#failed[@]} -gt 0 ]; then
    echo "== could not install (tell Claude Code, it will work around or find the right name) =="; printf '  %s\n' "${failed[@]}"
fi
echo
df -h / | tail -1
echo "done. nothing else was changed."
