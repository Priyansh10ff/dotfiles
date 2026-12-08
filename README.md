<div align="center">

<img src="docs/mochi-logo.svg" alt="Mochi, the desktop pet" width="160">

# Mochi

**A soft, cute Arch Linux desktop with a pet that lives in it.**

Hyprland + end-4's illogical-impulse shell, re-themed as Mochi: dough colours, thick ink outlines, solid shadows,
and a little mochi that reacts to everything your laptop does.

![Arch Linux](https://img.shields.io/badge/Arch_Linux-4a3530?style=flat-square&logo=archlinux&logoColor=fffaf5)
![Hyprland](https://img.shields.io/badge/Hyprland-4a3530?style=flat-square&logo=hyprland&logoColor=fffaf5)
![Quickshell](https://img.shields.io/badge/Quickshell-QML-ffb3a7?style=flat-square&labelColor=4a3530)
![License](https://img.shields.io/badge/license-GPL--3.0-ffe7a3?style=flat-square&labelColor=4a3530)

[Screenshots](#screenshots) · [Features](#features) · [Install](#install) · [Shortcuts](#shortcuts) ·
[Friends](#friends-the-link-between-laptops) · [Configuration](#configuration) · [Layout](#repository-layout)

</div>

---

## Screenshots

<div align="center">

| Desktop | Lock screen |
|:---:|:---:|
| <img src="docs/screenshots/desktop.png" alt="desktop" width="420"> | <img src="docs/screenshots/lock.png" alt="lock screen" width="420"> |
| **Login (SDDM)** | **Boot (rEFInd)** |
| <img src="docs/screenshots/login-sddm.png" alt="login" width="420"> | <img src="docs/screenshots/boot-refind.png" alt="boot menu" width="420"> |

</div>

## Features

### The desktop

- **Dashboard** (Super+H, or hover the tab at the top centre): home, media (vinyl + visualizer), performance (CPU, Intel/NVIDIA GPU, memory, battery, storage), weather, friends.
- **Taskbar**: an auto-hiding pill with an Arch logo launcher. Click the status line for **quick settings** and the clock for the **notification centre**.
- **Launcher** with tabs for apps, clipboard history (pins, image thumbnails) and emoji. Tab switches between them.
- **Desktop widgets**: a clock, the weather, a GitHub contributions card, and a day/night wallpaper that follows sunrise and sunset.
- **The mascot**: its mood follows the laptop. It gets sleepy when idle, "locked in" while the NVIDIA GPU is awake, happy while charging, hungry on low battery, and says "oops" when a command fails in fish.
- **Power menu** (with a "reboot into Windows" tile), an **Alt+Tab** switcher and a **lock screen**.
- **Matching themes** for SDDM, rEFInd, Plymouth, VS Code, GTK/Qt, kitty, the Mochi icons and a Kvantum style.

### Mochi alive

- **Squishy windows** pop in, squish on close and bounce when moved.
- **Workspace flavours** (peach, custard, matcha, blueberry) set the accent colour per workspace.
- **Living mochi** watches the pointer, dances to music, naps when you're idle and hides in fullscreen.
- **Bongo mochi** taps along while you type, with a words-per-minute chip.
- **Dynamic island**: the top tab grows for music, charging, screen recording, downloads and volume.
- **Live weather wallpaper**: sun, rain, drifting clouds, thunder and stars.
- **Camera screenshots** (Super+Shift+S): a flash, a shutter, and a stack of shots you can copy, save, edit or drag out.
- **Lock screen guard** covers its eyes while you type your password.
- **Wake-up**: a sleeping mochi in rEFInd, one eye opening in the splash, a yawn at login and a wave on the desktop.
- **Screensaver**: after 3 minutes idle, doodle pets (mochis, cats, bunnies, frogs, a ghost) play on top of your real windows. Any input scatters them.

### Mochi OS

Defensive and learning tools, all in one Mochi panel (dashboard home, the launcher, or `qs ipc -c ii call mochiOs open <page>`).

| Feature | What it does |
|---|---|
| **Grows up** | Ages from your install date and earns hats from real milestones. Includes a wardrobe and a memory book. |
| **Sudo crown** | A gold crown and gold window border while anything runs as root. |
| **X-ray** (hold Super+Alt+X) | Shows each window's processes, memory and network connections, and flags the unexpected ones. |
| **Trap** | Bait files and a fake door on port 2222. Anything that touches them raises an alert you can freeze. |
| **Sixth sense** | Learns which programs read your secrets, then holds a newcomer until you answer. |
| **Bubbles** | Runs an app sealed off (its own home, no network). You poke holes on purpose. |
| **Glass pipe** | Shows what a bubbled app sends, decrypted only inside its bubble. |
| **Wi-Fi radar** | Lists devices, but only on networks you mark as yours. |
| **Hoodie mode** (Super+Shift+H) | A lab workspace whose only way out is Tor, with a kill switch. Meant for your own systems and CTFs. |
| **Tasting room** | Runs a script in a throwaway offline VM and replays what it did in plain language. |
| **Dojo** | Five harmless imitation attacks against your own defences, with a scorecard. |

### Friends

Two laptops with this setup can pair over the **same Wi-Fi** and then:

- **Visit**: your mochi walks onto their desktop to wave, play, nap or leave a doodle note.
- **Portal**: drag files to a screen edge to send them.
- **Live window**: throw an app so it shows on their screen.
- **Borrow a GPU**: run a job on their NVIDIA card in a sandbox.

See [Friends](#friends-the-link-between-laptops) below for setup and permissions.

## Install

> [!NOTE]
> Built for one ASUS ROG laptop (Intel + NVIDIA hybrid, dual-boot with Windows). It should work elsewhere on Arch, but
> the boot and GPU parts are tuned for this machine (`hosts/rog-arch/`).

**1. Packages**

```bash
sudo pacman -S --needed - < packages/pacman.txt
paru -S --needed - < packages/aur.txt
sudo bash scripts/mochi-os-prep.sh        # extra packages for Mochi OS (only adds, never removes)
```

**2. Dotfiles and shell**

```bash
cd ~/dotfiles/home
stow -t ~ hypr-custom mochi mochi-icons mochi-kvantum
stow --no-folding -t ~ mochi-os
systemctl --user daemon-reload
systemctl --user enable --now mochi-crown.service mochi-life.timer mochi-guard.service mochi-radar-watch.timer
~/dotfiles/scripts/deploy-shell
~/.local/bin/mochi-apply                  # re-run after changing the wallpaper
```

**3. Root steps** (optional). Each script takes a Timeshift snapshot first and has an undo script:

| Script | What it does | Undo |
|---|---|---|
| `scripts/mochi-root.sh` | SDDM and rEFInd themes, the boot-to-Windows tile | `mochi-root-undo.sh` |
| `scripts/mochi-splash.sh` | Plymouth splash. It restores everything by itself if the initramfs check fails. | `mochi-splash-undo.sh` |
| `scripts/mochi-os-root.sh` | The `mochid` helper (trap, sixth sense) and the link port (47800/tcp, local networks only) | `mochi-os-root-undo.sh` |
| `scripts/mochi-cleanup.sh` | Removes KDE Plasma leftovers, old caches and old snapshots. It shows the plan and asks once. | `mochi-cleanup-undo.sh` |

Run them as `sudo bash ~/dotfiles/scripts/<script>`, then reboot for the boot and login themes.

## Shortcuts

| Keys | Action |
|---|---|
| <kbd>Super</kbd> | Launcher |
| <kbd>Super</kbd> + <kbd>H</kbd> | Dashboard |
| <kbd>Super</kbd> + <kbd>V</kbd> / <kbd>.</kbd> | Clipboard / emoji |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>S</kbd> | Camera screenshot |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>X</kbd> (hold) | X-ray |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>T</kbd> | Throw this window's app to a friend |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>H</kbd> | Hoodie mode |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>M</kbd> | Screensaver preview |
| <kbd>Alt</kbd> + <kbd>Tab</kbd>, <kbd>Alt</kbd> + <kbd>F4</kbd>, <kbd>Super</kbd> + <kbd>D</kbd>, <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>T</kbd> | Windows-style: switch, close, desktop, terminal |

## Friends: the link between laptops

> [!IMPORTANT]
> **Local network only.** Laptops on the same Wi-Fi find each other directly. There's no internet relay, no account
> and no server, and nothing leaves your network.

**Setup** (on both laptops):

```bash
bash ~/dotfiles/scripts/mochi-os-venv.sh          # Python deps in ~/.local/share/mochi/venv
systemctl --user enable --now mochi-linkd.service
sudo bash ~/dotfiles/scripts/mochi-os-root.sh     # opens 47800/tcp to local networks
```

**Add a friend** (once): both open Super+H → **friends**. One presses **show my code**; the other presses **pair**
next to "a mochi laptop nearby" and types the 6-digit code. The code works once, for 3 minutes. From a terminal:
`mochi-link add` and `mochi-link join <nearby> <code>`.

Pairing uses SPAKE2. After that, every connection is TLS 1.3 with both keys pinned, and strangers are dropped. The
network advert carries a key hash and a port, never your name.

**Permissions** are set per friend, for each of the four things below:

| Permission | Default | What it allows |
|---|---|---|
| **visits** | ask | Their mochi walks onto your desktop. It's only a drawing and sees nothing of your screen or files. It leaves after 10 minutes at most. |
| **files** | ask | Files land in `~/Downloads/Mochi/`: names are cleaned, nothing is overwritten or made executable, and each file is checksum-checked (2 GB limit). |
| **windows** | ask | One app from their laptop, shown here inside a bubble. Either side can cut it. |
| **gpu** | **never** | Their job runs on your NVIDIA card in podman: no network, no access to your home, 8 GB RAM, 2 hours. You can stop it. "Ask" is the highest setting. |

*Ask* shows a card. If nobody answers, the answer is no. *Always* lets it through without asking, and *never*
refuses it. The friends tab also has a switch that turns the whole link off.

**Using it**

| To | Do |
|---|---|
| Visit | Friends tab → **visit** |
| Send files | Drag them to the left or right screen edge, use Dolphin → *Send to a friend*, or run `mochi-send <files> --to <friend>` |
| Throw an app | `mochi-throw [--to <friend>] <app>`, the friends tab, or <kbd>Super</kbd>+<kbd>Alt</kbd>+<kbd>T</kbd> |
| Borrow a GPU | `mochi run --on <friend> <command>` in a project folder. Results land in `./out/`. |

**Testing on one laptop:** `systemctl --user start mochi-linkd-test` runs a pretend "test friend" on 127.0.0.1:47801.
Talk to it with `mochi-link --test ...`.

## Configuration

Every feature can be switched off in `~/.config/mochi/config.json` (stowed from `home/mochi`). They're all on by
default. Animations pause in fullscreen, while locked and on power-saver.

<details>
<summary>All switches</summary>

| Group | Keys |
|---|---|
| Alive | `squishyWindows`, `flavours`, `livingMochi`, `mochiWatchCursor`, `mochiDance`, `mochiDizzy`, `mochiNaps`, `mochiHideInFullscreen`, `bongo`, `island`, `liveWallpaper`, `cameraScreenshot`, `lockGuard`, `wakeUp` |
| Screensaver | `saver.enable`, `saver.startAfterSec` (180), `saver.tint` (`light` / `medium` / `strong` / `hide`), `saver.count` (`auto` or a number), `saver.clock`, `saver.weatherExtras` |
| Mochi OS | `life` (`enable`, `birthday` as `"MM-DD"`), `sudoCrown`, `xray`, `trap`, `sixthSense`, `bubble`, `glassPipe`, `radar`, `hoodie`, `tastingRoom`, `dojo` |
| Link | `link`, `visits`, `portal`, `liveWindow`, `borrowGpu` |

State lives in `~/.local/state/mochi/`.

</details>

## Repository layout

| Path | What |
|---|---|
| `home/` | GNU Stow packages: `hypr-custom`, `mochi`, `mochi-icons`, `mochi-kvantum`, `mochi-os` |
| `shell/` | end-4 dots-hyprland as a git subtree. Mochi's QML is in `shell/dots/.config/quickshell/ii/modules/mochi/`. |
| `scripts/` | `deploy-shell`, the root/undo scripts, the cleanup scripts, and generators for icons, Kvantum and emoji |
| `system/` | rEFInd, SDDM and Plymouth themes, the `mochid` root helper, zram and reflector configs |
| `hosts/rog-arch/` | rEFInd config and udev GPU rules for this laptop |
| `packages/` | `pacman.txt` and `aur.txt` |
| `docs/` | Design boards (`mochi-kit/`), screenshots and the logo |
| `MOCHI*.md` | Design spec, build briefs and progress log |

## Credits

- [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) (GPL-3.0)
- [Fredoka](https://github.com/hafontia/Fredoka-One) font (SIL OFL 1.1)
- X-ray country lookup: [IP to Country Lite by DB-IP](https://db-ip.com) (CC BY 4.0), downloaded to
  `~/.local/share/mochi/geo/` and refreshed monthly

<div align="center">

---

<img src="docs/mochi-logo.svg" alt="" width="48">

Released under the [GPL-3.0](LICENSE).

</div>
