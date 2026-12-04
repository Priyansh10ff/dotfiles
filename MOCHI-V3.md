# MOCHI-V3.md: three tasks for Claude Code

Do **only these three tasks**, end to end, without asking Priyansh anything. Nothing else.

**All rules in `MOCHI.md` apply**, especially **"Safety rules"** (highest priority) and **"How to work"**:
- verify each part
- keep `MOCHI-PROGRESS.md` updated
- never commit; give one single-line commit message per task

**Before starting:** if MOCHI-V2 work is half-done, finish what's in progress first so the shell isn't left broken. Then do these.

## Task 1: free disk space safely, and remove KDE Plasma

Root is 98G with about 23G free. Priyansh wants unwanted space freed **without breaking Linux, Windows, boot, end-4 or Mochi**.

### Special permission for this task only

The Safety rules forbid package removal and deleting files you didn't create. For this task **only**, you may plan the removals below, but **you still don't run any deletion yourself**. Put every deletion into one script, `scripts/mochi-cleanup.sh`, that Priyansh runs once with sudo. This keeps everything reviewable in one place.

### 1a. Measure first (read-only, run it yourself)

- `df -h /`, `du -xh --max-depth=1 / 2>/dev/null | sort -h`, `du -sh ~/* ~/.[!.]* 2>/dev/null | sort -h`
- Timeshift snapshots: `/timeshift` on the root partition. Use `timeshift --list` if it works without root; otherwise use `du` on readable paths and note it.
- Package cache (`/var/cache/pacman/pkg`), paru/yay caches (`~/.cache/paru`, `~/.cache/yay`), `~/.cache` in general, `journalctl --disk-usage`, orphans (`pacman -Qtdq`), flatpak unused runtimes (`flatpak uninstall --unused` dry run), coredumps (`/var/lib/systemd/coredump`), Docker if present.
- Old backup folders in home: `~/config-backup-before-caelestia`, `~/pre-end4-backup`, `~/ii-original-dots-backup`.
- Leftover clones: `~/dots-hyprland` (end-4 now lives in `~/dotfiles/shell`) and `~/grub2-themes`.
- Leftovers from the Caelestia shell (packages and `~/.config/caelestia`, `~/.local/share/caelestia`, `~/.local/state/caelestia`).
- Before marking any home folder or clone for deletion, **check nothing references it**: grep `~/.config`, `~/.local`, the Hyprland config and end-4's env (`ILLOGICAL_IMPULSE_VIRTUAL_ENV`) for its path. If something does reference it, keep it and log why.

### 1b. Remove KDE Plasma (plan it with a dry run)

- Build the removal list from the Plasma packages: `plasma-meta`/`plasma` group, `plasma-desktop`, `plasma-workspace`, `kwin`, `kde-applications` bits that came with it, `discover`, `konsole`, and so on.
- Then **remove from that list everything below.** Check each one with `pacman -Qi <pkg>` → "Required By" and `pactree -r`.

**KEEP (never remove):**

| Package(s) | Why it stays |
|---|---|
| `sddm` | login manager; plus the Mochi SDDM theme and its dependencies |
| `dolphin` | his file manager; plus its dependencies (`kio`, `kio-extras`, …) |
| `kvantum`, `qt5ct`/`qt6ct` | the Mochi Qt theme setup |
| `breeze`, `breeze-icons` | the Mochi icon theme may inherit them; check its `Inherits=` |
| `kde-material-you-colors` and anything end-4 or Quickshell needs | check `shell/sdata` and end-4's dependency lists in the repo |
| `plasma-integration` | **if** `QT_QPA_PLATFORMTHEME` is `kde` anywhere in the Hyprland env |
| `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk` | screen sharing and file pickers. Keep `xdg-desktop-portal-kde` if end-4 relies on it. |
| `polkit` agents in use, `gnome-keyring`, NetworkManager, bluez, pipewire, power-profiles-daemon, asusctl | core system services |
| `qt6-*`, `kf6-*` libraries | any that are still required by a kept package (`pacman -Rns` will tell you) |

- **Dry run:** `pacman -Rns --print <list>`, read the full result, and make sure nothing from KEEP is in it. Iterate until it's clean.
- **Session entries:** after removal, SDDM must still offer the Hyprland session. Remove the "kde plasma" session button from the Mochi SDDM theme if that session file is gone (`/usr/share/wayland-sessions/plasma.desktop`). Keep the theme working either way.

### 1c. Write `scripts/mochi-cleanup.sh` (don't run it)

`set -euo pipefail`, run as root, in this order:

1. **Timeshift snapshot first** (`timeshift --create --comments "before mochi cleanup"`). Abort if it fails.
2. **Print the plan with sizes,** one line per item: what, path or packages, size freed. Then ask **one** `y/N` confirmation. Anything other than `y` exits without changes.
3. Save the list of packages about to be removed to `/home/priyansh/.local/share/mochi/backup/removed-packages-<date>.txt`, so `pacman -S --needed - < that file` can reinstall them.
4. **Remove KDE** with the verified `pacman -Rns --noconfirm <list>`.
5. **Remove orphans,** only if the orphan list doesn't contain anything from KEEP (re-check at runtime).
6. **Caches:**
   - `paccache -rk1` and `paccache -ruk0` (needs `pacman-contrib`; skip with a message if missing)
   - paru/yay caches
   - `journalctl --vacuum-size=200M`
   - `flatpak uninstall --unused -y` if flatpak exists
   - coredumps
   - `~/.cache/*`, **except** `~/.cache/quickshell`, `~/.cache/mochi` and any cache end-4 needs at runtime
   - run home deletions as `priyansh`, not root, where possible
7. **Old backup folders and clones** from 1a that passed the "nothing references it" check.
8. **Old Timeshift snapshots:** delete all **except** the one created in step 1.
9. Print `df -h /` before and after, and the total freed.

Also write `scripts/mochi-cleanup-undo.sh`. It reinstalls the saved package list and points to `timeshift --restore` for anything else. (Deleted home folders can't come back; say that clearly in the plan printout.)

**Final note to include:** the new snapshot holds a copy of KDE, so its space only frees up when it's deleted. After a few days, if everything works, Priyansh can run `sudo timeshift --delete` to reclaim it.

## Task 2: day/night wallpaper

- **Files:** the night wallpaper is provided at `home/mochi/.local/share/mochi/wallpaper-night.png` (2560×1600, same layout as the day one, mochis asleep, moon and stars). The day one stays `wallpaper.png`. Restow `home/mochi`.
- **Switch:** use the day wallpaper from sunrise to sunset, and the night one otherwise.
  - Take sunrise/sunset from end-4's `Weather` service if it has them; otherwise use fixed times, **06:30** and **18:30**.
- **Where to build it:** a small Mochi QML singleton or service in `modules/mochi/` that checks on start and once a minute, and sets `Config.options.background.wallpaperPath`.
  - **Only auto-switch when the current wallpaper is one of the two Mochi wallpapers.** If Priyansh picked another one in end-4's picker, leave it alone.
- **Transition:** use end-4's wallpaper transition if Background has one; otherwise just swap.
- **Matugen:** must stay off (`enableAppsAndShell = false`), so the colours never change.
- **`mochi-apply`:** when it falls back to a Mochi wallpaper, pick day or night by the current time.
- **Verify:** temporarily fake the time (e.g. a debug property) to test both directions, then remove the fake. Take screenshots of both wallpapers with the desktop widgets on top, and check that the clock, up next and mochi are readable on the night one.

## Task 3: GitHub heatmap on the desktop (only the GitHub card from N04)

- **Reference:** `docs/mochi-kit/N04-DesktopStats.dc.html`, **only the "github" card**. Do **not** build chess.com, LeetCode or Codeforces.
- **Placement:** centre of the desktop, below the clock row. It must not overlap the clock/date (top left), "up next" (top right), the mochi mascot (bottom right) or the taskbar. Check against Priyansh's real screen and scale.
- **Card:**
  - paper fill, 3px ink border, radius 28, `0 8px 0 ink` hard shadow, Fredoka
  - header: "github · priyansh10ff", a butter "N day streak" chip, and a dough "N this year" chip
  - **heatmap:** last 12 months, 53 columns × 7 rows, 10px rounded cells, 2px gap
  - **colours by level:** 0 `#efe0d4`, 1 `#ffd9d0`, 2 `#ffb3a7`, 3 `#f08f7f`, 4 `#d9604f`
  - month labels underneath, plus a less→more legend
- **Data:** public, no token, no login.
  - Fetch `https://github.com/users/priyansh10ff/contributions` with `curl` from a Quickshell `Process`, and parse each day's `data-date` and `data-level`, plus the total from the heading.
  - Cache to `~/.cache/mochi/github.json`. Show the cache immediately on start.
  - Refresh every 30 minutes, and right away when the network comes back.
  - When offline, keep the last data and show a small "updated Xh ago".
  - The streak counts consecutive days with level > 0, ending today or yesterday.
- **Interaction:**
  - hovering a cell shows a Mochi tooltip, "N contributions · 4 dec"
  - clicking the card opens `https://github.com/priyansh10ff` in the default browser
- **Verify:** screenshot of the desktop with the card. Compare the numbers with what the page returns. Check that it survives a qs restart and that `qs log` is clean.

## Finish

- Update `MOCHI-PROGRESS.md` and `README.md`. Refresh `packages/*.txt` (after cleanup they'll change; note that).
- **Final short message to Priyansh:**
  - what changed
  - what's skipped and why
  - one commit message per task
  - **the exact command:** `sudo bash ~/dotfiles/scripts/mochi-cleanup.sh`
  - roughly how much space it will free
  - a reminder to reboot after it and check that login still works
