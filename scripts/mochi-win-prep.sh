#!/usr/bin/env bash
# Mochi Windows-style features prep: adds two small search tools. Removes nothing, changes no settings.
#   sudo bash ~/dotfiles/scripts/mochi-win-prep.sh
set -euo pipefail
if [ "$(id -u)" -ne 0 ]; then echo "run with sudo"; exit 1; fi
ok=(); failed=()
for p in plocate fd; do
    if pacman -Qi "$p" >/dev/null 2>&1; then ok+=("$p (already installed)"); continue; fi
    if pacman -S --needed --noconfirm "$p"; then ok+=("$p"); else failed+=("$p"); fi
done
echo "== installed or already present =="; printf '  %s\n' "${ok[@]}"
[ ${#failed[@]} -gt 0 ] && { echo "== could not install (tell Claude Code) =="; printf '  %s\n' "${failed[@]}"; }
echo "done. nothing else was changed."
