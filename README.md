# dotfiles

My Arch Linux setup for an ASUS ROG laptop (Intel + NVIDIA hybrid, dual-boot with Windows).
Hyprland with end-4's illogical-impulse shell, re-themed as **Mochi**: cute, minimal, soft dough colours, thick ink outlines, solid shadows.

## Layout

| Path | What |
|---|---|
| `home/` | GNU Stow packages (`hypr-custom`, `mochi`) |
| `shell/` | end-4 dots-hyprland as a git subtree; Mochi QML lives in `shell/dots/.config/quickshell/ii/modules/mochi/` |
| `scripts/deploy-shell` | Syncs the Quickshell config from `shell/` to `~/.config/quickshell/ii` and restarts it |
| `system/` | rEFInd theme generator, zram and reflector configs |
| `hosts/rog-arch/` | rEFInd config and udev GPU rules for this laptop |
| `packages/` | `pacman.txt` (repo packages), `aur.txt` (AUR packages) |
| `docs/mochi-kit/` | Mochi design boards |
| `MOCHI.md` | Mochi design spec and build plan |

## Install

```bash
sudo pacman -S --needed stow jq rsync
cd ~/dotfiles/home && stow -t ~ hypr-custom mochi
~/dotfiles/scripts/deploy-shell
~/.local/bin/mochi-apply
```

Packages: `sudo pacman -S --needed - < packages/pacman.txt` and `paru -S --needed - < packages/aur.txt`.

Re-run `mochi-apply` after changing the wallpaper from end-4's picker.

## Credits

- [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) (GPL-3.0)
- [Fredoka](https://github.com/hafontia/Fredoka-One) font (SIL OFL 1.1)

## License

GPL-3.0
