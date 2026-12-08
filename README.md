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
stow --no-folding -t ~ mochi-os          # Mochi OS helpers (~/.local/bin/mochi-*, user services)
systemctl --user daemon-reload && systemctl --user enable --now mochi-crown.service mochi-life.timer mochi-guard.service mochi-radar-watch.timer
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

### Mochi OS, batch 1

Helpers live in the stow package `home/mochi-os` (`~/.local/bin/mochi-life`, `mochi-crown`, `mochi-xray` and their user units). Each feature has a switch in `~/.config/mochi/config.json`. Nothing is sent anywhere except the monthly country database download.

- **Mochi grows up** (`life.enable`, `life.birthday`): mochi's age is the days since this system was installed (first line of `pacman.log`). It grows a little at day 30, 100 and 365 and earns hats from real milestones: beanie (100 days), headphones (1000 commits under `~/dotfiles` and `~/Projects`), sleepy cap (first all-nighter, 90+ active minutes between 2 and 5 am), graduate cap (1 year) and a party hat on your birthday (set `life.birthday` to `"MM-DD"`; empty by default). Pick what it wears on the dashboard home tab (**calendar | mochi** switch), next to the memory book (one line per notable day, counters only). `mochi-life.timer` checks at login and every 30 minutes.
- **Sudo crown** (`sudoCrown`): while anything started from one of your windows runs as root (sudo, pkexec, su, doas) or a polkit password prompt is open, the mascot wears a gold crown, says "admin power is on", that window gets a gold border and title bar, and its taskbar icon a small crown. Clears within a second. `mochi-crown.service` reads `/proc` once a second (no root, never blocks anything).
- **X-ray** (`xray`): hold **Super+Alt+X** (Super+X is end-4's text editor) to see the active workspace's windows as dashed outlines with their process trees and memory, and dotted wires to where they are connected: site name, country and protocol. Peach cards with a dashed wire are unexpected: no name, an unusual port, or a destination that app has never used before (each app's first X-ray learns quietly; the list is `~/.local/state/mochi/xray-seen.json`). Release and it's gone; `mochi-xray` only runs while it's open. `qs ipc -c ii call mochiXray toggle` for testing.

### Mochi OS, batch 2

Defensive and learning tools. Each has a switch in `config.json` and a page in one Mochi panel (dashboard home tools row,
launcher search, or `qs ipc -c ii call mochiOs open radar|sense|trap|bubble|glass|taste|dojo`). Trap and sixth sense need
the small root helper: `sudo bash ~/dotfiles/scripts/mochi-os-root.sh` (undo: `mochi-os-root-undo.sh`; add
`--open-trap-port` to let other devices reach the fake door through ufw).

- **Trap mochi** (`trap`): three bait files (`~/Documents/passwords.txt`, `~/wallet-backup.dat`, `~/.aws/credentials.bak`)
  and a fake door on port 2222. Anything that opens a bait or knocks gets an alert: freeze it, let it go, see it in x-ray.
- **Sixth sense** (`sixthSense`): learns for 14 days which programs open your keys, browser passwords and `.env` files,
  where apps connect and what they start. After that a newcomer opening a secret is held until you answer (30 s → denied).
- **Bubbles** (`bubble`): right-click an app in the launcher or taskbar to run it sealed off (own home, no network, no
  other apps) and poke holes on purpose. **Glass pipe** (`glassPipe`): see what a bubbled app sends, decrypted inside its bubble only.
- **Wi-Fi radar** (`radar`): who's on your network, only on networks you mark as yours.
- **Hoodie mode** (`hoodie`, **Super+Shift+H**): a lab workspace with security tools in a podman box whose only way out is Tor
  (kill switch). For your own systems, practice labs and CTFs.
- **Tasting room** (`tastingRoom`): drop a Linux script or program on the desktop mascot (or Dolphin → "Taste this file") to
  run it in a throwaway offline VM and get a plain-language replay. A guide, not a guarantee.
- **Dojo** (`dojo`): a match of five harmless imitation attacks against your own defences, with a scorecard and fixes.

### Mochi OS, batch 3: the link between laptops

Two laptops running this setup, **on the same Wi-Fi only for now** (no internet relay, no accounts). The link is
a user service, `mochi-linkd` (port 47800). Switches in `config.json`: `link`, `visits`, `portal`, `liveWindow`,
`borrowGpu`; the dashboard's friends tab also has a runtime "link on / off". One-time setup:

```bash
bash ~/dotfiles/scripts/mochi-os-venv.sh                 # spake2 + zeroconf in ~/.local/share/mochi/venv
systemctl --user enable --now mochi-linkd.service
sudo bash ~/dotfiles/scripts/mochi-os-root.sh            # step 5 opens 47800/tcp to local networks only
```

Until the root step has run, your friends can't reach you (you can still reach them); the friends tab says so.

**Add a friend** (once): both open the dashboard (Super+H) → friends. One presses "show my code", the other presses
"pair" next to "a mochi laptop nearby" and types the code (it works once, for 3 minutes). Or `mochi-link add` /
`mochi-link join <nearby> <code>`. Strangers on the Wi-Fi only ever show as "a mochi laptop nearby"; the advert
carries a key hash and a port, never a name.

**Permissions**, per friend and per thing: *ask every time* (the default: a card asks you; nobody answering means
no), *always*, or *never*.

- **visits**: their mochi walks onto your desktop (wave, play together, nap side by side, a doodle note). It is
  only a drawing: it learns nothing about your screen, windows or files. Send it home any time; 10 minutes max.
- **receive files**: the portal (#13). Saved to `~/Downloads/Mochi/` (name cleaned, never overwrites, never
  executable, never opened for you), 2 GB per transfer, checksum checked.
- **receive live windows** (#22): one app window from their laptop, opened inside a bubble here (no files, no
  network). They run the app; you click and type in it. Either side can cut the tether.
- **lend my gpu** (#24): *never* by default, *ask every time* at most. Their job runs in a podman box on your
  NVIDIA card: no network, a scratch folder, nothing from your home, 8 GB RAM, 2 hours. You see it and can stop it.
  Turning it on the first time builds the job image (`~/.local/lib/mochi/gpu`, CUDA + Python).

Using it:

- **Visit**: friends tab → "visit". Your mochi leaves a dashed outline with its chips (wave, play, nap, leave a
  doodle note, come home).
- **Send files**: drag them to the left or right screen edge (a portal opens while a friend is online), Dolphin →
  "Send to a friend", or `mochi-send <file...> --to <friend>`.
- **Throw a live window**: `mochi-throw [--to <friend>] <app>`, the friends tab field, or **Super+Alt+T** on a
  window (it offers to reopen that app as throwable: an app has to be started on the link to be thrown). Fine for
  normal apps; games and video lag.
- **Borrow a GPU**: `mochi run --on <friend> [--image <name>] <command>` in a project folder. It sends the folder
  (respecting `.gitignore`, up to 1 GB), streams the output, and puts what the job writes to `out/` in `./out/`.

Testing with one laptop: `systemctl --user start mochi-linkd-test` runs a pretend "test friend" on 127.0.0.1:47801
with its own key; talk to it with `mochi-link --test ...`.

## Credits

- [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) (GPL-3.0)
- [Fredoka](https://github.com/hafontia/Fredoka-One) font (SIL OFL 1.1)
- X-ray country lookup: [IP to Country Lite by DB-IP](https://db-ip.com) (CC BY 4.0), downloaded to `~/.local/share/mochi/geo/` and refreshed monthly

## License

GPL-3.0
