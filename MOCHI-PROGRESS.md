# Mochi progress log

Resume point: read this file top to bottom, then continue with the first part not marked done.

## Done / verified

### 0. Setup (done)
- `stow -R mochi` + `mochi-apply` ran clean; `hyprctl configerrors` empty. Generated files it overwrote were backed up first.

### 1. Known bugs (done)
- **Taskbar flicker at the bottom edge (fixed, verified live):** while shown, the input mask only covered the pill, not the 22px gap below it, so a pointer resting on the screen edge fell outside the mask, the bar hid, the edge strip caught the pointer again, and it flickered. The mask now covers the pill column down to the edge, using the final position (not the animated one). Screenshots: shown with pointer in the gap, hidden after the pointer leaves.
- **Bar hid under open tray menus (fixed):** `holdOpen` keeps it up while a tray menu or the overflow is open.
- **Minimized windows (fixed):** the minimize button sends windows to `special:special`; clicking their taskbar tile now moves them back to the current workspace and focuses them, instead of opening the special workspace. The Lua `window = "address:..."` target was verified with a harmless tag dispatch.
- Verified live: icons resolve for all five pinned apps, pinned = butter, open = sky + dot, focused = mint + bar, status line live, 12h clock. No tray items are registered on this machine right now, so the tray is correctly hidden.
- Code-reviewed but not clicked live (a video call was running on screen; clicking would have disrupted it): pinned launch, middle-click new instance, click cycling, workspace dot click/scroll/right-click, "m", status/clock click, volume scroll, Super-hold reveal (same code path as end-4's bar).
- **hyprbars inactive rule:** works. Screenshot shows the dough bar and greyed circles on unfocused windows; `configerrors` is empty.

### 2.1 Shared controls K11 (done)
- `Appearance.qml`: radii 22 (controls) / 28 (cards), solid ink shadow colour. `StyledRectangularShadow`: blur 0, offset 8 (hard shadow everywhere end-4 draws one).
- Restyled `StyledSwitch` (mint/ink on, paper/outlined off), `StyledSlider` (22px track, accent fill, 32px knob), `StyledRadioButton`, `StyledToolTipContent` (ink/paper), `MaterialTextField` (white input pill), `DialogButton` (ink-ringed pill). All edits commented `// Mochi:`.
- New in `modules/mochi/`: `MochiButton` (primary/secondary, sinks 5px when pressed, dashed disabled), `MochiCheckBox`, `MochiDashedOutline`, `MochiDashedLine`, `MochiArt` (all mascot SVGs from the boards), `MochiSvg`, `MochiMood` (mood service).
- QML log clean.

### 2.2 Launcher K02 (done, verified)
- `modules/mochi/launcher/MochiLauncher.qml` replaces end-4's `Overview` in the panel family. Same IPC target (`search`) and global shortcut names, so Super, clipboard and emoji binds keep working.
- Dimmed desktop, search pill, pinned 6 (kitty, code, brave, claude, spotify, files = dolphin), 3 recent files from `recently-used.xbel`, maths hint, footer, peeking mochi. Taskbar "m" turns ink while open.
- Verified: opened by IPC, screenshot matches K02; typed `= 24*7` with wtype → "168" result row; Esc closes.

### 2.3 / 2.4 Quick settings K03, OSD, toasts and notification centre K04 (done, verified)
- `modules/mochi/panels/`: `MochiQuickSettings` (replaces SidebarRight; same IPC target + shortcuts), `MochiNotificationCenter` (new, IPC target `notificationCenter`), `MochiToasts` (replaces NotificationPopup), `MochiOsd` (replaces OnScreenDisplay, 1.5s, same IPC target + shortcuts).
- Quick settings: user row (uptime, hostname from /etc/hostname), settings + power buttons, toggles wi-fi / bluetooth / power profile / DND / night light / gpu mode (hybrid + asleep/awake from sysfs), volume + brightness bars, media card (shown when a player exists), battery line with live `charge limit N%` from sysfs. Right-click wi-fi/bluetooth opens end-4's network/bluetooth settings apps.
- Notification centre: "clear all", this week's calendar (today in ink), notifications newest first (critical = butter), DND line (click toggles). Opening marks all read.
- Taskbar clock shows the unread count ("12:44 pm · 3") and turns ink while the centre is open.
- Verified with IPC + `notify-send` + grim: all four match the boards; mood went to "oh" on the test notification (`qs ipc call mochi mood`).

### 2.5 Apps (done, verified)
- GTK 3/4 and Qt (kdeglobals) get Mochi colours from `render.py`. Fixed a gap: end-4's GTK templates hard-code dark "success" colours; `render.py` now swaps them for mint/ink.
- Verified: opened Dolphin, screenshot shows dough window, paper view, peach folders, Mochi title bar; closed it again.
- App fonts stay as end-4 set them (Google Sans Flex); Fredoka is for the shell UI per the brief.

### 3.1 / 3.2 Desktop widgets K01 + mascot K10 (done, verified)
- `modules/mochi/desktop/MochiDesktop.qml` (bottom layer, click-through, every screen, board positions scaled to the screen): big 12h clock with "pm" in `#e07a6a`, "friday, 4 december · 26° and cloudy" (end-4 `Weather`, wttr.in by IP; GPS off to avoid its "no GPS" notification), mascot with mood caption.
- `MochiMood`: sleepy / locked in (sysfs `runtime_status` every 5s) / happy snack (charging) / hungry (<15%, not plugged) / oh! (4s per notification, not in DND) / oops (10s after `~/.local/state/mochi/oops` changes, polled every 2s). Priority as in the brief. IPC: `qs ipc call mochi mood|gpu|poke <oh|oops>`.
- Animations: slow 3.6s breathing, small hop on mood change.
- end-4's wallpaper moved to the Background layer (one-line `// Mochi:` edit in `Background.qml`) so the widgets draw above it; end-4's own desktop clock/weather widgets switched off in `config-overrides.json`.
- Verified: screenshot on an empty workspace matches K01; `qs ipc call mochi mood` → "happy" on charge, "oops" right after a failed `cargo build` through the fish hook, back to "happy" ~10s later; "oh" after `notify-send`.

### 3.3 Power menu K06 (done, verified)
- `modules/mochi/power/MochiPowerMenu.qml` replaces SessionScreen (same `session` IPC target + shortcuts; end-4's Ctrl+Alt+Delete bind already toggles it). Waving mochi with a small calm sway, "leaving already?", tiles: lock (super + l), sleep, restart, shut down, log out, **windows** (boot to windows). Arrow keys + Enter, Esc, click outside to cancel; pressed tile sinks 5px.
- `~/.local/bin/mochi-boot-windows`: finds the "Windows Boot Manager" entry at runtime (currently `0000`), runs `sudo -n efibootmgr -n <entry>` (one-shot BootNext only), then reboots. If the sudoers rule is missing it shows a notification and does not reboot. `--dry-run` prints what it would do (verified: "would run: sudo efibootmgr -n 0000, then reboot").
- Verified: screenshot matches K06, dim overlay present (pixel check).

### 3.4 Alt+Tab switcher K05 (done, verified)
- `modules/mochi/switcher/MochiSwitcher.qml` + binds in `custom/keybinds.lua`: ALT+Tab → next, ALT+SHIFT+Tab → back, transparent ALT_L/ALT_R release bind → switch (same pattern as end-4's Super release). Q closes the selected window, Esc cancels, Enter/click switch. MRU order from Hyprland `focusHistoryID`; first press selects the previous window. Minimized windows come back to the current desk.
- Live thumbnails (ScreencopyView, one capture per open), app name, title, desk.
- Verified: binds registered (`hyprctl binds`), `configerrors` empty, screenshot matches K05, IPC next+commit switched kitty → VS Code → kitty. A synthetic wtype keystroke test could not emulate a real Alt_L release, so the physical key path is checked by bind registration, not by a live keypress.

### 4.1 Lock screen K07 (done, verified via preview)
- `modules/mochi/lock/MochiLockSurface.qml`; `modules/ii/lock/Lock.qml` uses it instead of `LockSurface` (one `// Mochi:` line + import). PAM, keyring unlock, fingerprint and Ctrl+Enter (unlock + inhibit idle) all stay in end-4's `LockContext`/`LockScreen`, unchanged.
- Date, huge clock with "pm" in alert, mochi asleep under a sky blanket (eyes open while you type), password pill with dots and a submit button, "type to wake mochi up" (wrong password: red border, shake, "that's not it, try again"), battery + wi-fi chips bottom-left, media pill bottom-right when a player exists.
- Verified with `qs ipc call mochiLockPreview open` (same surface in a plain overlay window, no session lock, no keyboard grab): matches K07. I did not lock the real session because a live class was on screen. Hyprlock (end-4's fallback) also gets Mochi colours from render.py.
- If the lock ever misbehaves: Ctrl+Alt+F3, log in, `loginctl unlock-session`, or set `lock.useHyprlock: true` in `~/.config/illogical-impulse/config.json`.

### 4.2 SDDM login K08 (done, verified in sddm-greeter test mode; installs via mochi-root.sh)
- `system/sddm/mochi/` (Qt 6, Theme-API 2.0, QtQuick only): host top-left, date + 12h time top-right, card with awake mochi (oops face on a wrong password), "welcome back, priyansh", password pill with → button, session buttons "session: hyprland" / "kde plasma", caps-lock hint, sleep / restart / shut down buttons. Fredoka and all art are bundled inside the theme folder (the greeter runs as the sddm user and can't read ~/.local/share/fonts).
- Checked with `sddm-greeter-qt6 --test-mode --theme system/sddm/mochi` (no errors, screenshot matches K08). Enabled by one drop-in `/etc/sddm.conf.d/50-mochi-theme.conf`; Breeze and the other default themes are untouched.

### 4.3 rEFInd K09 (done, preview checked; installs via mochi-root.sh)
- New generator `system/refind/make_refind_mochi.py` -> `system/refind/theme-mochi/` (2560x1600 background with "good evening", the "windows starts in 30" pill and the peeking mochi; 320px cards using the real rEFInd OS logos; accent card + paper ring for the selected tile). The void generator and theme are unchanged and stay installed on the ESP.
- `hosts/rog-arch/refind.conf`: only the six theme paths changed (`themes/void/` -> `themes/mochi/`). `timeout 30`, `default_selection "Windows"`, `scanfor manual` and both manual stanzas are byte-identical. `mochi-root.sh` refuses to install the file if any of those checks fail, and keeps the old one as `refind.conf.before-mochi`.

### 4.4 VS Code K12 (done, verified)
- Stow package file `home/mochi/.vscode/extensions/mochi-theme/` (colour theme only: dough/paper UI, ink borders, K12 syntax colours, kitty ANSI palette in the terminal). Registered in `~/.vscode/extensions/extensions.json` and `workbench.colorTheme: "Mochi"` set; both files backed up to `~/.local/share/mochi/backup/2026-12-04/` first. VS Code picked it up live (`code --list-extensions` shows `priyansh10ff.mochi-theme`).

### Root script (written, not run)
- `scripts/mochi-root.sh`: `set -euo pipefail`, Timeshift snapshot first, then missing packages (none right now), SDDM theme + drop-in, rEFInd theme + refind.conf (with backup and sanity checks), sudoers `/etc/sudoers.d/50-mochi-efibootmgr` (only `efibootmgr -n XXXX`, checked with `visudo -c`), udev rule `91-mochi-charge-limit.rules` (80%). Re-runnable. Prints each step.
- `scripts/mochi-root-undo.sh` reverses every step (packages are left installed, the snapshot is kept).

### Finish (done)
- README: screenshots in `docs/screenshots/` (desktop, lock, login, boot; nothing private: no class window, notifications or wi-fi name), root-script steps, feature list.
- `packages/pacman.txt` and `packages/aur.txt` refreshed (no changes).
- `gitleaks detect`: no leaks (git history and working tree).
- Final check: configerrors empty, qs log clean apart from end-4's known ToolbarTabBar warning, Alt+F4 / Super+D / Ctrl+Alt+T / Alt+Tab binds present, kitty Ctrl+C/V maps present, clock format `h:mm ap`.

## MOCHI-NEXT.md

### N1. Taskbar pill off-centre (done, verified)
- Couldn't reproduce on the current 2560x1600 @1 setup (the pill was centred in a full-screen grim shot), so the fix removes every way it can drift: the pill's x is now computed from the window's own width (`(width - pill) / 2`) instead of an anchor, its width/height are explicit, and if it is ever wider than the screen it scales down (from its bottom centre) to fit with a 16px margin. The input mask uses the same scaled bounds. Re-verified after `bar close`/`bar open` (recreates the window): centred.

### N2. Mochi top bar (done, verified)
- `modules/mochi/topbar/MochiTopBar.qml` + `MochiTopBarContent.qml`, loaded in `IllogicalImpulseFamily.qml` next to the bottom pill (one `// Mochi:` line + import).
- Hidden by default; a 3px strip on the top edge reveals it, it hides 450ms after the pointer leaves. `exclusiveZone: 0`, input mask is only the strip while hidden. Super still only shows the bottom pill.
- Pill: 48px, 12px from the top, paper, 3px ink, 5px hard shadow, Fredoka, lowercase, same slide animation as the bottom pill.
- Content (only what the bottom pill lacks): app · window title (click = left sidebar, scroll = brightness, as in end-4's bar); media track · artist with play/pause (click = end-4's media controls, middle-click play/pause, right/forward = next, scroll = next/previous; hidden when nothing plays); cpu % · ram % (hover shows a Mochi card with cpu/memory/swap bars, like end-4's resources pop-up); "gpu asleep"/"gpu awake" chip from sysfs `runtime_status` via MochiMood (read only, never wakes the GPU).
- end-4 edit: `mediaControls/MediaControls.qml` opens at the top (76px down) when the top bar opened it (`MochiState.mediaControlsAtTop`), 3 lines marked `// Mochi:`. Everything else still opens where it did.
- Screenshots: hidden (nothing over the hyprbars title bars), shown, hidden again. `qs log` clean.

### N3a. Mochi icon theme (done, verified)
- Generator `scripts/make-mochi-icons.py` -> stow package `home/mochi-icons/.local/share/icons/Mochi/` (stowed). `Inherits=breeze-plus,breeze,hicolor` (breeze-plus was the active theme for both Qt and GTK), so every icon not drawn still comes from there.
- K12 folder shape, 3px ink outline (5px in the 16-24px versions so it survives), fills rotating sky / mint / butter / accent, small ink glyphs: documents (lines), downloads (↓), music (♪), pictures, videos (▶), desktop (screen), templates (dashed box), public (share), home (house). Covers folder, inode-directory (Dolphin uses it for plain folders), folder-open, folder-drag-accept, user-home/folder-home, user-desktop and the usual aliases (folder-downloads, folder-picture, folder-video...). Scalable SVGs plus 16/22/24/32/48/64 dirs.
- Active now: kdeglobals `[Icons] Theme=Mochi` and `gsettings ... icon-theme 'Mochi'`, both also set by `mochi-apply`. Backups: `~/.local/share/mochi/backup/2026-12-04/kdeglobals`, `gtk-icon-theme.txt` (was 'breeze-plus').

### N3b. Mochi Kvantum theme (built and verified with the real plugin; switches on after mochi-root.sh)
- Qt apps today: `QT_QPA_PLATFORMTHEME=kde` (hypr env.lua), style from kdeglobals `widgetStyle=Darkly`; no qt5ct/qt6ct; end-4's `~/.config/Kvantum` had MaterialAdw but **Kvantum isn't installed**.
- Generator `scripts/make-mochi-kvantum.py` -> stow package `home/mochi-kvantum/.config/Kvantum/Mochi/` (`Mochi.kvconfig` + `Mochi.svg`, stowed). K11 shapes: buttons, combos and line edits / path bar as rounded pills with 3px ink, paper fill, accent when pressed/checked; view selection accent with ink ring; thin rounded scrollbars (soft-ink thumb on a line track); paper menus with ink border, accent menu items; ink tooltips with paper text; outlined active tab; check boxes/radios like K11. No blur, no shadows (menu/tooltip shadow depth 0).
- How it was tested without touching the system: downloaded the official Arch `kvantum 1.1.9-1` package into the scratchpad, verified its signature against the Arch keyring (good signature, Arch packager key), extracted it there, and started Dolphin and Ark with `QT_PLUGIN_PATH=<scratch> -style kvantum` on an empty workspace. Screenshots match K12 (pill path bar, accent "Home" in places, outlined tabs, Mochi folders). First pass had broken corners (Qt's SVG bounds include strokes); fixed by drawing corners as filled shapes only.
- Activation: `mochi-root.sh` now installs `kvantum` and sets `widgetStyle=kvantum` in your kdeglobals (as you, not root); `mochi-apply` writes `~/.config/Kvantum/kvantum.kvconfig` (theme=Mochi, old file backed up) and sets the style only if the plugin exists. Undo script puts `widgetStyle` back to Darkly. Until then Qt apps keep Darkly with Mochi colours + Mochi icons.
- Limitation: Kvantum draws auto-raised toolbar buttons (Dolphin's back/forward, view, search) flat until hovered, so they're not permanently ringed like K12.
- GTK apps and the shell: unchanged by Kvantum (only Qt reads it). `qs log` has no new warnings from Mochi files (two ToolbarPairedFab/FloatingActionButton warnings are end-4's own, unchanged code).

## MOCHI-V2.md

### V0. Previous round check (done)
- Taskbar centring: done and verified (N1). Mochi icon theme: active, verified in Dolphin. Mochi Kvantum: built and verified with the real Kvantum plugin; it only switches on once `mochi-root.sh` installs `kvantum` (Qt apps keep Darkly until then). Nothing left to finish. The MOCHI-NEXT top-bar pill is removed (V1).

### V1. Top-centre dashboard N01 (done, verified)
- Removed `modules/mochi/topbar/` and its loader; restored end-4's `MediaControls.qml` exactly (the top-bar tweak isn't needed any more) and dropped `MochiState.mediaControlsAtTop`.
- New `modules/mochi/dashboard/`: `MochiDashboard.qml` (window, handle, tabs, IPC `mochiDashboard`, shortcut `mochiDashboardToggle`), `DashHome`, `DashMedia`, `DashPerformance`, `DashWeather`, `MochiRing`. Loaded from `IllogicalImpulseFamily.qml` (`// Mochi:`). Shared `modules/mochi/MochiArchLogo.qml`.
- Handle: 220x10 accent tab, ink border, no top border, always visible. Hover the handle or a 400x6 strip at the top centre -> drops down (taskbar animation), closes 300ms after the pointer leaves handle + box, Esc closes. 900x470 box, 12px from the top, paper, 3px ink, radius 30, 8px hard shadow. Overlay layer, exclusiveZone 0, input mask = handle + strip while closed.
- Keyboard: a hover never grabs the keyboard (OnDemand; click the box for Esc/arrows). The shortcut opens it with keyboard focus, so Esc and ← → work straight away; opened that way it stays until the pointer has been in and out, Esc or the shortcut again.
- **Shortcut: Super+H** (Super+W is end-4's browser bind, kept). Added to `custom/keybinds.lua`.
- Tabs: segmented bar, ink pill = active; click, scroll over the bar or ← →; last tab remembered while the shell runs. Only the visible tab is loaded, so nothing polls when it's closed or on another tab.
- home: butter profile card with the system Arch logo, user, "rog-arch · up Xh Ym"; 12h clock with "pm" in alert; date; month calendar with ‹ ›; weather and ♪ media chips.
- media: end-4 `MprisController`; ink vinyl with grooves and the cover in the label (accent fallback), spins only while playing; source chip, title, artist · album; 12 bars driven by cava (end-4's `scripts/cava` config, 50 bars averaged to 12) only while open + media tab + playing, gentle fallback wave if cava gives nothing; ink progress bar with times, click to seek when the player can; prev / play-pause (accent, shadow) / next. No player: sleepy mochi + "nothing playing".
- performance: `scripts/mochi/perf.sh` (read-only, ~0.2s) every 2s while visible. cpu % (from /proc/stat) + coretemp + avg MHz; **intel gpu: busy % estimated from i915 `gt/gt0/rc6_residency_ms` deltas** + `gt_act_freq_mhz` (no gt_busy_percent on this kernel, no root); nvidia: `runtime_status`, dashed "asleep · saving battery" when suspended, `nvidia-smi` usage/power only when already active; memory; battery card (%, state, time to full/empty, charge limit, watts); storage (/ used/total, zram swap); chips power profile (powerprofilesctl), fan rpm (asus hwmon) + `asusctl profile get` (works without root), network ↓/↑ from /proc/net/dev deltas.
- weather: end-4 `Weather` service. **Extended** `services/Weather.qml` (2 lines marked `// Mochi:`): the same wttr.in j1 request now also keeps `weather[]` (daily high/low + 3-hourly temps/codes) and the condition text. wttr.in only has 3 days and 3-hour steps, so the board's "next 6 hours / 5 days" shows the next 6 three-hour slots and 3 days. Ink-outlined SVG icons (sun, partly, cloud, rain, storm, snow, fog), chips humidity/wind/sunset.
- Verified: screenshots of all four tabs (match N01), hover open, close after leaving, Super+H open/close via the same global, `qs log` clean, configerrors empty.

### V2. Arch logo + click targets N02 (code done, partly verified)
- Arch logo (`modules/mochi/MochiArchLogo.qml`: icon theme `distributor-logo-archlinux` / `archlinux-logo`, else `/usr/share/pixmaps/archlinux-logo.svg`) replaces the taskbar launcher "m" (accent circle, 46px), the quick settings avatar (butter, 52px) and the dashboard profile.
- Taskbar status line opens quick settings only; clock opens the notification centre (it also closes quick settings). Opening either panel closes the other.
- Quick settings: bottom-right above the taskbar (as before), no notifications inside, new footer "no notifications here any more, they live under the clock".
- Notification centre: now a 400x560 card at the bottom-right above the taskbar (was a full-height column), dough cards, week calendar moved to the bottom with the month name.
- **Shortcuts: kept end-4's binds** (clash): Super+A stays end-4's left sidebar; Super+N (end-4 `sidebarRightToggle`) already opens Mochi quick settings. No new bind for notifications (still IPC `notificationCenter toggle` / clock click).
- Verified: both panels opened by IPC and screenshotted (match N02); opening the notification centre closed quick settings; deploy clean, `qs log` clean.
- **Not yet verified:** real mouse clicks on the taskbar status/clock and second-click / Esc to close (stopped before this; the user was typing).

### V3. Clipboard + emoji N03 (done, verified)
- Root cause (from the previous session): cliphist 0.7.0 + wl-clipboard 2.3.0 installed, both `wl-paste --watch cliphist store` execs running, Super+V / Super+. reach `overviewClipboardToggle` / `overviewEmojiToggle` (end-4's fuzzel fallbacks only run when qs is down). The Mochi launcher only showed raw prefix results. Nothing added to `mochi-root.sh`.
- `modules/mochi/launcher/`: `MochiLauncher.qml` now has pill tabs **apps · clipboard · emoji** (active = accent, all ink-ringed); new `LauncherClipboard.qml` and `LauncherEmoji.qml`. Same IPC target `search` and all its global shortcuts: Super / searchToggle / taskbar launcher open apps, `overviewClipboardToggle` -> clipboard, `overviewEmojiToggle` -> emoji; the same shortcut again closes, a different one switches tab. New IPC: `search emojiToggle`, `search openTab <apps|clipboard|emoji>`. Tab / Ctrl+Tab = next tab, Shift+Tab = previous.
- Card: kept K02's 680px width on every tab so it doesn't jump when switching; clipboard and emoji are a fixed 700px tall (N03), apps keeps its content height.
- **clipboard:** search pill (end-4 `Cliphist.fuzzyQuery`), newest first, pinned first with a butter "pinned" chip, rows radius 20 + 3px ink, selected = mint with a 4px hard shadow. Code-like text (shell commands, braces, paths) in JetBrains Mono. Image rows: 72x46 thumbnail decoded once into end-4's `Directories.cliphistDecode/<id>` cache, "image · WxH", dashed placeholder while decoding. Enter copies (`Cliphist.copy`) and closes, Shift+Delete removes (`cliphist delete`), Ctrl+P (or right-click) pins. Footer per N03.
  - Pins: `~/.local/state/mochi/clip-pins.json`, by preview text (a re-copied item stays pinned). Limitation: a pin only shows while cliphist still has the entry.
  - Ages ("now", "5 min", "1 h"): cliphist has no timestamps, so first-seen times go into `~/.local/state/mochi/clip-times.json`. Entries that existed before the first run show no age.
- **emoji:** data is `emoji-en.json` (1906 emoji) generated by `scripts/make-mochi-emoji.py` from GTK 4's built-in CLDR emoji data (glyph, name, keywords, group). Decision: end-4's `Emojis` service data (fuzzel-emoji.sh) runs names and keywords together with no separator, so it can't give the preview row a name; GTK's data has the same emoji with clean names and groups. Skin-tone placeholders stripped, hair components skipped.
  - Search: every word must start a word of the name or keywords; exact name first, then whole-word name matches (shortest first, so "heart" -> red heart), then prefixes, then keyword-only. Category chips recent / smileys / people / nature / food / travel / activities / objects / symbols / flags (scroll sideways), 8-column grid of 30px Noto Color Emoji, dough cells, selected = butter + ink border, preview row with the name, Enter copies (`wl-copy`) and closes. Recent (32) in `~/.local/state/mochi/emoji-recent.json`; opens on recent when it has entries, else smileys.
- Tokens added to `Mochi.qml`: `monoFont` ("JetBrainsMono Nerd Font"), `emojiFont` ("Noto Color Emoji").
- Verified: copied three texts + a 1248x695 screenshot -> all four listed newest first, image thumbnail shown; Ctrl+P pinned a row, restarted `qs`, still pinned and first; search "github" + Enter copied the top match; Shift+Delete removed an entry from cliphist; emoji tab screenshot matches N03, "heart" -> red heart first, Enter copied ❤️ and closed; pasted it with Ctrl+V into a throwaway kitty on workspace 9 and read it back (`❤️`). Super+V / Super+. globals dispatched through Hyprland open the right tab; Tab / Ctrl+Tab / Shift+Tab switch; Esc closes; apps tab unchanged (`= 24*7` -> 168). `qs log` clean, configerrors empty.
- Test data removed afterwards (test clipboard rows, pin, emoji recent); clipboard set back to the last item before the test.
- Not working: Ctrl+Shift+Tab never reaches the launcher (key events logged: Ctrl+Tab and Shift+Tab arrive, Ctrl+Shift+Tab doesn't; no Hyprland bind on it). Shift+Tab covers "previous tab".

### V2 follow-up (verified where possible)
- Esc closes quick settings and the notification centre (opened by IPC, Escape via wtype, layer gone). The click handlers flip the same state as the IPC toggle. Removed a duplicated line in the clock click handler.
- Real mouse clicks on the status line / clock: **skipped**, you were using the mouse at the time (pointer moving, focus changed to System Monitor). See "Skipped for safety".

### V finish (done)
- README: dashboard replaces the old top-bar line; taskbar/quick settings/notification centre click targets; launcher tabs (Super / Super+V / Super+.).
- `packages/pacman.txt` and `packages/aur.txt`: refreshed, no changes.
- `gitleaks detect` (history) and `--no-git` (working tree): no leaks.
- Final check: configerrors empty, `qs log` has nothing from Mochi files, Alt+F4 / Super+D / Ctrl+Alt+T / Alt+Tab / Super+H / Super+V / Super+. binds present, kitty Ctrl+C/V maps present, clock `h:mm ap`.
- `mochi-root.sh` unchanged this round: no need to run it again.

## MOCHI-V3.md

### V3-1. Free disk space + remove KDE Plasma (script written and dry-run tested, NOT run)
- **Measured (read-only):** `/` 98G, 87G used, **6.1G free** (not 23G any more). `/timeshift` 42G: snapshots "before caelestia" (12-02, 23G unique), "before end-4" (12-04 09:46, 6.6G unique), "before mochi root" (12-04 21:59, 13G base). pacman cache 4.8G (`paccache -dk1`: 1.93 GiB, `-duk0`: 22 MiB), `~/.cache/paru` 1.2G, `~/.cache/yay` 245M, journal 102M, coredumps 65M, 25 orphans 931 MiB. Home: `~/dots-hyprland` 2.9G, `~/config-backup-before-caelestia` 88M, `~/grub2-themes` 69M, `~/pre-end4-backup` 188K, `~/ii-original-dots-backup` 60K, `~/.local/state/caelestia` 2.1M. No Caelestia packages, no `~/.config/caelestia` or `~/.local/share/caelestia`, no Docker. `timeshift --list` needs root, so snapshot sizes come from `du`.
- **Not touched, just noted:** `~/.config/Claude` is 13G (Claude Desktop data), `~/.var/app/com.google.Chrome` 1.1G. Not on the brief's list.
- **References checked** (grep of ~/.config, ~/.local, Hyprland config, fish, systemd, end-4 venv path): only URLs/comments ("dots-hyprland" in end-4 links, "caelestia" in GPL credits) and a stale Dolphin session entry. `~/dots-hyprland` is clean and on commit 21733c3c, the same one squashed into `~/dotfiles/shell`. GRUB's theme is in `/usr/share/grub/themes/vimix`, not `~/grub2-themes`.
- **KDE removal list** (dry run with `pacman -Rs --print`, iterated until no kept package breaks, then re-run against a scratch copy of the pacman DB with KEEP marked explicit): 32 targets -> **73 packages, ~737 MiB**. No KEEP package in it.
  - `plasma-workspace`, `kwin`, `libplasma`, `kdecoration`, `plasma-activities`, `kpipewire`, `kwayland` etc. **stay**: `xdg-desktop-portal-kde` (your `hyprland-portals.conf` uses the KDE file chooser), `plasma-nm`, `bluedevil`, `systemsettings`, `kio-extras`, `breeze` and `darkly-bin` need them. So the Plasma session file stays but has no desktop shell; the Mochi SDDM theme hides its button (below).
  - KEEP additions found while checking: `plasma-integration` (`QT_QPA_PLATFORMTHEME=kde` in env.lua), `bluedevil`/`plasma-nm`/`systemsettings`/`kde-cli-tools` (end-4's `kcmshell6` buttons, `illogical-impulse-kde` deps), `plasma-systemmonitor` (end-4 task manager, in use), **`flatpak`** (Chrome, Brave, Spotify are flatpaks; it was only a dependency of Discover and would have gone), `kde-gtk-config` + `xsettingsd` (running, feeds GTK settings to XWayland), `kimageformats` (Dolphin thumbnails), `breeze-cursors` (GTK cursor theme), `python-pillow` (the rEFInd theme generators import PIL), `ark` (Dolphin "extract here"), `kirigami`/`kdialog`/`syntax-highlighting` (Quickshell deps). Dropped from KEEP: `breeze-gtk` (GTK theme is adw-gtk3).
  - Removed on purpose: konsole, kate, discover, spectacle, plasma-desktop, plasma-meta, plasma-login-manager (SDDM is the display manager), powerdevil, kwallet-pam (PAM lines are `-auth`/`-session`, so a missing module is skipped and login keeps working), oxygen, plasma-pa, print-manager, qt6-webengine and the other deps only they used.
- **Orphans:** all 25 can go except `python-pillow`. No `~/.cargo`/`~/go` (rust, go unused); `foot` only appears in Hyprland's swallow regex; polkit-gnome isn't running.
- **`scripts/mochi-cleanup.sh`** (root, `set -euo pipefail`): 1 Timeshift snapshot "before mochi cleanup" (aborts on failure) -> 2 plan with sizes + one `y/N` -> 3 marks KEEP as explicitly installed, re-checks the `-Rs --print` list against KEEP (refuses if any), saves names to `~/.local/share/mochi/backup/removed-packages-<date>.txt` -> 4 `pacman -Rns --noconfirm` + refreshes the installed SDDM theme and hides the "kde plasma" button when plasma-desktop is gone -> 5 orphans (KEEP filtered at runtime, added to the list) -> 6 `paccache -rk1`/`-ruk0`, paru/yay caches, journal 200M, `flatpak uninstall --unused` (system + user), coredumps, `~/.cache/*` except quickshell, mochi, **cliphist** (clipboard history db) and uv (end-4's venv) -> 7 old folders as the user (only real dirs inside home) -> 8 deletes every snapshot except the new one (skipped if it can't tell which is new) -> 9 `df` before/after + freed.
- **`scripts/mochi-cleanup-undo.sh`:** reinstalls the saved list with pacman (repo packages; prints a `paru` line for the 4 AUR/debug ones), shows the plasma button again, points to `timeshift --restore` for the rest. Home folders and caches can't come back (said in the plan printout too).
- **SDDM theme:** single session button now fills the row (`Main.qml`). `mochi-root.sh` applies the same "hide plasma when plasma-desktop is gone" rule after copying the theme, so re-running it never brings the button back. Verified with `sddm-greeter-qt6 --test-mode`: hyprland only (full width) and hyprland + kde plasma (unchanged).
- **Verified:** full walkthrough with every changing command replaced by a print stub (answer "y"): plan prints with sizes, KEEP guard refuses when protection is missing, list saved (97 names), all 9 steps in order, snapshot deletion only after the new one exists. `bash -n` clean on all three scripts.
- **Expected space:** about **35 GB** right away (old snapshots ~30G, pacman cache ~2G, paru/yay 1.5G, dots-hyprland + old folders ~3G, caches/coredumps ~0.3G). The KDE packages and orphans (~1.7G) stay inside the new snapshot until you delete it.

### V3-2. Day/night wallpaper (done, verified)
- `home/mochi/.local/share/mochi/wallpaper-night.png` (provided) + new `wallpaper-night-desktop.png`: the night image has the big sleeping mochi bottom-right, right where the live mascot sits, so (like the day `wallpaper-desktop.png`) the desktop uses a copy with it painted out. New `scripts/make-mochi-desktop-wallpaper.py` does that from the image's own 12px dot pattern; run on `wallpaper.png` it reproduces the existing `wallpaper-desktop.png` pixel for pixel (diff bbox None), and the night copy has no ink pixels left in that corner. `home/mochi` restowed.
- `modules/mochi/MochiDayNight.qml` (singleton, started from `MochiDesktop.qml`): checks on start, every minute and whenever Weather data changes. Day = sunrise..sunset from end-4's `Weather` (wttr.in astronomy, today 6:37 / 18:02), fallback 06:30 / 18:30 when weather has nothing. Sets `Config.options.background.wallpaperPath` to `wallpaper-desktop.png` / `wallpaper-night-desktop.png`, **only** when the current wallpaper is one of the four Mochi files. IPC `mochiDayNight check|status`.
- Transition: end-4's Background has none for a wallpaper change (only size animations), so it just swaps. Matugen stays off (`enableAppsAndShell: false`); setting `wallpaperPath` doesn't run end-4's switchwall (only its picker does). `colors.json` untouched.
- `mochi-apply`: when it falls back to a Mochi wallpaper (none set, or a Mochi one set) it picks day/night by the clock (06:30-18:30); a wallpaper picked in end-4's picker is kept.
- Verified with a temporary fake-time IPC (removed afterwards, `grep` finds no trace): 12:00 -> day, 6:36 -> night, 6:37 -> day, 18:01 -> day, 18:02 -> night; screenshots of both on an empty workspace with the clock and mascot on top: all readable on the night one. A non-Mochi wallpaper stayed untouched through a faked switch. `mochi-apply` at 22:2x chose the night wallpaper. `qs log` clean, configerrors empty.

### V3-3. GitHub contributions card (done, verified)
- `modules/mochi/MochiGithub.qml` (data singleton): `curl` of `https://github.com/users/priyansh10ff/contributions` from a `Process` (no token, no API). Parses each `<td data-date data-level>` plus its `<tool-tip>` count, and the total from the "N contributions in the last year" heading. Cache `~/.cache/mochi/github.json` (the cleanup script keeps `~/.cache/mochi`), loaded at start so the card fills before the network answers. Refresh every 30 min; after a failed fetch it keeps the old data and retries every 2 min; also refetches 5 s after end-4's `Network` service goes back online. Streak = consecutive days with level > 0 ending today (or yesterday if today has none yet). IPC `mochiGithub refresh|status`.
- `modules/mochi/desktop/MochiGithubCard.qml` (N04, board sizes x desktop scale): paper `MochiCard`, 3px ink border, radius 28, 8px hard shadow, Fredoka. Header "github · priyansh10ff" (+ "· updated Xh ago" when the data is stale or the last fetch failed), butter "N day streak" chip, dough "N this year" chip. 53x7 heatmap, 10px cells, 2px gaps, levels #efe0d4 / #ffd9d0 / #ffb3a7 / #f08f7f / #d9604f, Sunday-first weeks like GitHub. Month labels under it at the column where each month starts (at least 8 columns apart, as on the board), less->more legend right. Hovering a cell outlines it and shows a Mochi tooltip "11 contributions · 4 dec"; clicking the card opens github.com/priyansh10ff (`xdg-open`).
- Placement: first centred below the clock row; moved in the scale round below (left-aligned with the clock, ~58% down). The desktop layer stays click-through everywhere except the card (`mask: Region { item: githubCard }`).
- Verified: numbers match the page parsed separately in Python (370 days, sum of tooltip counts 831 = heading 831, 4 dec = 11 contributions at level 2, streak 1 because 3 dec is 0); screenshot on the night wallpaper; tooltip text/style checked with a temporarily forced hover (the warped cursor and your real mouse fought, see below), all debug code removed; after a qs restart the cached data is there within 1 s and the fresh fetch replaces it ~1.5 s later. `qs log`: only end-4's own two old warnings (Translation C.json, ToolbarTabBar), nothing from Mochi.
- Not tested live: the offline "updated Xh ago" path (I can't take the network down without sudo); the logic is the same timestamp the cache stores.
- Note: you were using the mouse while I tested, so hover was checked with a forced cell rather than by pointing. Worth one real hover over a cell.

### V3 finish
- README: cleanup scripts in the layout table and an optional "disk cleanup" block under Install; desktop line mentions the GitHub card and day/night wallpaper.
- `packages/pacman.txt` re-exported (`kvantum` was missing). Both lists will shrink once `mochi-cleanup.sh` runs; re-export them then (`pacman -Qqen`, `pacman -Qqem`).
- gitleaks: no leaks (all commits). `hyprctl configerrors` empty. `.prismor` untouched.

### Scale 1.25, "up next" removed, GitHub card moved (done, verified)
- `custom/general.lua`: `hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.25 })` after end-4's `scale = 1` rule (custom loads later, so it wins) and `xwayland.force_zero_scaling = true` (end-4 already had it; kept explicit). Logical screen is now 2048x1280. No `monitors.lua` (nwg-displays) exists to override it. Scale stayed 1.25 through `deploy-shell`, `mochi-apply` (it runs `hyprctl reload`) and another `hyprctl reload`; configerrors empty.
- "up next" removed: the card, its `UpRow` component, the `upnext.json` reader and its time helpers in `MochiDesktop.qml` (it had no separate loader; the unused Layouts/Io imports went too), and the example `~/.local/share/mochi/upnext.json` (`git rm`; it's still in history). Mentions dropped from MOCHI.md, README and this log.
- GitHub card: `x` = the clock column's `x` (80/1440 of the width), `y` = 58% of the height, clamped so it stays 40px above the wallpaper's bottom-left mochis (their tops are at 85.4% of the height in both wallpapers), 40px above the taskbar pill (64 + 22px gap), and never above the clock. On 2048x1280: x 114-1081, y 742-1015 incl. shadow; ~78px above the mochis, ~180px above the taskbar, ~430px left of the mascot.
- Checked at 1.25 with screenshots: desktop (clock, GitHub card, mascot), taskbar (auto-hide briefly turned off in config.json for the shot, file restored byte for byte), dashboard. `qs log`: nothing new (only end-4's two old warnings).

## Next (in order)
- Nothing left in MOCHI-V3.md. You: run `sudo bash ~/dotfiles/scripts/mochi-cleanup.sh`, reboot, check login, then re-export `packages/*.txt`.

## Decisions taken

- Backups of files Mochi replaces go to `~/.local/share/mochi/backup/2026-12-04/`. That folder is a stow symlink into the repo, so `home/mochi/.local/share/mochi/backup/` is in `.gitignore`.

- Launcher replaces end-4's whole overview, so the workspace-thumbnail grid is gone; right-click on the workspace dots opens the launcher (the brief maps "overview" to the launcher). Alt+Tab (phase 3) covers window switching.
- Mascot art is rendered from the boards' own SVG markup (Qt SVG via data URIs), so it matches K10 exactly.
- Fish "oops" hook writes a timestamp into `~/.local/state/mochi/oops` (a content write, so the file watcher fires reliably). It also looks through `sudo`/`env` prefixes and ignores exit 130 (Ctrl+C).

- Status line opens quick settings; the clock opens the notification centre (K04 shows the clock highlighted with the centre open). Both close each other.
- Toasts sit top-left (left 80, top 60) as on K04.
- Charge limit: the panel shows the live sysfs value (currently 100%). `mochi-root.sh` installs a udev rule that sets `charge_control_end_threshold` to 80, so it reads "charge limit 80%" after reboot.
- The shell failed to load once during this work (a missing `import Quickshell.Hyprland`), fixed within a minute. While it was down `kded6` got started by D-Bus activation and end-4's ConflictKiller briefly ran its kill dialog. I did not kill kded6 (not mine); if the tray misbehaves, log out/in or accept end-4's dialog.

- Desktop wallpaper: the phase-1 wallpaper has a static sleeping mochi exactly where K01 puts the live mascot. `wallpaper-desktop.png` is the same image with that mochi patched out (copied from its own 12px dot pattern; verified no ink pixels remain). `mochi-apply` now uses it unless you picked another wallpaper. The original stays in the repo.

- Boot to Windows sudoers rule is narrower than the brief's `efibootmgr -n *`: in sudoers `*` also matches extra flags (e.g. `-B` deletes entries), so the rule only allows `/usr/bin/efibootmgr -n [0-9A-F][0-9A-F][0-9A-F][0-9A-F]`.
- Power menu has six tiles: the board's five plus "windows", since the brief asks for a boot-to-Windows button.

## Skipped for safety
- V3 Task 1: nothing deleted or uninstalled by me; all of it is in `scripts/mochi-cleanup.sh` for you to run. `~/.config/Claude` (13G) left alone (not on the list).
- V2 click test with the real mouse (status line / clock, second click): you were using the mouse, so synthetic clicks would have fought you. Checked the handlers in code, the IPC toggles and Esc instead.
- Locking the real session to test the lock screen: a live class was on screen. Tested the same surface through the `mochiLockPreview` overlay instead.
- Clicking through the taskbar (launch, middle-click, workspace dots, Super-hold) and holding Alt for Alt+Tab with injected keys: would have disrupted the class. Verified via IPC, `hyprctl binds` and screenshots.
- Running anything as root: everything root-level is in `scripts/mochi-root.sh`, not run. SDDM, rEFInd, the boot-to-Windows tile and the 80% charge limit only take effect after you run it and reboot.
- kded6 was started by D-Bus once while qs was down and end-4's conflict dialog flashed; left alone (nothing killed).

## Commit messages (one per finished part)

- `Fix Mochi taskbar: edge hover mask, stay open with tray menus, restore minimized windows`
- `Restyle shared controls to Mochi K11: switch, slider, radio, checkbox, buttons, tooltip, input, hard shadows`
- `Add Mochi launcher (K02) with pinned apps, recent files and quick maths; add mascot art and mood service`
- `Add Mochi quick settings, notification centre, toasts and volume/brightness pop-up (K03/K04)`
- `Fix GTK success colours in Mochi render.py`
- `Add Mochi desktop widgets (K01): clock, weather, mood-driven mascot and fish oops hook`
- `Add Mochi power menu (K06) with boot-to-Windows helper`
- `Add Mochi Alt+Tab window switcher (K05)`
- `Add Mochi lock screen (K07) on top of end-4's lock logic`
- `Add Mochi SDDM login theme (K08)`
- `Add Mochi rEFInd theme generator (K09) and point refind.conf at it`
- `Add Mochi VS Code colour theme (K12)`
- `Add mochi-root.sh and mochi-root-undo.sh for all root steps`
- `Add README screenshots and install steps; refresh package lists`
- `Centre the Mochi taskbar pill from the window width and keep it on screen at any width`
- `Add Mochi top bar (window title, media, resources, gpu chip) that slides down from the top edge`
- `Add Mochi icon theme and Kvantum theme for Dolphin and other Qt apps (K12)`
- `Add Mochi clipboard and emoji tabs to the launcher (N03) with pins, image thumbnails and CLDR emoji names`
- `Update README and progress log for the Mochi V2 round`
- `Add mochi-cleanup.sh (KDE Plasma removal, caches, old folders, old snapshots) with undo; hide the plasma session in the Mochi SDDM theme once Plasma is gone`
- `Add Mochi day/night wallpaper switch (sunrise/sunset from weather) with a night desktop wallpaper`
- `Add N04 GitHub contributions card to the Mochi desktop (cached heatmap, streak, tooltips)`
- `Update README, package list and progress log for the Mochi V3 round`
- `Set screen scale to 1.25, remove the up next widget, move the GitHub card under the clock`
