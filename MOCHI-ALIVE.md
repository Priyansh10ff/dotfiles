# MOCHI-ALIVE.md: nine "alive" features for Claude Code

Build all nine features below **end to end, without asking Priyansh anything**.

**All rules in `MOCHI.md` apply**, especially **"Safety rules"** (highest priority) and **"How to work"**:
- verify every part (configerrors, `qs log`, screenshot vs board, behaviour, Windows shortcuts)
- keep `MOCHI-PROGRESS.md` updated
- never commit; give one single-line commit message per feature
- root steps go into scripts with an undo; you never run them

**Boards** (the visual truth): `docs/mochi-kit/A01` to `A09` (`*.dc.html`). Read their markup, including the CSS keyframes, which show the intended motion. Use the Mochi tokens and the `Mochi.qml` singleton.

**Before starting:** finish anything half-done from earlier briefs so the shell isn't broken.

## Ground rules for this round

- **Settings file.** Every feature gets an on/off switch in `~/.config/mochi/config.json` (stow package `home/mochi`), read by a small `MochiConfig` singleton. Default is on. Don't add keys to end-4's `config.json`.
- **Performance budget.**
  - Measure `qs` CPU at idle before you start and after each feature (`top -b -n 5 -p $(pgrep -x qs)`).
  - Idle average must stay within about 2 percentage points of the starting number.
  - Animations run only while visible.
  - Everything pauses in fullscreen, when the screen is locked (except the lock screen itself), and on the power-saver profile.
- **Never wake the NVIDIA GPU.** After each feature, check that `/sys/bus/pci/devices/0000:02:00.0/power/runtime_status` still reaches `suspended` at idle.
- **Scale.** Priyansh runs a fractional monitor scale. Use screen-relative sizes and verify at his real scale.
- **Order** (later ones depend on earlier ones): A05 → A07 → A01 → A02 → A03 → A04 → A08 → A09 → A06.

## A05: squishy windows (Hyprland config only)

In `custom/mochi.lua`, define bounce curves with `hl.curve` and set `hl.animation` leaves:

- **windowsIn:** `popin` from about 80% with an overshoot bezier (settles after going slightly too big). About 0.25s.
- **windowsOut:** squish away. Try the `gnomed` style if this Hyprland has it (check `configerrors`); otherwise `popin 80%` plus a fast fade.
- **windowsMove**, **workspaces** (`slide` with one small overshoot bounce) and **layers** (panels pop in): same family of curves.
- Nothing longer than 0.3s.
- **No wobble while dragging.** It isn't possible on this Hyprland. Don't install plugins for it.
- **Verify** by opening and closing kitty and switching workspaces. Check for no errors, and that it feels fast.

## A07: workspace flavours

Accent per workspace, cycling every four:

| Workspace | Flavour | Accent |
|---|---|---|
| 1 | peach | `#ffb3a7` |
| 2 | custard | `#ffd66b` |
| 3 | matcha | `#a8d8b9` |
| 4 | blueberry | `#9cc7f0` |

- **Mochi components.** Make `Mochi.accent` a live property that follows the focused monitor's active workspace, with a 300ms colour animation. Everything Mochi already binds to it follows: launcher button, sliders, selection, the dashboard handle, the mascot's blush.
- **End-4 widgets.** Also update the matching `Appearance.m3colors` accent roles (primary container and the like) **at runtime in memory**, so end-4's widgets follow. Don't rewrite `colors.json`.
- **Wallpaper.** The live wallpaper (A04) takes a very slight tint from the flavour.
- **Never changes:** paper, ink, dough, fonts, layout.
- **Limitation.** hyprbars button colours are global, so the title-bar close button stays peach. GTK and Qt apps also stay peach. Log this; don't hack around it.
- **Verify** with screenshots of workspaces 1–4.

## A01: living mochi (desktop mascot reactions)

Extend the existing mascot widget.

**Mood rule change:** mochi is now **awake by default and sleeps only when Priyansh is idle**, not whenever the GPU is suspended. GPU state stays visible through the caption ("gpu is napping" / "gpu is awake") and the headband when it's active.

**Priority, highest first:**
1. oh! (notification)
2. oops (failed command)
3. hungry (battery under 15%)
4. happy snack (charging just started, 5s)
5. dizzy
6. dancing
7. locked in (GPU active)
8. yawn / nap
9. watching the cursor (baseline)

**Reactions:**
- **Watches the cursor.**
  - Pupils shift up to about 7px toward the pointer.
  - Get the pointer position the cheapest way available (Quickshell/Hyprland API if there is one, otherwise `hyprctl cursorpos` at **no more than 8 Hz**), and only while the mascot is actually visible.
  - When the pointer hovers over mochi, it looks away shyly.
- **Dances to music.**
  - While any MPRIS player is playing, mochi squishes (scale 1.06 × 0.9 and back).
  - Use beat/level data from end-4's cava setup if it's already running for the dashboard. Otherwise use a steady 120 bpm bop.
  - Small ♪ ♫ glyphs float up. These are text glyphs, not emoji.
- **Gets dizzy.**
  - Detect a window shake: a window being dragged reverses horizontal direction 4 or more times within 1s (from Hyprland window-move events/positions).
  - Spiral eyes, wavy mouth, a ±6° wobble for 3s.
  - If shake detection isn't reliable without heavy polling, skip this reaction and log it.
- **Yawns, then naps.** Driven by end-4's idle service / hypridle: 3 minutes idle → one yawn; 10 minutes → asleep with "z z" until input.
- **Hides in fullscreen.** When the active workspace has a fullscreen window, mochi sinks down so only the top peeks out. It returns when fullscreen ends.
- **Click-through.** The mascot never takes mouse input.

## A02: bongo mochi

- **Keystroke counting only.**
  - Write a tiny helper (`home/mochi/.local/bin/mochi-keycount`, Python + evdev or similar) that reads keyboard devices from `/dev/input`.
  - It prints **only "a key was pressed" ticks**. No key codes, nothing stored, nothing logged.
  - Run it from a Quickshell `Process`.
  - It needs the `input` group. Check `groups`; end-4's setup usually adds it. If Priyansh isn't in it, add `usermod -aG input priyansh` to `scripts/mochi-root.sh` (with undo), and keep the feature dormant until the group exists.
- **Where it shows.**
  - The taskbar auto-hides, so the board's "on the pill" spot would rarely be seen.
  - Instead: a small bongo mochi (about 90px) rises from the **bottom-right screen corner** on the overlay layer while typing, and sinks 2s after the last key.
  - Click-through. Hidden in fullscreen and on the lock screen.
- **Motion.** Left and right paws alternate, one tap per key press.
- **Speed.** Rolling 5s window, wpm = presses ÷ 5 per minute.
  - Chip is mint under 100.
  - At 100 or above, the chip turns accent and mochi gets wide eyes, an "o" mouth and a sweat drop.
- **Verify** the helper's output contains no key identity, and its CPU use is about 0 when not typing.

## A03: dynamic island

Extend the top-centre dashboard handle (`modules/mochi/dashboard`). The handle becomes an island that grows from the top edge for live events, then shrinks back. Hovering it in any state still drops the full dashboard.

**Priority when several are active:** recording > charging > download > music. Volume/brightness flashes over anything for 1.5s.

| State | Trigger | Shows |
|---|---|---|
| resting | nothing active | the small accent tab |
| music | an MPRIS player is playing | spinning mini disc, title (ellipsized), 5 live bars |
| charging | AC plugged in | bolt, "82% · charging", mini battery; for 4s |
| recording | end-4's screen recorder is running (detect its process or script) | blinking red dot, elapsed time, stop button that stops the recording |
| download | new `*.crdownload` / `*.part` files in `~/Downloads`; Dolphin copies via KDE's job DBus only if that's simple | "downloading · name", with progress only if it's really known |
| volume / brightness | end-4's OSD signals | icon, bar, value; **replaces the old OSD pop-up**, so disable that when this is on |

- If the download or copy source can't be done cleanly, ship the island without it and log it.
- The island must never cover window title-bar buttons. It hangs from the very top edge, centred.

## A04: weather wallpaper (live)

- **Build** a `MochiWallpaper` QML scene. It's used as the background **when the current wallpaper is one of the Mochi wallpapers**; if Priyansh picks another image in end-4's picker, show that image as today.
- **Scene:** the same composition as the PNGs (three mochis along the bottom, dot texture), drawn in QML/SVG so it can change:
  - **clear · day:** dough sky, sun with slowly rotating rays, mochis awake
  - **rain / drizzle:** blue-grey tint `#dfe6ee`, two clouds, 12–15 falling drops, the big mochi under an accent umbrella
  - **cloudy / windy / fog:** tint `#ece6e2`, three drifting clouds, sleepy/flat faces
  - **clear · night:** tint `#e4e2ef`, moon, softly blinking stars, mochis asleep (matches `wallpaper-night.png`)
  - **thunder:** the rain scene plus an occasional flash and a startled face
  - rain and clouds also get night versions (night tint, no sun)
- **Data.** Condition from end-4's `Weather` service (map its condition codes). Day/night from the existing day/night logic. Flavour tint from A07.
- **Low cost.** At most about 20 animated items, simple property animations, nothing per frame in JS. Follows the pause rules above.
- Keep the static PNGs for the lock, login and boot screens and as a fallback.
- **Verify** with screenshots of each condition using a temporary debug override, then remove the override.

## A08: camera screenshot

- **Hook** into end-4's region screenshot flow (`quickshell:regionScreenshot` / `regionSelector`) without breaking Super+Shift+S or copy-to-clipboard.
- **Moment:**
  - while selecting, a small mochi holding a camera sits near the selection
  - on capture, a 150ms white flash over the captured area
  - a shutter sound from `/usr/share/sounds/freedesktop/stereo/camera-shutter.oga` if present (skip the sound otherwise; don't download any)
  - then the shot shrinks and flies to the bottom-right
- **Stack.** An overlay panel at the bottom-right with the last 5 shots as slightly rotated thumbnails and a count badge.
  - Buttons: **copy**, **save** (to `~/Pictures/Screenshots`), **edit** (open in `swappy`/`satty` if installed, hidden otherwise), **clear**.
  - It shows for 20s, then tucks into a small tab that you can hover to reopen.
- **Drag out.** Try a real drag source with `text/uri-list` so a thumbnail can be dropped into Brave, Discord or Dolphin. If Wayland drag-and-drop from a layer surface doesn't work, fall back to click-to-copy plus an "open folder" button, and log it.
- Files are saved or kept in a temp folder (`~/.cache/mochi/shots`). Clean up files older than a day.

## A09: lock screen guard

Change the Mochi lock screen (K07) so mochi guards it instead of sleeping:

- **On guard** (default): awake, flat serious mouth, a small butter padlock badge. Blinks occasionally.
- **Typing** (password field not empty): covers its eyes with two paws and peeks with one eye. Caption: "not looking, promise".
- **Wrong password:** head shake, wavy mouth, the password pill shakes and turns `#d9604f`, "nope. try again". After 3 misses: worried face.
- **Right password:** happy eyes and a bounce for **no more than 400ms**, then unlock. It must not make unlocking feel slower.
- **Calm again:** after 30s without typing, mochi dozes off under the blanket (the K07 look) until the next key.
- Never display or log anything about the password. The clock, battery/wi-fi chips and media pill stay as they are.
- **Verify** all states. Test wrong and right passwords carefully, and make sure a QML error can never leave the screen unlockable or stuck: on any error, keep end-4's own lock behaviour working.

## A06: wake-up sequence (last; includes root parts)

One story across four screens. The mochi sits in the same place on each.

1. **Boot menu (rEFInd):** update the Mochi theme generator so mochi is **asleep with "z z"** under the two tiles. The image is static. Timeout 30 and Windows as default stay.
2. **Loading splash (Plymouth), new:** a `mochi` Plymouth theme. Dough background, mochi with **one eye open**, three blinking dots.
3. **Login (SDDM):** mochi **stretches and yawns** (animated in the theme's QML). The greeting follows the time: good morning / afternoon / evening, and "up late?" after midnight.
4. **Desktop:** on session start, the mascot **waves** for about 2s, hops to its corner, and the taskbar slides up once.

**Root parts and safety:**
- Steps 1 and 3 go into the existing `scripts/mochi-root.sh` flow (with undo).
- **Step 2 goes into its own script, `scripts/mochi-splash.sh`, with `scripts/mochi-splash-undo.sh`.** Plymouth has to touch the initramfs and kernel command line, which MOCHI.md normally forbids. That exception is allowed **only inside this separate script**, which Priyansh chooses to run. It must:
  1. take a Timeshift snapshot first; abort if it fails
  2. install `plymouth` if missing
  3. back up `/etc/mkinitcpio.conf` and the ESP `refind.conf`
  4. add the `plymouth` hook in the correct position for his hook style (after `base udev`, or `systemd`); never remove or reorder other hooks
  5. add `splash` to the Arch stanza's `options` **without changing** the `root=UUID=…` part
  6. run `mkinitcpio -P` and **verify**: exit code 0, and both `/boot/initramfs-linux.img` and the fallback image exist and are non-empty. If anything fails, restore the backups and exit with a clear message.
  7. add a rEFInd `submenuentry` under Arch, "boot without splash (fallback initramfs)", so there's always a known-good way in without adding a third tile
  8. print how to undo, and that GRUB is still available from the firmware boot menu (F8/Esc)
- The undo script restores both backups, rebuilds the initramfs and verifies it the same way.
- The intel iGPU drives the panel. Don't add NVIDIA modules to early KMS for this.

## Finish

- Update `MOCHI-PROGRESS.md` and `README.md`. Refresh `packages/*.txt`.
- **Final short message to Priyansh:**
  - what was built
  - what was skipped or limited, and why
  - the idle CPU before and after
  - one commit message per feature
  - the commands to run, in order:
    1. `sudo bash ~/dotfiles/scripts/mochi-root.sh`
    2. optionally `sudo bash ~/dotfiles/scripts/mochi-splash.sh`
    3. reboot
