# MOCHI.md: full build brief for Claude Code (v2)

Priyansh wants you to finish the whole Mochi desktop **end to end, on your own, phase after phase, without asking him anything**. Read this whole file first, then the boards in `docs/mochi-kit/` (HTML source; they need a `support.js` that isn't there, so read the markup instead of opening them in a browser).

Everything here was already decided with him in another chat. **Build only what is written here.** Where something truly is not covered, choose the option closest to the boards, write the choice down in `MOCHI-PROGRESS.md`, and keep going.

## Safety rules (highest priority, override everything else)

This is Priyansh's only Linux install, and it dual-boots with Windows. Never do anything that can delete or break the system:

- **Never delete outside your own work.** No `rm -rf` on `~`, `~/.config`, `~/.local`, `/`, `/etc`, `/usr`, `/boot`, `/home` or any folder you didn't create in this task. To replace a file you didn't create, first move it to `~/.local/share/mochi/backup/<date>/` instead of deleting it.
- **No package removal.** Never run `pacman -R*`, `paru -R*`, `yay -R*`, or anything that uninstalls packages. Never run a full system upgrade (`-Syu`). Installing missing packages goes in `mochi-root.sh`, never runs directly.
- **Never touch disks, partitions or boot.** No `dd`, `mkfs`, `fdisk`, `parted`, `wipefs`, `mount`/`umount`, `efibootmgr` writes (other than the documented `-n` in the boot-to-Windows button), `grub-*` or `refind-install`. Don't touch the Windows partition at all. Boot changes only happen through `mochi-root.sh`, and only copy theme files plus edit `refind.conf`.
- **Never break login.** Don't edit `/etc/pam.d`, `/etc/passwd`, `/etc/shadow`, `/etc/fstab`, `/etc/mkinitcpio*`, kernel or bootloader entries, or SDDM's default theme files. A new SDDM theme goes in its own folder, and switching to it is one `sddm.conf.d` drop-in that can be deleted to revert.
- **Git safety.** Never `git reset --hard`, `git clean`, `git checkout -- .`, `git push`, force anything, rewrite history, or delete branches. Never edit end-4's files outside `shell/` and `~/.config/quickshell/ii` (via `deploy-shell`).
- **Don't kill the session.** Never kill Hyprland, SDDM, or the user session, and never reboot or shut down.
- **`mochi-root.sh` safety.** It must start with a Timeshift snapshot, only add files (themes, drop-ins, sudoers for `efibootmgr -n`), print what it changes, and come with `scripts/mochi-root-undo.sh` that reverses every step.
- **If unsure, don't.** If a step looks risky or could delete data, skip it, write it in `MOCHI-PROGRESS.md` under "Skipped for safety", and keep going.

## How to work

- **Do not stop to ask questions or for approval.** Work through the phases in order, fix your own errors, and verify each part yourself (see "Verify" below) before moving on.
- **Progress log.** Keep `MOCHI-PROGRESS.md` in the repo root: what's done, what's verified, decisions taken, and the commit message for each finished part. Update it after every part, so you can resume after a context reset by reading it.
- **Never commit or push.** Priyansh commits manually. For each finished part, write **one single-line commit message** into the progress log. At the very end, list them all in your final message.
- **Never touch `.prismor`.** Never stage it, and never add it to `.gitignore`. If one appears, use `.git/info/exclude`.
- **No secrets in git.** At the end, run `gitleaks detect` if it's installed. If it isn't, grep for keys and tokens.
- **No "AI slop".** No purple gradients, no glass or blur, no emoji in the UI.
- **Reply in English, short and direct.**
- **No sudo password.** You can't type it, so you can't run root commands. Collect **every** root step (SDDM, rEFInd, `/etc`, sudoers, Timeshift) into one script, `scripts/mochi-root.sh`. Start it with a Timeshift snapshot (`timeshift --create --comments "before mochi root"`). Make it idempotent and safe to re-run, with `set -euo pipefail`. Don't run it; at the end, tell Priyansh to run `sudo bash ~/dotfiles/scripts/mochi-root.sh` once, then reboot.
- **Never reboot, log out, or kill Hyprland.** Restarting the shell (`qs`) and `hyprctl reload` are fine.

### Verify (after every part)

1. **Config errors:** `hyprctl configerrors` is empty.
2. **QML log:** `qs log -c ii` shows no new warnings or errors from files you touched. end-4's own startup warnings (NotificationPopup `enable` of undefined, missing `C.json` translations, `ToolbarTabBar`, missing `category.txt`) are known and harmless.
3. **Screenshot:** take one with `grim` (end-4 installs it; if it's missing, add it to `mochi-root.sh` and note it). Read it and compare it with the board. Fix anything off.
4. **Behaviour:** test it where you can, using `hyprctl dispatch`, `qs ipc call ...`, `wtype`/`ydotool` if available, and by checking state after the action.
5. **Shortcuts:** the Windows-style shortcuts below still work.

## Machine

- **Laptop:** ASUS ROG with Intel Arrow Lake iGPU and NVIDIA dGPU (nvidia-open, RTD3). Dual-boots Windows. Hostname `rog-arch`, user `priyansh`.
- **System:** Arch Linux, kernel 7.3.x. Root partition 98G, about 23G free.
- **Hyprland 0.57.2 with Lua config** (`hl.config`, `hl.bind`, `hl.unbind`, `hl.window_rule`, `hl.on`, `hl.dsp.*`). `hyprctl dispatch` takes Lua expressions, for example `hyprctl dispatch 'hl.dsp.exec_cmd("kitty")'`.
- **Shell UI:** end-4 dots-hyprland, Quickshell config `ii`. Running copy is `~/.config/quickshell/ii`. Settings are in `~/.config/illogical-impulse/config.json`.
- **hyprbars** (via hyprpm) provides the title bars. Lua API: `hl.config({ plugin = { hyprbars = {...} } })` and `hl.plugin.hyprbars.add_button({ bg_color, fg_color, size, icon, action })`, with buttons added right to left. Dynamic window rules: `hyprbars:bar_color`, `hyprbars:title_color`, `hyprbars:no_bar`.
- **dGPU state:** `cat /sys/bus/pci/devices/0000:02:00.0/power/runtime_status` prints `suspended` or `active`. Never break RTD3. Never poll the GPU in a way that wakes it (no `nvidia-smi` in loops; read sysfs only).
- **Shell:** kitty runs fish.
- **Boot:** rEFInd with the custom "void" theme. Two tiles; Windows auto-boots after 30s. Config is `hosts/rog-arch/refind.conf`; the theme generator is `system/refind/make_refind_theme.py`. Installed under `/boot/efi/EFI/refind/`. GRUB is the fallback.

### Windows-style behaviour that must keep working

- Bottom taskbar with auto-hide.
- Title bars with minimize, maximize and close.
- **Alt+F4** closes a window. **Super+D** goes to an empty workspace. **Ctrl+Alt+T** opens kitty.
- Kitty: Ctrl+C copies, Ctrl+V pastes.
- Clock is 12-hour (`h:mm ap`), Indian time.

## Repo `~/dotfiles` (GitHub `priyansh10ff/dotfiles`)

| Path | What's there |
|---|---|
| `home/` | GNU Stow packages, installed with `cd ~/dotfiles/home && stow -R -t ~ <pkg>` |
| `home/hypr-custom/.config/hypr/custom/` | env, execs, general (hyprbars), keybinds, rules, variables, `mochi.lua` |
| `home/mochi/` | `~/.local/bin/mochi-apply` plus `~/.local/share/mochi/{colors.json, kitty-theme.conf, wallpaper.png, config-overrides.json, render.py}` and the Fredoka font |
| `shell/` | end-4 as a git subtree. **All Mochi QML goes here** under `shell/dots/.config/quickshell/ii/` (decision "option B"). Put new components in `modules/mochi/`, and keep edits to end-4's own files minimal and commented `// Mochi:`. |
| `scripts/deploy-shell` | rsyncs `shell/dots/.config/quickshell/ii/` to `~/.config/quickshell/ii/` and restarts qs detached. `-n` is a dry run. **Never run end-4's `./setup`.** |
| `system/`, `hosts/rog-arch/` | rEFInd, zram, reflector, udev |
| `packages/pacman.txt`, `packages/aur.txt` | Package lists |
| `docs/mochi-kit/K01–K12` | The approved boards. This is the visual truth. |
| `README.md`, `LICENSE` (GPL-3.0), `.gitignore` | Repo basics |

### How end-4 is wired

- **Hyprland load order:** `hyprland/general` → `hyprland/rules` → `hyprland/colors` → `custom/general` (which ends with `require("custom.mochi")`) → `custom/rules`. So everything in `custom/` overrides end-4.
- **Shell colours:** Quickshell reads `~/.local/state/quickshell/user/generated/colors.json` (Material-3 keys) and reloads it live. Mochi tokens are also hard-coded in the singleton `modules/mochi/Mochi.qml` (`ink`, `paper`, `dough`, `accent`, `butter`, `mint`, `sky`, `line`, `disabled`, `alert`, `border`, `radiusCard`, `radiusControl`, `shadowSmall`, `shadowLarge`, `font`). Use `Mochi.*` in new QML.
- **Wallpaper colours are switched off.** `config-overrides.json` sets `appearance.wallpaperTheming.enableAppsAndShell = false`, so end-4's `switchwall.sh` only changes the wallpaper and never runs matugen. Mochi colours come from `mochi-apply` → `render.py`. `render.py` fills in end-4's matugen templates (GTK 3/4, fuzzel, hyprlock, hyprland colours, KDE colour seed) with the fixed palette, writes the `kdeglobals` colour groups for Qt apps, and writes the terminal `sequences.txt` that fish prints on every new shell.
- **Fonts and Qt:** Qt reads fonts only at startup, so after installing fonts, restart qs.
- **Where end-4's UI lives** (`modules/ii/`):

| Board | end-4 module |
|---|---|
| Taskbar | already replaced by `modules/mochi/taskbar/` (loaded from `panelFamilies/IllogicalImpulseFamily.qml`) |
| Launcher | `overview` (search) |
| Quick settings and notification centre | `sidebarRight` |
| Volume/brightness pop-up | `onScreenDisplay` |
| Toasts | `notificationPopup` |
| Power menu | `sessionScreen` |
| Lock screen | `lock` + `modules/common/panels/lock/` |
| Desktop widgets | `background/widgets` |
| Weather | `services/Weather.qml` |
| Shared controls | `modules/common/widgets/` |
| Global theme | `modules/common/Appearance.qml` (rounding, fonts, colours) |

## Design: Mochi

Cute and minimal. Soft dough and cream colours, thick dark "ink" outlines, round corners, **solid drop shadows with no blur**, and lowercase text in the shell UI.

### Tokens

| Token | Value |
|---|---|
| ink | `#4a3530` |
| ink soft | `#8a6f66` |
| paper | `#fffaf5` |
| dough | `#f7e9de` |
| accent | `#ffb3a7` |
| pm / alert | `#e07a6a` |
| butter | `#ffe8a3` |
| mint | `#cfe8d4` |
| sky | `#cfe3f5` |
| line | `#e5d2c4` |
| disabled | `#c9b2a6` |

- **Borders:** 3px ink. Big mascots use 4–5px.
- **Radius:** cards 28, controls 22, buttons are pills.
- **Shadows:** `0 8px 0 ink` on windows and panels, `0 5px 0 ink` on small items. A pressed button moves down 5px into its shadow.
- **Fonts:** Fredoka (400/500/600) for the UI; JetBrains Mono for code and terminal.
- **Title bar circles:** from left to right, minimize = butter, maximize = mint, close = accent. Inactive windows get a dough bar and greyed circles.
- **Terminal palette:** it's in `kitty-theme.conf`. Keep it as is.

### Mascot "mochi"

A white dough blob with an ink outline, two eyes, a small mouth and accent blush. The base body path (300×240 box) is:

`M30 200 C 20 110 80 40 150 40 C 220 40 280 110 270 200 C 230 215 70 215 30 200 Z`

**Moods (K10)**, each tied to a real value:

| Mood | Trigger | Look |
|---|---|---|
| sleepy | dGPU `suspended` | closed arc eyes, "z z" |
| locked in | dGPU `active` | headband `#e07a6a`, focused eyes, flat mouth |
| happy snack | AC plugged in and charging | happy eyes, big blush, butter bolt |
| hungry | battery under 15% | melted, flatter body, flat eyes, frown, sky sweat drop |
| oh! | new notification, for about 4 seconds | round eyes, "o" mouth, butter "!" tag |
| oops | a failed build or update | X eyes, wavy mouth, for about 10 seconds |

**Priority when several apply:** oh! > oops > hungry > happy snack > locked in > sleepy.

The SVG source for every mood is in `docs/mochi-kit/K10-Mascot.dc.html`.

**Decisions taken for you:**
- **"oops" trigger:** a fish `fish_postexec` hook (new file in a stow package, e.g. `home/mochi/.config/fish/conf.d/mochi.fish`). When a command whose first word is `paru`, `pacman`, `yay`, `make`, `cargo`, `npm`, `pnpm`, `git` or `pip` exits non-zero, it touches `~/.local/state/mochi/oops`. The mascot watches that file's modified time.
- **GPU state:** read it from sysfs every 5s. That doesn't wake the GPU.

## Already done (verify, don't redo)

1. **Phase 1:**
   - Mochi `colors.json` and kitty theme.
   - Fredoka for the shell; Mochi wallpaper.
   - `mochi.lua`: border 3 ink / inactive `#c9b2a6`, rounding 22, gaps 8/16, blur off, sharp shadow `{0, 8}`.
   - Shadows on tiled windows (`custom/rules.lua`).
   - `config-overrides.json`, deep-merged by `mochi-apply`: 12h clock `h:mm ap`, bar bottom and horizontal, `autoHide.enable = true`, dock off, `dock.pinnedApps` = kitty, com.microsoft.VSCode, com.brave.Browser, com.anthropic.Claude, com.spotify.Client.
   - `mochi-apply` restarts qs.
2. **Phase 2 taskbar** (`modules/mochi/taskbar/`), K01 pill, built to these decisions:
   - 64px pill, 22px from the bottom, 5px hard shadow.
   - Launcher "m" button and workspace dots (current = pill, occupied = filled, urgent = ring, empty = faint).
   - App icons as **40px tiles** with real app icons: focused = mint + wide bar, open = sky + dot, pinned only = butter, badge = accent count. Tooltips.
   - Status line "wifi · vol 60 · 82%", then the **system tray (kept)**, then the clock in a butter pill.
   - **Dropped:** media, CPU/RAM and window title.
3. **hyprbars Mochi title bars** (`custom/general.lua`): 44px paper bar, Fredoka title on the left, 22px circles with icons on hover. The inactive dough bar comes from a `pcall`-wrapped rule in `custom/rules.lua`. Unverified.
4. **Badge** counts only notifications since that app was last focused. Unverified.
5. **`render.py` + `enableAppsAndShell = false`** (GTK, Qt, fuzzel, hyprlock, terminal sequences; wallpaper picker keeps Mochi). **Not installed yet:** the files are in the repo. Run `cd ~/dotfiles/home && stow -R -t ~ mochi && ~/.local/bin/mochi-apply` as your first step.

## Known bugs to fix first

1. **"The taskbar doesn't work properly."** Priyansh gave no details. Test every taskbar behaviour and fix whatever fails:
   - auto-hide reveal: mouse at the bottom edge, and holding Super
   - it hides again when the mouse leaves
   - it doesn't cover windows or steal clicks when hidden
   - clicking a pinned app that isn't running launches it
   - clicking a running app focuses it, and repeated clicks cycle its windows
   - middle-click opens a new instance
   - icons resolve: no broken images for VS Code, Brave, Claude or Spotify (the IDs come from `dock.pinnedApps`)
   - focused/open/pinned states update live
   - workspace dots: click switches, scroll moves, right-click opens the overview
   - "m" opens the launcher
   - clicking the status line and clock opens quick settings, and scrolling on the status line changes the volume
   - tray icons show, their menus open, and they're readable on paper
   - tooltips appear and disappear
   - multi-monitor (`bar.screenList`)

   The QML log was clean of Mochi errors, so look at behaviour, not just errors.
2. **Unverified:** the hyprbars inactive rule (`focus = 0` + `hyprbars:bar_color`). If `configerrors` complains or it does nothing, find a supported way (e.g. `inactive_button_color` plus a dynamic rule) or drop it and log that.

## Phases to build (in order)

### Phase 2 (rest): restyle end-4 to the kit

1. **Shared controls (K11)** in `modules/common/widgets/` and `Appearance.qml`:
   - buttons: primary = accent, secondary = paper, pressed sinks, disabled = dashed `#c9b2a6`
   - toggle switch: on = mint track + ink knob; off = paper track + outlined knob
   - checkbox, radio, sliders (22px track, accent fill, 32px paper knob with ink ring)
   - search/input pill
   - tooltip: ink background, paper text
   - 3px ink borders, hard shadows, Fredoka throughout
2. **Launcher (K02),** the overview search:
   - dims the desktop
   - search pill, pinned 6-app grid (kitty, code, brave, claude, spotify, files)
   - recent files list, quick maths `= 24*7`
   - footer "↑↓ move · enter open · esc close"
   - mochi peeking from the side
   - Super opens it
3. **Quick settings (K03),** the `sidebarRight` panel:
   - user row (uptime, `rog-arch`)
   - toggles: wi-fi, bluetooth, power profile, do not disturb, night light, gpu mode (show hybrid + asleep/awake from sysfs)
   - volume and brightness sliders, media card
   - battery line with "charge limit 80%"
   - **Volume/brightness pop-up:** shows for 1.5s.
4. **Notifications (K04):**
   - toast near the top, which triggers the mascot's "oh!"
   - notification centre with a mini calendar, "clear all" and a DND line
5. **Apps:** confirm GTK and Qt apps (file manager, settings) look Mochi after `render.py`. Fix gaps.

### Phase 3: new pieces

1. **Desktop widgets (K01):**
   - Big clock "9:41 pm" with "pm" in `#e07a6a`, plus the date and weather from `Weather` (e.g. "friday, 4 december · 24° and sunny").
   - **"up next" card.** Decision: it reads `~/.local/share/mochi/upnext.json`, a list of `{ "title", "time", "place" }`, and shows the next one. Ship an example file. Also show a "daily leetcode · done / not done yet" line, driven by a `"leetcodeDone": true/false` field in the same file. No accounts, no network.
2. **Mascot widget (K10)** on the desktop with all six moods and the triggers above. Use small, calm animations only.
3. **Power menu (K06),** restyling `sessionScreen`:
   - "leaving already?" with a waving mochi
   - lock (Super+L), sleep, restart, shut down, log out, plus **"boot to windows"**
   - bind **Ctrl+Alt+Delete** to open it
   - **Boot to Windows:** run `sudo efibootmgr -n <Windows Boot Manager entry>`, then reboot. Put a sudoers drop-in allowing only `/usr/bin/efibootmgr -n *` without a password into `mochi-root.sh`. Detect the entry number with `efibootmgr` at runtime.
4. **Alt+Tab switcher (K05):**
   - 4-up window thumbnails with app name, title and desk
   - hold Alt + Tab cycles, Shift+Alt+Tab goes back, release switches, Q closes the selected window
   - end-4 has no Alt+Tab of its own, so build it in `modules/mochi/`. Don't break Hyprland's existing binds.

### Phase 4: outside the desktop

1. **Lock screen (K07):**
   - date, huge clock, mochi asleep under a sky blanket
   - password pill with dots, "type to wake mochi up"
   - battery and wi-fi chips bottom-left, media pill bottom-right
2. **SDDM login (K08):**
   - card with awake mochi, "welcome back, priyansh", password pill
   - session buttons hyprland / kde plasma, caps-lock hint
   - sleep, restart and power buttons
   - Theme files go in the repo under `system/sddm/mochi/`; the install goes in `mochi-root.sh`.
3. **rEFInd (K09):**
   - "good evening / where are we going today?"
   - two 320px tiles with the real Arch and Windows logos; the selected tile is accent with a ring
   - "windows starts in 30" pill, peeking mochi
   - Keep `timeout 30`, Windows as default, and the manual stanzas in `hosts/rog-arch/refind.conf`. Generate the images with a Mochi version of `make_refind_theme.py`, and keep "void" available.
   - Install to `/boot/efi/EFI/refind/themes/mochi/` in `mochi-root.sh`.
4. **VS Code (K12):** a local "Mochi" colour theme extension in a stow package (`~/.vscode/extensions/mochi-theme/`), using the terminal palette and tokens. Set `workbench.colorTheme` to it.

### Finish

- `README.md`: install steps and the screenshots you took (`docs/screenshots/`).
- `packages/*.txt` refreshed (`pacman -Qqen`, `pacman -Qqem`).
- Secrets scan.
- `MOCHI-PROGRESS.md` complete.
- **Final message to Priyansh, short:**
  - what was built
  - anything you couldn't do
  - all commit messages
  - the one command to run: `sudo bash ~/dotfiles/scripts/mochi-root.sh`, then reboot

## Not part of Mochi (don't touch)

- GitHub remote and push.
- Windows-side fixes (Fast Startup, RealTimeIsUniversal, battery limit).
- Claude Desktop login.
- Bluetooth and the speaker amp.
