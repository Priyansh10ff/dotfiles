# MOCHI-V2.md: next round for Claude Code

Do everything below **end to end, without asking Priyansh anything**.

**All rules in `MOCHI.md` apply**, especially **"Safety rules"** (highest priority) and **"How to work"**:
- verify every part (configerrors, `qs log`, screenshot vs board, behaviour, Windows shortcuts)
- keep `MOCHI-PROGRESS.md` updated
- never commit; give one single-line commit message per task
- root steps go into `scripts/mochi-root.sh` (+ undo)

**New design boards** are in `docs/mochi-kit/`: `N01-TopBar.dc.html` (top dashboard), `N02-ClickMap.dc.html` and `N03-Clipboard.dc.html`. Read their markup. The boards are the visual truth; use the Mochi tokens and the `Mochi.qml` singleton.

**Out of scope:** `N04-DesktopStats` (GitHub/chess/LeetCode widgets) was skipped by Priyansh. Do **not** build it.

## Task 0: check the previous round

Open `MOCHI-PROGRESS.md` and check that every task in `MOCHI-NEXT.md` is done and verified:
- taskbar centred
- Mochi icon theme
- Mochi Kvantum for Dolphin

Finish anything that isn't. The small top-bar pill from MOCHI-NEXT Task 2 gets **replaced** by Task 1 below.

## Task 1: top-centre hover dashboard (board N01)

This replaces the MOCHI-NEXT top bar pill. Remove that pill's loader and its `modules/mochi/topbar/` code (you created it, and it's in git) and build `modules/mochi/dashboard/`. Load it from `panelFamilies/IllogicalImpulseFamily.qml` with a `// Mochi:` comment.

### Trigger and behaviour

- **Handle.** A small accent tab at the top centre of the screen: about 220×10px, ink border, no top border. It's always visible.
- **Open.** Hovering the handle (or an invisible hover zone about 400×6px around it) opens the dashboard.
- **Close.** It closes about 300ms after the mouse leaves both the handle and the box, and Esc closes it too.
- **Placement.** The dashboard is one box, about 900px wide, centred, 12px below the top edge. Paper fill, 3px ink border, radius 30, `0 8px 0 ink` hard shadow. It drops down with the same animation as the taskbar.
- **Layer.** Overlay layer with `exclusiveZone: 0`. It never pushes windows and never steals clicks when closed (mask = handle only).
- **Tabs.** A segmented tab bar: **home · media · performance · weather**. The active tab is an ink pill with paper text. Switch with click, scroll over the tab bar, or ← →. Remember the last tab while the shell runs.
- **Shortcut.** Add **Super+W** to toggle it. Check first that it doesn't clash with an existing bind; if it does, choose a free Super combo and log it.

### Tab content

1. **home**
   - Profile row (butter card): the **Arch logo** (see Task 2), "priyansh", "rog-arch · up Xh Ym".
   - Big clock `h:mm` with "pm" in `#e07a6a`, and the date.
   - Calendar card: month grid with ‹ › navigation; today is an ink pill.
   - Two chips: weather (temp + condition) and media (♪ track title, ellipsized).
2. **media**
   - **Source:** use end-4's MPRIS service (`MprisController`/`Mpris`).
   - **Vinyl.** An ink disc with grooves and the album art in the centre label (accent fallback). It **spins only while playing**.
   - **Track info.** A source chip ("spotify · playing"), the title (big), and "artist · album".
   - **Visualizer.** 12 rounded bars in accent/butter/mint/sky. If end-4's cava setup (`scripts/cava`) works, drive the bars from it, but only while the dashboard is open and the media tab is visible. Stop cava otherwise. Fallback: a gentle animation while playing, still when paused.
   - **Controls.** Progress bar (ink fill in an ink-bordered track) with elapsed and total time, click to seek if the player supports it. Prev, play/pause (big accent circle with shadow) and next.
   - **No player:** show a sleepy mochi with "nothing playing".
3. **performance**
   - **Four ring cards:**
     - **cpu:** % plus temperature and frequency where readable without root.
     - **intel gpu:** usage if there's a non-root source (for example `gt_busy_percent`/`gt_cur_freq_mhz` in `/sys/class/drm/card*/device/` or the xe equivalent). Otherwise show the frequency only, and log it.
     - **nvidia gpu:** read `/sys/bus/pci/devices/0000:02:00.0/power/runtime_status`. `suspended` = dashed ring, "asleep · saving battery". `active` = ring, plus usage/power from `nvidia-smi`, **only while it's already active**. Never call nvidia-smi while it's suspended.
     - **memory:** used / total.
   - **Battery card (mint):** %, charging state and time, the charge limit from `/sys/class/power_supply/BAT*/charge_control_end_threshold` if present, and watts.
   - **Storage card:** root partition used / total, and swap (zram).
   - **Chips:** power profile (power-profiles-daemon), fan/profile from `asusctl` if it responds without root (skip it if not), and network ↓/↑ from `/proc/net/dev` deltas.
   - **Polling:** only while this tab is visible, every 2s. Nothing polls when the dashboard is closed.
4. **weather**
   - Uses end-4's `Weather` service and its configured location.
   - Big sun/cloud/rain icon (draw simple ink-outlined icons in QML/SVG, not emoji), the temperature, and "condition · feels like · city".
   - Chips: humidity, wind, sunset.
   - Next 6 hours and next 5 days (high/low).
   - If the service doesn't expose hourly/daily data, extend it using the same provider and endpoint it already uses, and log what you changed.

## Task 2: Arch logo and taskbar click targets (board N02)

1. **Arch logo** in three places:
   - the taskbar launcher button (replaces "m")
   - the quick settings avatar (replaces "p")
   - the dashboard home profile

   Use the system's own icon: `Quickshell.iconPath("distributor-logo-archlinux")`, falling back to `archlinux-logo`, `archlinux`, then `/usr/share/pixmaps/archlinux-logo.svg` / `.png`. Don't draw the logo yourself. Size it to fit inside the circle.
2. **Separate panels, Windows-style:**
   - **Status** ("wifi · vol · battery") opens **quick settings only**: toggles, sliders, media, battery. No notifications.
   - **Clock** (with its count) opens **notifications + calendar**: a new panel or a split of end-4's `sidebarRight`. Notification list, clear all, the mini calendar from K04, and the DND line.
   - Both panels are anchored bottom-right, above the taskbar, in Mochi style.
   - **Shortcuts:** **Super+A** opens quick settings and **Super+N** opens notifications, like Windows. Check for clashes first; if one exists, keep the end-4 bind and log it.
3. **Verify** each click opens the right panel, and that a second click or Esc closes it.

## Task 3: clipboard and emoji (board N03)

Priyansh's Super+V (clipboard) and Super+. (emoji) don't work.

1. **Root cause first.**
   - The Mochi launcher (K02) probably replaced end-4's overview search and lost its clipboard (`search.prefix.clipboard`) and emoji (`search.prefix.emojis`) modes.
   - Also check that `cliphist` and `wl-clipboard` are installed. If either is missing, add it to `mochi-root.sh` and note it.
   - Check that end-4's `wl-paste --watch cliphist store` execs are running.
   - Check that the Super+V / Super+Period binds reach `quickshell:overviewClipboardToggle` / `overviewEmojiToggle`.
2. **Build the launcher tabs** "apps · clipboard · emoji", as in N03:
   - **clipboard**
     - search pill
     - newest first
     - text rows (monospace for code-like text), image rows with a thumbnail
     - "pinned" chip on pinned items
     - **Enter** copies, **Shift+Delete** removes the entry (via cliphist), **Ctrl+P** pins/unpins
     - cliphist has no pins, so store them in `~/.local/state/mochi/clip-pins.json` and show pinned items first
   - **emoji**
     - search pill and category chips (recent, smileys, people, nature, food, symbols, …)
     - 8-column grid, with the selected cell in butter with an ink border
     - a preview row (emoji + name), **Enter** copies and closes
     - "recent" persists in `~/.local/state/mochi/emoji-recent.json`
     - use end-4's `Emojis` service for the data
3. **Shortcuts:** **Super+V** opens the launcher on the clipboard tab, **Super+.** on the emoji tab, and Super alone opens it on apps. Tab or Ctrl+Tab switches tabs.
4. **Verify:**
   - copy three things and check they appear
   - copy an image (a screenshot) and check its thumbnail
   - pin one item, restart qs, check it's still pinned
   - pick an emoji and paste it into kitty

## Finish

- Update `MOCHI-PROGRESS.md` and `README.md`. Refresh `packages/*.txt`.
- **Final short message to Priyansh:**
  - what changed
  - anything skipped and why
  - one commit message per task
  - whether to run `sudo bash ~/dotfiles/scripts/mochi-root.sh` again (only if it changed)
