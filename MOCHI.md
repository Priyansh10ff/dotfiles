# MOCHI.md: handoff for Claude Code

Read this whole file before doing anything. It is the plan Priyansh and Claude agreed on in another chat. Build **only** what is written here. If something is not covered, ask Priyansh before doing it.

## Working rules (from Priyansh)

- Reply in English. Keep it direct and short.
- **Never commit or push.** After each change, give Priyansh **one single-line commit message** for the whole change. He commits manually.
- No secrets in git. `.gitignore` already covers `.env`, `*.env`, `*.key`, `*.pem` and `secrets/`.
- Never stage or push a `.prismor` folder, and never add it to `.gitignore`. If one appears, use `.git/info/exclude`.
- Design rule: **no "AI slop"**. That means no purple gradients, no glass or blur, and no emoji in the UI.
- Go one phase at a time. Say what you are about to change before changing it, and ask before anything risky. Ask before any reboot. Reboot only at the end of phase 4.
- Take a Timeshift snapshot before touching `/etc`, `/boot` or SDDM. Note that Timeshift excludes `/home`.

## Machine

- **Laptop:** ASUS ROG with Intel Arrow Lake iGPU and NVIDIA dGPU (nvidia-open). Dual-boots Windows. Hostname `rog-arch`, user `priyansh`.
- **System:** Arch Linux, kernel 7.3.x, root partition 98G (about 23G free).
- **Hyprland 0.57.2 with Lua config** (`hl.config`, `hl.bind`, `hl.unbind`, `hl.on`, `hl.dsp.*`). `hyprctl dispatch` takes Lua expressions.
- **Shell UI:** end-4 dots-hyprland ("illogical-impulse", Quickshell config `ii`). Running copy lives in `~/.config/quickshell/ii`. UI settings live in `~/.config/illogical-impulse/config.json`.
- **hyprbars** plugin (installed via hyprpm) provides the title bars. Run `hyprpm update` after Hyprland updates.
- **GPU suspend:** the dGPU suspends at idle (RTD3). Check with `cat /sys/bus/pci/devices/0000:02:00.0/power/runtime_status`, which prints `suspended` or `active`. Do not break this.
- **Boot:** rEFInd with a custom "void" theme (two tiles, Windows auto-boots after 30s). Config is `hosts/rog-arch/refind.conf`, installed to `/boot/efi/EFI/refind/`. GRUB is kept as a fallback.

### Windows-like behaviour already set up (must keep working)

- Bottom taskbar.
- Title bars with minimize, maximize and close (hyprbars, in `custom/general.lua`).
- **Alt+F4** closes a window. **Super+D** goes to an empty workspace (show desktop). **Ctrl+Alt+T** opens kitty.
- Kitty: Ctrl+C copies, Ctrl+V pastes.
- Clock is 12-hour (`time.format` = `"h:mm AP"` in config.json), Indian time.
- Leave the existing bar and dock settings in config.json alone unless Priyansh asks.

## Repo: `~/dotfiles` (GitHub `priyansh10ff/dotfiles`)

| Path | What's there |
|---|---|
| `home/` | GNU Stow packages, installed with `cd ~/dotfiles/home && stow -t ~ <pkg>` |
| `home/hypr-custom/.config/hypr/custom/` | env, execs, general (hyprbars), keybinds, variables and `mochi.lua` |
| `home/mochi/` | Mochi phase 1 package (see below) |
| `system/` | rEFInd theme generator, zram and reflector configs |
| `hosts/rog-arch/` | `refind.conf` and udev GPU rules |
| `packages/pacman.txt`, `packages/aur.txt` | Package lists |
| `shell/` | end-4 dots-hyprland, added as a **git subtree** (`--squash`) |
| `docs/mochi-kit/` | The approved design boards K01–K12 (HTML source). This is the visual reference for everything below. |

### How end-4 is wired (relevant for theming)

- **Load order:** `~/.config/hypr/hyprland.lua` loads `hyprland/general` → `hyprland/colors` → **then** `custom/general`. So anything in `custom/` overrides the defaults. `custom/general.lua` ends with `require("custom.mochi")`.
- **Shell colours:** Quickshell reads `~/.local/state/quickshell/user/generated/colors.json` (Material-3 keys like `primary` and `surface_container_low`; see `MaterialThemeLoader.qml`). It watches the file and reloads live.
- **Colour regeneration:** end-4's `switchwall.sh` (in `~/.config/quickshell/ii/scripts/colors/`) runs matugen. That regenerates colors.json, the kitty theme, `hypr/hyprland/colors.lua`, the fuzzel, GTK 3/4 and hyprlock colours, and KDE colours. It runs whenever the wallpaper or light/dark mode is changed from end-4's UI.
- **Kitty theme:** kitty includes `~/.local/state/quickshell/user/generated/terminal/kitty-theme.conf`.
- **Fonts:** set in config.json under `appearance.fonts.{main,title,numbers,monospace,...}`.

## Design: Mochi (approved)

Cute and minimal. Soft dough and cream colours, thick dark "ink" outlines, round corners, **solid drop shadows with no blur**, and lowercase text in the shell UI.

### Tokens

| Token | Value |
|---|---|
| ink (lines, text) | `#4a3530` |
| ink soft (secondary text) | `#8a6f66` |
| paper (cards, windows) | `#fffaf5` |
| dough (desktop background) | `#f7e9de` + 6px dot texture |
| accent (default) | `#ffb3a7` peach. Alternatives: butter `#ffd66b`, mint `#a8d8b9`, sky `#9cc7f0` |
| pm / alert | `#e07a6a` |
| butter | `#ffe8a3` |
| mint | `#cfe8d4` |
| sky | `#cfe3f5` |
| line (dividers, empty) | `#e5d2c4` |
| disabled outline | `#c9b2a6` |

- **Borders:** 3px ink everywhere. Big mascots use 4–5px.
- **Radius:** windows and cards 28, inner controls 22, buttons are pills.
- **Shadow:** `0 8px 0 ink` on windows and panels, `0 5px 0 ink` on small items. When pressed, a button moves down into its shadow.
- **Fonts:** **Fredoka** (400/500/600) for all UI. **JetBrains Mono** for terminal and code.
- **Title bar buttons:** 30px circles (26px in compact). From left to right: minimize = butter, maximize = mint, close = accent. Inactive windows have outlined circles in `#c9b2a6` and a dough-coloured bar.

### Terminal palette (K12)

| Slot | Colour |
|---|---|
| background | `#fffaf5` |
| foreground | `#4a3530` |
| black | `#4a3530` |
| red | `#d9604f` |
| green | `#5f9e6e` |
| yellow | `#c99a2e` |
| blue | `#5b8fc4` |
| magenta | `#b9739a` |
| cyan | `#4f9e9a` |
| white | `#e5d2c4` |

Cursor and selection use the accent. The phase 1 kitty file uses slightly darker variants for readability. Keep those.

### Mascot "mochi"

A white dough blob with an ink outline, two eyes, a small mouth and accent blush ellipses. The base body path (300×240 box) is:

`M30 200 C 20 110 80 40 150 40 C 220 40 280 110 270 200 C 230 215 70 215 30 200 Z`

**Moods (K10).** Each mood is driven by a real system value:

| Mood | Trigger | Look |
|---|---|---|
| sleepy | dGPU `runtime_status` = suspended | closed arc eyes, "z z" |
| locked in | dGPU active (game, CUDA, AI training) | headband in `#e07a6a`, focused eyes, flat mouth |
| happy snack | AC plugged in and charging | happy closed eyes, big blush, butter lightning bolt |
| hungry | battery under 15% | flatter, melted body, flat eyes, small frown, sky-blue sweat drop |
| oh! | a new notification arrives (a few seconds) | round eyes, open "o" mouth, butter "!" tag |
| oops | a build or update just failed | X eyes, wavy mouth |

## Screens (K01–K12 in `docs/mochi-kit/`)

| Board | Screen | What's on it |
|---|---|---|
| K01 | Desktop | Big clock "9:41 pm" with `pm` in `#e07a6a`, and the date. "up next" widget (next class or event; "daily leetcode · not done yet"). Sleeping mochi ("gpu is napping"). A kitty window in Mochi style. **Taskbar:** a bottom-centred pill, 64px high, 22px from the bottom. It holds the launcher button "m", pinned apps (kitty, code, brave, claude, spotify), workspace dots, status "wifi · vol 60 · 82%" and the clock. |
| K02 | Launcher | Super key opens it over a dimmed desktop. Search field, then a pinned grid (kitty, code, brave, claude, spotify, files), then a recent files list. Quick maths: `= 24*7`. Footer: "↑↓ move · enter open · esc close". Mochi peeks in from the side. |
| K03 | Quick settings | User row (uptime, `rog-arch`). Toggles: wi-fi, bluetooth, power profile, do not disturb, night light, gpu mode (hybrid · asleep). Volume and brightness sliders. Media card. Battery line ("charge limit 80%"). **Volume/brightness pop-up:** appears for 1.5s on key press. |
| K04 | Notifications | Pop-up near the top, during which mochi makes the "oh!" face. Notification panel with a mini calendar, list, "clear all" and a do-not-disturb line. |
| K05 | Alt+Tab | 4 window thumbnails with app name, title and desk. Hold Alt + Tab to move, Shift+Alt+Tab to go back, release to switch, Q closes the selected window. |
| K06 | Power menu | "leaving already?" with a waving mochi. Lock (Super+L), sleep, restart, shut down, log out. Opened with Ctrl+Alt+Delete, Esc cancels. Also "boot to windows". |
| K07 | Lock screen | Date, huge clock, mochi asleep under a sky-blue blanket. Password pill with dots: "type to wake mochi up". Battery and wi-fi chips bottom-left, media pill bottom-right. |
| K08 | Login (SDDM) | Card: awake mochi, "welcome back, priyansh", password pill, session buttons (hyprland / kde plasma), caps-lock hint. Sleep, restart and power buttons bottom-right. |
| K09 | Boot (rEFInd) | "good evening / where are we going today?" Two 320px tiles (arch linux, windows) using the real OS logos; the selected tile is accent with an outline ring. Countdown pill "windows starts in 30 · ← → to pick · enter to go". Mochi peeks bottom-right. Keep the 30s timeout and Windows as the default. |
| K10 | Mascot | The six moods (see the table above). |
| K11 | Components | Colours and type scale. Buttons (primary, secondary, pressed, disabled). Toggle switch, checkbox, radio. Sliders. Search input. Active and inactive title bars. Taskbar icon states: focused (wide bar), open (dot), pinned, badge. Tooltip (ink background, paper text). **Workspace dots:** current = pill, has windows = filled, urgent = ring, empty = faint. Status chips. |
| K12 | Apps | Kitty with fastfetch and the terminal palette. VS Code in the Mochi palette. File manager in Mochi style. Palette applies to kitty, VS Code, GTK/Dolphin and Firefox. |

## Status and phases

### Phase 1: delivered, NOT working yet (do this first)

**What was installed:**
- Stow package `home/mochi/`:
  - `~/.local/share/mochi/colors.json` (Mochi Material-3 palette)
  - `kitty-theme.conf`
  - `wallpaper.png` (2560×1600, three mochi)
  - `~/.local/share/fonts/fredoka/` (Fredoka variable font + OFL)
  - `~/.local/bin/mochi-apply`
- `home/hypr-custom/.config/hypr/custom/mochi.lua`: border 3 ink / inactive `#c9b2a6`, rounding 22, gaps 8/16, blur off, sharp shadow with offset `{0, 8}`.
- The line `require("custom.mochi")` appended to `custom/general.lua`.

**What `mochi-apply` does:**
- runs `fc-cache`
- uses jq to set the wallpaper, Fredoka fonts and transparency off in config.json
- copies colors.json and the kitty theme into end-4's generated folder
- reloads kitty and runs `hyprctl reload`

**Problem:** after running it, **only the wallpaper changed**. Colours, font and window style did not.

**Diagnose:**
- Is the stow link in place for `mochi.lua`?
- Did `require` load it? Check `hyprctl configerrors` and `hyprctl getoption general:border_size`.
- Are any `mochi.lua` keys rejected (for example `sharp`, `color_inactive`)?
- Is the colors.json path right and did Quickshell pick it up? Try restarting `qs -c ii`.
- Did Fredoka register? Check `fc-list | grep -i fredoka`.

Fix it, and show Priyansh the result before moving on.

### Phase 2: restyle end-4's existing parts to the kit

- Taskbar pill with ink borders, hard shadow and workspace dots (K01, K11).
- Buttons, toggles, sliders and inputs across the shell (K11).
- hyprbars title bar colours and buttons (K11): paper bar, butter/mint/accent circles, inactive state.
- Launcher, quick settings, volume/brightness pop-up and notifications (K02–K04).
- GTK and Qt apps in the Mochi palette.
- **Wallpaper picker fix:** changing the wallpaper or light/dark mode from end-4 must not bring back the matugen colours. The Mochi palette should be re-applied automatically.

**Open decision:** ask Priyansh before starting phase 2. end-4's QML lives in `~/.config/quickshell/ii` (copied by end-4's setup) and in the `shell/` subtree. Propose where Mochi QML changes should live so they survive end-4 updates and stay in this repo. Do not pick on your own.

### Phase 3: new pieces

- Desktop widgets: clock and "up next" (K01).
- Mochi mascot widget with the six moods tied to real system values (K10).
- Power menu (K06) and Alt+Tab switcher (K05).

### Phase 4: outside the desktop

- Lock screen (K07).
- SDDM login theme (K08).
- rEFInd Mochi theme (K09), replacing "void" via `system/refind` and `hosts/rog-arch/refind.conf`.
- VS Code Mochi colour theme (K12).
- One reboot at the end to test login and boot, after asking first.

### Finish

- Update `README.md` with screenshots.
- Run a gitleaks scan.
- Give one commit message per phase.

## Other open items (not part of Mochi; do NOT act unless Priyansh asks)

- The GitHub repo may not be pushed yet. `gh repo create` reported that the name already exists.
- On Windows: disable Fast Startup, set `RealTimeIsUniversal`, set an 80% battery limit.
- Claude Desktop asks for login on every launch (keyring issue). The fallback is `--password-store=gnome-libsecret`.
- Bluetooth errors and the speaker amp (TXNW2781) are to be checked after the Fast Startup fix.
