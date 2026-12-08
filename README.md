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
- **Windows-style**: an all-apps list with a Run box (Super+R), **mochi settings** generated from one schema (Super+I),
  a **task manager** (Ctrl+Shift+Esc), snapping and snap layouts (Super+arrows, Super+Z),
  right-click menus on taskbar tiles, the desktop and the Arch logo, file search in the launcher, an apps manager,
  a display picker (Super+P) and "clear recents" everywhere.
- **Matching themes** for SDDM, rEFInd, Plymouth, VS Code, GTK/Qt, kitty, the Mochi icons and a Kvantum style.
- **Every app as Mochi as it can be**: GTK and Qt apps get Mochi shapes, colours, Fredoka, icons and one cursor; a few apps take a
  per-app theme; the rest keep their own look inside the Mochi frame. New apps are styled the moment they're installed
  (one note says how far). See [App styling](#app-styling).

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
- **Screensaver**: after 1 minute idle, doodle pets (mochis, cats, bunnies, frogs, a ghost) play on top of your real windows. Any input scatters them.
  An alarm-clock mochi stands on the ground with the real time. Every quarter hour it rings, and the pets line up for a
  parade behind a little flag. On the ground they water flowers (the garden keeps growing while the saver runs), kick a
  ball around, have a picnic and blow bubbles. Preview with Super+Ctrl+M, ring it with `qs ipc -c ii call mochiSaver ring`.

### Mochi OS

Defensive and learning tools, all in one Mochi panel (dashboard home, the launcher, or `qs ipc -c ii call mochiOs open <page>`).

| Feature | What it does |
|---|---|
| **Grows up** | Ages from your install date and earns hats from real milestones. Includes a wardrobe and a memory book. |
| **Sudo crown** | A gold crown and gold window border while anything runs as root. |
| **X-ray** (Super+Alt+X, Esc closes) | Shows each window's processes, memory and network connections, and flags the unexpected ones. |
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

### Phone

- **Walk-away lock**: pair your phone over Bluetooth once. When its signal stays weak for a while, the mochi waves bye and the laptop locks. When you come back, the lock screen wakes. Your password always works.
- **Pocket mochi**: a small web page on your phone (same Wi-Fi, no app store). While the laptop is locked it shows the laptop's battery. Links, notes and photos you send to mochi come back when you open the laptop.

### Demos

Four show-and-tell tools on the dashboard's **demos** tab (also in mochi settings > demos). Each is **off until you switch it on**. Each shows a one-line consent note the first time. They run only while open and store nothing.

| Demo | What it shows |
|---|---|
| **The QR that reads you** | Someone scans a QR on your screen. Their phone and your screen both show what one tap tells any website: device, browser, screen, battery, language, timezone and rough location. |
| **The photo tells on you** | Drop a photo, or right-click it in Dolphin and choose "what does this photo reveal?". You see the GPS pin, time, phone, lens and direction. **Clean copy** saves a stripped copy next to the original, which is never changed. |
| **What your phone shouts** | The Wi-Fi names nearby phones keep asking for, which add up to a map of where they've been. It runs only on a network you marked as yours in the radar. Without monitor mode it shows only nearby network and Bluetooth names. |
| **Your traffic on a globe** | Pick an app and see a wire to every server it talks to, labelled with the country. Unexpected ones show in peach, using the same rules as X-ray. |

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
| <kbd>Super</kbd> | Launcher (apps, files, maths) |
| <kbd>Super</kbd> + <kbd>R</kbd> | All apps and the Run box |
| <kbd>Super</kbd> + <kbd>I</kbd> | Mochi settings |
| <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>Esc</kbd> | Task manager |
| <kbd>Super</kbd> + <kbd>←</kbd> <kbd>→</kbd> <kbd>↑</kbd> <kbd>↓</kbd> | Snap halves and quarters, maximize, restore then minimize (tiled windows move in the layout) |
| <kbd>Super</kbd> + <kbd>Z</kbd> | Snap layouts |
| <kbd>Super</kbd> + <kbd>1</kbd>..<kbd>9</kbd> | Workspace n (end-4's default) |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>X</kbd> | Quick admin menu (also: right-click the Arch logo) |
| <kbd>Super</kbd> + <kbd>E</kbd> | Files (Dolphin at home) |
| <kbd>Super</kbd> + <kbd>P</kbd> | Displays: pc screen only, duplicate, extend, second screen only |
| <kbd>Super</kbd> + <kbd>H</kbd> | Dashboard |
| <kbd>Super</kbd> + <kbd>V</kbd> / <kbd>.</kbd> | Clipboard / emoji |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>S</kbd> | Camera screenshot |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>X</kbd> | X-ray (Esc or the same keys close it) |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>T</kbd> | Throw this window's app to a friend |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>H</kbd> | Hoodie mode |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>M</kbd> | Screensaver preview |
| <kbd>Alt</kbd> + <kbd>Tab</kbd>, <kbd>Alt</kbd> + <kbd>F4</kbd>, <kbd>Super</kbd> + <kbd>D</kbd>, <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>T</kbd> | Switch, close, desktop, terminal |

end-4's actions that used these keys moved, none were removed:

| end-4 action | Was | Now |
|---|---|---|
| end-4 settings | <kbd>Super</kbd> + <kbd>I</kbd> | <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>I</kbd> |
| System monitor | <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>Esc</kbd> | <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>Alt</kbd> + <kbd>Esc</kbd> |
| Text recognition (OCR) | <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>X</kbd> | <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>O</kbd> |
| Pin window | <kbd>Super</kbd> + <kbd>P</kbd> | <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>P</kbd> |
| Move focus | <kbd>Super</kbd> + arrows | <kbd>Super</kbd> + <kbd>Alt</kbd> + arrows |
| File manager | <kbd>Super</kbd> + <kbd>E</kbd> | same key, now Dolphin at home |

Mochi's own keys can be changed in mochi settings > windows-style keys (written to `~/.config/mochi/keys.lua`).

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

## Phone and demos

**Pair the phone for walk-away lock.**
1. Pair it in quick settings > Bluetooth.
2. In mochi settings > phone, pick it.
3. Watch the live signal to choose a threshold for your room (default -75 dBm, held for 10 s).

`mochi-walkaway` looks for the phone with a short Bluetooth scan about every 15 s. It stops looking while the session is locked by anything else. It only locks if the phone was near first, so a laptop with no phone around behaves normally.

By default, coming back only wakes the lock screen. **Unlock when I'm back** (`walkAway.autoUnlock`) is a separate switch and is off. It's risky: a copied Bluetooth signal could then unlock the laptop.

**Pair pocket mochi.**
1. In mochi settings > phone, choose **pair a phone** and scan the QR with the phone's camera.
2. The browser warns once that the page is "not private". That's because the link uses mochi's own certificate: tap advanced, then continue.
3. Add the page to your home screen.

`mochi-pocket` serves the page over HTTPS on port 47802, using the link's key, and only while a phone is paired. Nothing from the phone runs or opens:
- links and notes go to the clipboard
- files go to `~/Downloads/Mochi/` with a safe name, and never overwrite anything

Same Wi-Fi only. Away from home would need a relay, which isn't built.

**Demos.** Open them with <kbd>Super</kbd> + <kbd>H</kbd>, then the **demos** tab, or `qs ipc -c ii call mochiDemos open qr|photo|shouts|globe`.
- The QR page listens on a random port in 47810-47899, only while the demo is open. It sets no cookies and keeps no log.
- The phone demo's monitor mode comes from `scripts/mochi-os-root.sh` (step 6). That step adds a root-owned helper and a sudoers line that allows exactly `mochi-monitor listen` and `mochi-monitor cleanup`.
  - The helper adds a separate `mochimon0` interface next to your normal Wi-Fi, prints only the last two bytes of each MAC, and removes the interface when the demo closes or after 5 minutes.
  - If the card refuses, the demo stays passive and says so in `~/.local/state/mochi/demos.log`.
  - Phones never send probe requests on 5 GHz radar (DFS) channels 52-144. On such a network the demo says so and shows the passive lists. It hears phones on 2.4 GHz or on 5 GHz channels 36-48 and 149-165.
- Step 7 opens 47802 and 47810-47899 to local networks only.

## App styling

How far each kind of app can be styled. `mochi-style-apps --list` shows where every installed app lands, and mochi settings > app styling
has a switch per app and "restyle all now". `mochi-apply` runs the same pass.

| App kind | Level | What it gets |
|---|---|---|
| GTK 3 / GTK 4 / libadwaita (Thunar, pwvucontrol, SongRec…) | full | Mochi colours, pill buttons, ink-bordered entries, mint switches, accent selections, ink tooltips, thin scrollbars, Fredoka, Mochi icons |
| Qt 6 (Dolphin, Ark, System Settings…) | full | the Mochi Kvantum style, kdeglobals colours, Fredoka, Mochi icons |
| Qt 5 | full once `kvantum-qt5` is installed | none installed here, so nothing to do |
| Flatpak GTK / Qt (present and future) | full | global `flatpak override --user`: GTK CSS, Kvantum, icons, fonts, cursor; the Kvantum runtime is added when the first Qt Flatpak appears |
| Brave, Chrome, Chromium | themed | a generated Mochi theme extension, loaded through the browser's own flags file |
| Firefox | themed | `userChrome.css` plus the pref that enables it (after its first start makes a profile) |
| Spotify | themed with spicetify | only if spicetify is already installed; it is never installed for you |
| Discord | themed in Vesktop / Vencord | a Mochi CSS theme; the official client is never patched |
| Obsidian | themed | a CSS snippet in every vault |
| kitty, fuzzel, hyprlock | full | Mochi colours from `render.py` |
| Electron (Claude, VS Code), Slint, Java, Wine, games | frame only | hyprbars title bar, ink border, hard shadow, light mode through the portal, native Wayland. VS Code uses the Mochi colour theme from `home/mochi/.vscode` (with vscode-pets at the bottom of the Explorer) |
| Apps run as root (Timeshift) | frame only | root's settings, not yours |

Recipes live in `home/mochi/.local/share/mochi/app-themes/<app>/` (`detect`, `apply`, `revert`, `description`, optional `needs`).
They only write to your own config, are marked so they can be removed, and are safe to run twice. A user `systemd` path unit
(`mochi-style-apps.path`) watches the application folders and costs nothing at rest.

## Configuration

Every feature can be switched off in `~/.config/mochi/config.json` (stowed from `home/mochi`). They're all on by
default, except the four demos and walk-away auto-unlock. Animations pause in fullscreen, while locked and on power-saver (the screensaver still runs).

<details>
<summary>All switches</summary>

| Group | Keys |
|---|---|
| Alive | `squishyWindows`, `flavours`, `livingMochi`, `mochiWatchCursor`, `mochiDance`, `mochiDizzy`, `mochiNaps`, `mochiHideInFullscreen`, `bongo`, `island`, `liveWallpaper`, `cameraScreenshot`, `lockGuard`, `wakeUp` |
| Screensaver | `saver.enable`, `saver.startAfterSec` (60), `saver.tint` (`light` / `medium` / `strong` / `hide`), `saver.count` (`auto` or a number), `saver.clock`, `saver.clockStyle` (`cute` / `pill`), `saver.weatherExtras` |
| Mochi OS | `life` (`enable`, `birthday` as `"MM-DD"`), `sudoCrown`, `xray`, `trap`, `sixthSense`, `bubble`, `glassPipe`, `radar`, `hoodie`, `tastingRoom`, `dojo` |
| Link | `link`, `visits`, `portal`, `liveWindow`, `borrowGpu` |
| Windows-style | `windowsKeys.snap`, `windowsKeys.allApps`, `windowsKeys.taskManager`, `windowsKeys.menus`, `launcher.fileSearch`, `keys.<name>` (combos) |
| Privacy | `privacy.noRecents` (off) |
| App styling | `appStyle.shapes`, `appStyle.fredoka`, `appStyle.auto` (the note for new apps), `appStyle.optOut` (app ids) |
| Phone | `walkAway.enable`, `walkAway.device` (a Bluetooth address), `walkAway.threshold` (-75), `walkAway.timeout` (10), `walkAway.autoUnlock` (off), `pocket.enable` |
| Demos (all off) | `demos.qr`, `demos.photo`, `demos.shouts`, `demos.globe` |

Mochi settings (Super+I) shows all of these, generated from
`shell/dots/.config/quickshell/ii/modules/mochi/settings/settings-schema.json`. `mochi-config get/set/unset` does the same from a terminal.

State lives in `~/.local/state/mochi/`.

</details>

## Repository layout

| Path | What |
|---|---|
| `home/` | GNU Stow packages: `hypr-custom`, `mochi`, `mochi-icons`, `mochi-kvantum`, `mochi-os` |
| `shell/` | end-4 dots-hyprland as a git subtree. Mochi's QML is in `shell/dots/.config/quickshell/ii/modules/mochi/`. |
| `scripts/` | `deploy-shell`, the root/undo scripts, the cleanup scripts, and generators for icons, Kvantum and emoji |
| `system/` | rEFInd, SDDM and Plymouth themes, the `mochid` and `mochi-monitor` root helpers, zram and reflector configs |
| `hosts/rog-arch/` | rEFInd config and udev GPU rules for this laptop |
| `packages/` | `pacman.txt` and `aur.txt` |
| `docs/` | Screenshots and the logo |

## Credits

- [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) (GPL-3.0)
- [Fredoka](https://github.com/hafontia/Fredoka-One) font (SIL OFL 1.1)
- X-ray country lookup: [IP to Country Lite by DB-IP](https://db-ip.com) (CC BY 4.0), downloaded to
  `~/.local/share/mochi/geo/` and refreshed monthly
- Globe and photo map: [Natural Earth](https://www.naturalearthdata.com) 1:110m countries (public domain), simplified in
  `home/mochi/.local/share/mochi/geo-data/world.json`

<div align="center">

---

<img src="docs/mochi-logo.svg" alt="" width="48">

Released under the [GPL-3.0](LICENSE).

</div>
