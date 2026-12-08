# MOCHI-OS-1.md: batch 1 of 3, laptop-only features

Build the three features below **end to end, without asking Priyansh anything**.

- **#1** Mochi grows up
- **#8** Sudo crown
- **#23** X-ray mode

**All rules in `MOCHI.md` apply**, especially **"Safety rules"** (highest priority) and **"How to work"**:
- verify every part (configerrors, `qs log`, screenshot vs board, behaviour, Windows shortcuts)
- keep `MOCHI-PROGRESS.md` updated
- never commit; give one single-line commit message per feature
- you never run root commands

**Boards** (the visual truth) are in `docs/mochi-kit/`: `F01-GrowsUp`, `F02-SudoCrown`, `F09-XRay` (`*.dc.html`). Read their markup. Use the Mochi tokens and the `Mochi.qml` singleton.

**Before starting:** finish anything half-done from earlier briefs so the shell isn't broken.

## Ground rules for all Mochi OS batches (1, 2 and 3)

- **Packages.** Priyansh runs `scripts/mochi-os-prep.sh` himself before each batch (it only adds packages). Check what's installed with `pacman -Qi`. If something you need is missing, work without it where you can, list it in your final message, and never install system packages yourself.
- **Python dependencies** go in a private virtualenv at `~/.local/share/mochi/venv` (user-level pip is fine there). Never `pip install` into the system.
- **Code layout.**
  - QML goes in `shell/dots/.config/quickshell/ii/modules/mochi/<feature>/`.
  - Helpers and daemons go in a new stow package, `home/mochi-os/`: `~/.local/lib/mochi/`, `~/.local/bin/mochi-*`, user systemd units in `~/.config/systemd/user/`.
- **Settings.** Every feature has an on/off switch in `~/.config/mochi/config.json` via `MochiConfig`. Default is on unless this brief says otherwise.
- **State and data** go in `~/.local/state/mochi/` and `~/.local/share/mochi/`. Nothing leaves the laptop. No telemetry, no online accounts, no API keys.
- **Performance budget.**
  - Measure `qs` idle CPU before and after each feature. It must stay within about 2 percentage points.
  - Helpers must be idle when their feature isn't visible.
  - **Never wake the NVIDIA GPU.** Check `runtime_status` stays `suspended` at idle.
- **Scale.** Priyansh uses a fractional monitor scale. Use screen-relative sizes and verify at his real scale.
- **Failure rule.** If a helper crashes, the desktop must carry on as if the feature were off. No feature may block input, login, or the shell starting.

## #1 Mochi grows up (board F01)

- **Birthday.** The install date of this system. Use the first line of `/var/log/pacman.log`; fall back to the oldest file time under `/etc` if it's unreadable. Store it once in `~/.local/state/mochi/life.json`. Age = days since then.
- **Growth.** The desktop mascot's size steps up slightly at day 30, 100 and 365 (scale 1.0 → 1.05 → 1.1 → 1.15). It must still fit its corner at his scale.
- **Milestones → wardrobe.** A small user service (`mochi-life`, runs a check every 30 minutes and at login) updates counters and unlocks items:

  | Milestone | How it's counted | Unlocks |
  |---|---|---|
  | 100 days together | age | beanie |
  | 1000 commits | total of `git rev-list --count --all` over repos found under `~/dotfiles` and `~/Projects` (cache it; no network) | headphones |
  | first all-nighter | active input between 2 and 5 am for over 90 minutes, from the existing idle service | sleepy cap |
  | 1 year | age | graduate cap |
  | birthday | `life.birthday` in `config.json`; **leave it empty by default and don't guess it** | party hat for that day |

- **Hats** are drawn as on F01 (party hat, beanie, headphones, graduate cap, sleepy cap). They sit on every mood of the mascot. The sudo crown (#8) temporarily replaces the current hat.
- **Wardrobe.** A new section on the dashboard's **home** tab: unlocked items are selectable, locked ones are shown greyed with how to earn them. The choice is saved.
- **Memory book.** One line per notable day ("day 42 · pushed your first repo"), appended to `~/.local/state/mochi/memory.jsonl`. Show the latest 20 in the dashboard.
  - Only record things from the counters above. Never record window titles, typed text, or file names.
- **Unlock moment.** A toast ("mochi earned a beanie") and the mascot does one happy bounce.

## #8 Sudo crown (board F02)

- **Detect** admin rights in use inside his session, without root. A watcher (`mochi-crown`, user service) scans `/proc` once a second for processes whose effective user is root **and** whose ancestor chain leads to a window in his Hyprland session. This covers `sudo`, `pkexec`, `su`, `doas` and their children.
  - Ignore system services, which have no session ancestor.
  - Also treat an open end-4 polkit password prompt as "admin rights being requested".
- **Map** each such process to its window by walking parent PIDs to a Hyprland client PID.
- **Show:**
  - the desktop mascot wears the gold crown (`#f2c14e`, ink outline) while any exist
  - that window gets a gold border, using a per-window property through Hyprland (don't change the global border colour). Give its hyprbars title bar the gold colour too if the dynamic `hyprbars:bar_color` rule works per window.
  - its taskbar tile gets a small crown badge
  - everything returns to normal within a second of the root process ending
- **Signal only.** No pop-ups, and it never blocks or delays the command.
- **Verify** with `sudo sleep 20` in one kitty window while another stays normal, a `pkexec` prompt, and closing the terminal mid-sudo (the crown must clear).

## #23 X-ray mode (board F09)

- **Trigger.** Hold a key to show, release to hide (bind press and release). Use **Super+X** if it's free; otherwise choose another free combo and log it. Also add `qs ipc call mochiXray toggle` for testing.
- **Overlay.** A full-screen overlay-layer window per monitor. It's click-through except for its own chips. Windows of the active workspace are redrawn as dashed, see-through outlines (use their real geometry), each labelled with:
  - its app name
  - its process tree (main process and children, with counts for repeated names like "renderer ×12")
  - total memory
- **Network wires.** On the right edge, one card per remote destination currently in use, with a dotted wire from the window that owns the connection.
  - **Source, v1, no root:** `ss -tunpH` (shows his own processes' sockets) polled once a second **only while the overlay is open**, joined to windows by PID ancestry.
  - **Names:** reverse DNS with a short timeout and a cache. Show the IP when there's no name.
  - **Country:** look it up in a **local** IP-to-country database. Use a free, no-key database (for example DB-IP "IP to Country Lite", which is CC BY: credit it in the README). Download it once to `~/.local/share/mochi/geo/` using a normal HTTPS download, and refresh it at most monthly. If the download fails, show "?" for the country and carry on.
  - **Packets.** Tiny mochis travel along a wire while that connection is actually sending or receiving (byte counters changed since the last poll). They don't have to be one per packet.
- **Unexpected destinations** are drawn in accent with a dashed alert-coloured wire:
  - a raw IP with no name
  - an unusual port (not 80, 443, 53, 22, 123 or the app's usual ones)
  - a destination this app has never used before (keep a per-app seen-list in `~/.local/state/mochi/xray-seen.json`)
- **Privacy.** Nothing is logged except that seen-list (app → destination names). No packet contents are read.
- **Leave a hook for batch 2.** Structure the data source behind one small interface, so the root helper from batch 2 can later replace `ss` polling with exact kernel events.
- **Verify:**
  - hold the key with a browser and a terminal open; names and countries are plausible
  - releasing the key removes everything
  - CPU is near zero when it's closed

## Finish

- Update `MOCHI-PROGRESS.md` and `README.md` (new stow package `mochi-os`; credit the geo database).
- **Final short message to Priyansh:**
  - what was built
  - anything skipped or limited, and why
  - idle CPU before and after
  - the keys (X-ray)
  - one commit message per feature
  - a reminder that batch 2 is in `MOCHI-OS-2.md`
