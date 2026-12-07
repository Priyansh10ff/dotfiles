# MOCHI-SAVER.md: the Mochi screensaver, for Claude Code

Build the screensaver below **end to end, without asking Priyansh anything**.

**All rules in `MOCHI.md` apply**, especially **"Safety rules"** (highest priority) and **"How to work"**:
- verify every part
- keep `MOCHI-PROGRESS.md` updated
- never commit; give one single-line commit message at the end

**Boards** (the visual truth): `docs/mochi-kit/S01-Playground.dc.html` (the screensaver itself) and `S02-Scenes.dc.html` (activities and rules). Read their markup and CSS keyframes for the intended look and motion.

**Before starting:** finish anything half-done from earlier briefs so the shell isn't broken.

## What it is

When Priyansh is idle, a **see-through layer** appears over his **current workspace**. His windows stay visible under a light cream tint, and a crowd of hand-drawn doodle mochis drops in and plays **on top of the real windows**: window tops are floors, window edges are walls, the bottom of the screen is the ground. Any input makes them scatter and the layer disappears.

It is **not** a separate scene or a wallpaper, and it must **not** hide the desktop.

## Build

- **Where:** `modules/mochi/saver/`, loaded from `panelFamilies/IllogicalImpulseFamily.qml` with a `// Mochi:` comment. Keep the whole thing inside a `Loader` that is **unloaded when not running**, so it costs nothing at rest.
- **Layer:** one full-screen transparent `PanelWindow` per monitor on the **overlay** layer, `exclusiveZone: 0`.
- **Tint:** a plain dough rectangle (`#f7e9de`) over the workspace. **No blur.** Strength comes from settings:

  | Setting | Opacity |
  |---|---|
  | `light` | 0.35 |
  | `medium` (default) | 0.5 |
  | `strong` | 0.8 |
  | `hide` | 1.0 |

- **Window map:** read the visible windows of each monitor's active workspace (position and size from Hyprland/end-4's `HyprlandData`), and convert to the monitor's scale.
  - **Platforms** are the uncovered top edges of windows, plus the screen's bottom edge.
  - **Walls** are window sides and screen sides.
  - With no windows, they play on the bare desktop.
  - Re-read the map if windows change while it runs.
- **They never move, resize or touch real windows.** Pushing a window is acting only.

### The mochis

- **Count:** 8 to 12 depending on screen area. Fills come from paper, butter, mint, sky and accent, always with an ink outline and blush. Sizes vary (about 70–130px at scale 1).
- **Doodle look:** hand-drawn, slightly wobbly outlines with a gentle "line boil" (2–3 slightly different outline variants cycling at about 6 fps). Don't use a heavy shader. See the `#wob` filter on the boards for the feel.
- **Each mochi is a small state machine** that picks its next activity at random, weighted, so the screen never loops:

  | Activity | What it looks like |
  |---|---|
  | wander | walks along a platform with a little hop, turns at edges |
  | look around / sit / nap | idles; naps get "z z" and slow breathing |
  | jump | arcs from one platform to another along a dashed arc |
  | **play fight** | when two meet: a sumo bump (run in, squish, bounce back), with a butter star popping at each hit; after a few bumps the loser rolls away |
  | chase | follows a butterfly along a platform |
  | push | leans on a window edge and "pushes" it, with a sweat drop and motion lines |
  | swing | hangs from the top screen edge on a dashed rope and swings |
  | tower | three stack up and wobble; the top one looks surprised |
  | kite | stands on the ground flying an accent kite |
  | peek | pokes in sideways from a screen edge |
  | slide | slides down the side of a window |

- **Time and weather extras** (from end-4's `Weather` and the day/night logic):
  - night: stargazing (sitting on a window looking up, a rare shooting star) and pillow fights with drifting feathers
  - raining: light rain drawn over the screen and puddle-jumping on the ground
- **Rare moments** (about once every few minutes): a trip, a sneeze, everyone looking at the same spot.

### Start and stop

- **Start** after **5 minutes** idle.
  - Prefer Quickshell's own idle monitor (ext-idle-notify) so end-4's files stay untouched. If that isn't available, add one listener to hypridle with a `# Mochi:` comment, and keep a copy in the repo.
  - Check end-4's existing idle timeouts (lock, screen off). The screensaver must start **before** them. If the first existing timeout is under 5 minutes, start at 60% of it.
- **Entrance:** the tint fades in over 0.4s, then mochis drop in one by one from the top over about 3 seconds.
- **Stop** on **any** key press, mouse move, click or touch:
  1. mochis scatter off-screen in about 0.4s
  2. the tint fades in 0.3s
  3. the Loader unloads
- **The waking input must not reach the apps underneath.** While running, the layer takes pointer input (full mask) and keyboard focus, so the click or key that wakes it is swallowed.
- **It must be impossible to get trapped behind it:**
  - `Esc` always closes it
  - `qs ipc call mochiSaver stop` always closes it
  - it closes itself when the screen turns off or the session locks
  - if anything in it errors, it unloads
- **Don't start when:**
  - the active workspace has a fullscreen window
  - an idle inhibitor is active (video, call)
  - the screen is locked
  - a screen recording or screen share is running
  - the power profile is power-saver
- **On battery:** run for 1 minute, then stop and let the normal idle flow (dim, lock, sleep) continue.
- **Preview:** add `qs ipc call mochiSaver start` and bind **Super+Alt+M** to toggle it (check for a clash first; choose another free combo and log it if there is one).

### Small extras

- **Clock pill:** a small "9:41 pm" pill in a corner, moved to a different corner every minute. Can be turned off in settings.
- **Hint:** "move the mouse to come back", shown only the first three times it ever runs.

### Settings (`~/.config/mochi/config.json`, read through `MochiConfig`)

`saver.enable` (true), `saver.startAfterSec` (300), `saver.tint` ("medium"), `saver.count` ("auto"), `saver.clock` (true), `saver.weatherExtras` (true).

## Performance

- Capped at 30 fps. Simple property animations; no per-frame JavaScript over all the mochis beyond the small state machines (tick at 10 Hz at most).
- While running on the Intel GPU, `qs` should stay under about 8% of one core. Measure it and report the number.
- At rest (unloaded) it must add nothing. Re-check idle CPU.
- **Never wakes the NVIDIA GPU.** Check `runtime_status` stays `suspended` during a run.

## Verify

1. Preview with tiled windows, a floating window, and an empty workspace. Take a screenshot of each and compare with S01.
2. Wake it with a key, with a mouse move and with a click. Confirm the app underneath received nothing, and that keyboard and mouse work normally afterwards.
3. Confirm `Esc` and the IPC stop work, and that it closes when the session locks.
4. Confirm it does not start over a fullscreen video.
5. Temporarily shorten the idle time to test the real start. Check the order against lock and screen-off, then restore 300s.
6. Check `qs log` is clean and the Windows-style shortcuts still work.

## Finish

- Update `MOCHI-PROGRESS.md` and `README.md`.
- **Final short message to Priyansh:**
  - what was built
  - anything skipped or limited
  - CPU while running
  - how to preview (Super+Alt+M)
  - how to change the tint strength
  - one commit message
