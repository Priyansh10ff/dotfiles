# dotfiles

My Arch Linux setup for an ASUS ROG laptop (Intel + NVIDIA hybrid, dual-boot with Windows).
Hyprland with end-4's illogical-impulse shell, re-themed as **Mochi**: cute, minimal, soft dough colours, thick ink outlines, solid shadows.

## Layout

| Path | What |
|---|---|
| `home/` | GNU Stow packages (`hypr-custom`, `mochi`, `mochi-icons`, `mochi-kvantum`) |
| `shell/` | end-4 dots-hyprland as a git subtree; Mochi QML lives in `shell/dots/.config/quickshell/ii/modules/mochi/` |
| `scripts/deploy-shell` | Syncs the Quickshell config from `shell/` to `~/.config/quickshell/ii` and restarts it |
| `scripts/mochi-root.sh` | Every root step (SDDM + rEFInd themes, sudoers for boot-to-Windows; removes the old 80% charge limit rule), with a Timeshift snapshot first |
| `scripts/mochi-root-undo.sh` | Reverses `mochi-root.sh` |
| `scripts/mochi-cleanup.sh` | One-off disk cleanup: removes KDE Plasma (keeps what Hyprland/end-4 use), old caches, old setup folders and old Timeshift snapshots; snapshot + plan + one confirmation first |
| `scripts/mochi-cleanup-undo.sh` | Reinstalls the packages `mochi-cleanup.sh` removed |
| `system/` | rEFInd theme generators (`make_refind_theme.py` = void, `make_refind_mochi.py` = Mochi), SDDM Mochi theme, zram and reflector configs |
| `hosts/rog-arch/` | rEFInd config and udev GPU rules for this laptop |
| `packages/` | `pacman.txt` (repo packages), `aur.txt` (AUR packages); shorter after `mochi-cleanup.sh`, re-export with `pacman -Qqen` / `pacman -Qqem` |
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

Root part (login screen, boot menu theme, boot-to-Windows button). It takes a Timeshift snapshot first and only adds files:

```bash
sudo bash ~/dotfiles/scripts/mochi-root.sh   # then reboot
sudo bash ~/dotfiles/scripts/mochi-root-undo.sh   # to undo
```

Optional boot splash (Plymouth "mochi opens one eye"). It snapshots first, backs up `mkinitcpio.conf`, the linux preset and `refind.conf`, adds only the `plymouth` hook and `splash`, checks the rebuilt initramfs and restores everything by itself if anything fails. A "boot without splash (fallback initramfs)" sub-entry is added under Arch Linux in rEFInd (F2):

```bash
sudo bash ~/dotfiles/scripts/mochi-splash.sh        # after mochi-root.sh, then reboot
sudo bash ~/dotfiles/scripts/mochi-splash-undo.sh   # to undo
```

Re-run `mochi-apply` after changing the wallpaper from end-4's picker.

Optional disk cleanup (removes KDE Plasma apps, caches, old setup folders and old Timeshift snapshots; it shows the plan and asks once):

```bash
sudo bash ~/dotfiles/scripts/mochi-cleanup.sh   # then reboot
sudo bash ~/dotfiles/scripts/mochi-cleanup-undo.sh   # reinstalls the removed packages
```

### What Mochi changes

- **Dashboard** (hover the accent tab at the top centre, or Super+H): home, media (vinyl + visualizer), performance (cpu, intel/nvidia gpu, memory, battery, storage), weather
- **Taskbar** (pill, auto-hides, Arch logo launcher), **quick settings** (click the status line), **notification centre** (click the clock), toasts, volume/brightness pop-up
- **Launcher** with tabs: apps (Super), clipboard history with pins and image thumbnails (Super+V), emoji picker (Super+.); Tab switches tabs. Emoji names come from `scripts/make-mochi-emoji.py`
- **Desktop**: clock, weather, a GitHub contributions card (heatmap, streak, hover for counts, click for the profile; cached in `~/.cache/mochi/github.json`), a day/night Mochi wallpaper that follows sunrise and sunset, a mascot whose mood follows the laptop (sleepy, locked in when the NVIDIA GPU is awake, happy while charging, hungry on low battery, oh on a notification, oops when a `paru`/`git`/`make`... command fails in fish)
- **Power menu** (with a "windows" tile that reboots once into Windows), **Alt+Tab** switcher, **lock screen**
- **SDDM** login and **rEFInd** boot themes, **VS Code** "Mochi" theme, GTK/Qt/kitty colours
- **Mochi icons** (K12 folders, GTK + Qt) and a **Kvantum** Qt style (pill buttons, ink outlines); generators in `scripts/make-mochi-icons.py` and `scripts/make-mochi-kvantum.py`
- Windows-style shortcuts stay: Alt+F4, Super+D, Ctrl+Alt+T, Alt+Tab

### Mochi alive

Every piece can be switched off in `~/.config/mochi/config.json` (stowed from `home/mochi`; all on by default). Animations run only while visible and pause in fullscreen, while locked and on power-saver.

- **Squishy windows** (`squishyWindows`): windows pop in with a little overshoot, close with a squish, slide with a bounce
- **Workspace flavours** (`flavours`): peach, custard, matcha, blueberry; the accent follows the workspace
- **Living mochi** (`livingMochi`, `mochiWatchCursor`, `mochiDance`, `mochiDizzy`, `mochiNaps`, `mochiHideInFullscreen`): watches the pointer, dances to music, yawns and naps when idle, sinks in fullscreen
- **Bongo mochi** (`bongo`): taps along while you type, with a wpm chip; the helper only counts key presses (needs the `input` group)
- **Dynamic island** (`island`): the top tab grows for music, charging, screen recording (with a stop button), downloads and volume/brightness
- **Live weather wallpaper** (`liveWallpaper`): sun, rain under an umbrella, drifting clouds, thunder, stars at night. Weather falls back to Open-Meteo when wttr.in is down (`~/.local/bin/mochi-weather`)
- **Camera screenshot** (`cameraScreenshot`): Super+Shift+S gets a camera mochi, a flash and a shutter, and the shots wait in a stack (copy, save, edit, drag out)
- **Lock screen guard** (`lockGuard`): mochi guards the lock screen, covers its eyes while you type and dozes off after 30s
- **Wake-up** (`wakeUp`): sleeping mochi in rEFInd, opening one eye in the splash, yawning at the login, waving hello on the desktop

### Mochi screensaver

After you've been idle for a while, a light cream tint covers the current workspace and a crowd of doodle pets drops in to play **on top of your real windows**: mochis, cats, bunnies, chicks, frogs, a floating ghost and a little orange Claude Code critter. Window tops and doodle clouds at four heights are floors, window sides are walls, the bottom of the screen is the ground. They wander, nap, jump, play fight, chase butterflies, "push" windows, swing on ropes, build towers, fly kites, peek in from the edges and slide down window sides; at night they stargaze and have pillow fights, in the rain they jump in puddles. Any key, click or mouse move makes them scatter, and that input never reaches the app underneath.

- **Preview:** Super+Ctrl+M (Super+Alt+M is end-4's mic mute; a preview ignores idle inhibitors), or `qs ipc -c ii call mochiSaver start` / `stop` / `status`. Esc always closes it.
- **When:** after `saver.startAfterSec` idle (60s in this config; 300 if the key is missing), but always before hypridle's first timeout: if that timeout is at or under the setting, it starts at 60% of it. Uses Quickshell's own idle monitor; hypridle is untouched.
- **Never:** over a fullscreen window, with an idle inhibitor (video, call), while locked, during a screen recording or share, on power-saver. On battery it runs 1 minute, then the normal dim/lock/sleep flow continues. It closes on lock and screen-off.
- **Settings** (`saver` in `~/.config/mochi/config.json`): `enable`, `startAfterSec`, `tint` (`"light"`, `"medium"`, `"strong"`, `"hide"` = windows fully hidden), `count` (`"auto"` = 10-16 by screen size, or a number), `clock` (corner clock pill), `weatherExtras` (night and rain scenes).
- Costs nothing when not running (the layer is unloaded); about 5% of one core while it plays (30 fps cap, Intel GPU).

## Credits

- [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) (GPL-3.0)
- [Fredoka](https://github.com/hafontia/Fredoka-One) font (SIL OFL 1.1)

## License

GPL-3.0
