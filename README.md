# dotfiles

My Arch Linux setup for an ASUS ROG laptop (Intel + NVIDIA hybrid, dual-boot with Windows).
Hyprland with end-4's illogical-impulse shell, re-themed as **Mochi**: cute, minimal, soft dough colours, thick ink outlines, solid shadows.

## Layout

| Path | What |
|---|---|
| `home/` | GNU Stow packages (`hypr-custom`, `mochi`, `mochi-icons`, `mochi-kvantum`) |
| `shell/` | end-4 dots-hyprland as a git subtree; Mochi QML lives in `shell/dots/.config/quickshell/ii/modules/mochi/` |
| `scripts/deploy-shell` | Syncs the Quickshell config from `shell/` to `~/.config/quickshell/ii` and restarts it |
| `scripts/mochi-root.sh` | Every root step (SDDM + rEFInd themes, sudoers for boot-to-Windows, 80% charge limit), with a Timeshift snapshot first |
| `scripts/mochi-root-undo.sh` | Reverses `mochi-root.sh` |
| `system/` | rEFInd theme generators (`make_refind_theme.py` = void, `make_refind_mochi.py` = Mochi), SDDM Mochi theme, zram and reflector configs |
| `hosts/rog-arch/` | rEFInd config and udev GPU rules for this laptop |
| `packages/` | `pacman.txt` (repo packages), `aur.txt` (AUR packages) |
| `docs/mochi-kit/` | Mochi design boards |
| `MOCHI.md` | Mochi design spec and build plan |

## Screenshots

| Desktop | Lock screen |
|---|---|
| ![desktop](docs/screenshots/desktop.png) | ![lock](docs/screenshots/lock.png) |
| **Login (SDDM)** | **Boot (rEFInd)** |
| ![login](docs/screenshots/login-sddm.png) | ![boot](docs/screenshots/boot-refind.png) |

## Install

```bash
sudo pacman -S --needed stow jq rsync
cd ~/dotfiles/home && stow -t ~ hypr-custom mochi mochi-icons mochi-kvantum
~/dotfiles/scripts/deploy-shell
~/.local/bin/mochi-apply
```

Packages: `sudo pacman -S --needed - < packages/pacman.txt` and `paru -S --needed - < packages/aur.txt`.

Root part (login screen, boot menu theme, boot-to-Windows button, charge limit). It takes a Timeshift snapshot first and only adds files:

```bash
sudo bash ~/dotfiles/scripts/mochi-root.sh   # then reboot
sudo bash ~/dotfiles/scripts/mochi-root-undo.sh   # to undo
```

Re-run `mochi-apply` after changing the wallpaper from end-4's picker.

### What Mochi changes

- **Dashboard** (hover the accent tab at the top centre, or Super+H): home, media (vinyl + visualizer), performance (cpu, intel/nvidia gpu, memory, battery, storage), weather
- **Taskbar** (pill, auto-hides, Arch logo launcher), **quick settings** (click the status line), **notification centre** (click the clock), toasts, volume/brightness pop-up
- **Launcher** with tabs: apps (Super), clipboard history with pins and image thumbnails (Super+V), emoji picker (Super+.); Tab switches tabs. Emoji names come from `scripts/make-mochi-emoji.py`
- **Desktop**: clock, weather, "up next" card (`~/.local/share/mochi/upnext.json`), a mascot whose mood follows the laptop (sleepy, locked in when the NVIDIA GPU is awake, happy while charging, hungry on low battery, oh on a notification, oops when a `paru`/`git`/`make`... command fails in fish)
- **Power menu** (with a "windows" tile that reboots once into Windows), **Alt+Tab** switcher, **lock screen**
- **SDDM** login and **rEFInd** boot themes, **VS Code** "Mochi" theme, GTK/Qt/kitty colours
- **Mochi icons** (K12 folders, GTK + Qt) and a **Kvantum** Qt style (pill buttons, ink outlines); generators in `scripts/make-mochi-icons.py` and `scripts/make-mochi-kvantum.py`
- Windows-style shortcuts stay: Alt+F4, Super+D, Ctrl+Alt+T, Alt+Tab

## Credits

- [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) (GPL-3.0)
- [Fredoka](https://github.com/hafontia/Fredoka-One) font (SIL OFL 1.1)

## License

GPL-3.0
