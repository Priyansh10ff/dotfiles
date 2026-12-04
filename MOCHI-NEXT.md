# MOCHI-NEXT.md: follow-up tasks for Claude Code

Do these three tasks after MOCHI.md. **All the rules in `MOCHI.md` still apply**, especially **"Safety rules"** (highest priority) and **"How to work"**:
- work without asking
- verify each part
- keep `MOCHI-PROGRESS.md` updated
- never commit; give one single-line commit message per task
- root steps go into `scripts/mochi-root.sh`, with an undo step

Use the Mochi tokens and the `Mochi.qml` singleton. Look at `docs/mochi-kit/K12-Apps.dc.html` for the file manager.

## Task 1: taskbar pill is off-centre (bug)

On Priyansh's screen, the bottom pill sits at the **bottom-right and is clipped by the screen edge** instead of being centred.

- Find the cause. Check `MochiTaskbar.qml`/`MochiTaskbarContent.qml`: `anchors.horizontalCenter` inside the MouseArea, the width binding of `content` (`implicitWidth` vs `width`), the scale/size of the PanelWindow on his monitor, and `Config.options.bar.screenList`.
- Fix it so the pill is always horizontally centred, fully on screen, at any monitor scale.
- It must also stay centred as apps open and close and the pill changes width.
- Verify with a full-screen `grim` screenshot.

## Task 2: Mochi top bar (end-4's top bar, slides down from the top edge)

Priyansh wants end-4's original top bar back, restyled in Mochi. It stays hidden until the mouse touches the **top edge of the screen**, then slides down.

- **Build** it as `modules/mochi/topbar/`. Load it from `panelFamilies/IllogicalImpulseFamily.qml` **in addition to** the bottom Mochi taskbar; don't remove the bottom pill. Keep end-4's own edits minimal and comment them `// Mochi:`.
- **Hidden by default.**
  - A thin hover strip (2–4px) along the top edge reveals it.
  - It hides again shortly after the mouse leaves.
  - It never reserves space or pushes windows (`exclusiveZone: 0`), and never steals clicks while hidden.
  - Don't change what Super does: Super still shows the bottom pill.
- **Look:**
  - Centred pill, about 48px high, about 12px from the top.
  - Paper fill, 3px ink border, `0 5px 0 ink` hard shadow, Fredoka, lowercase text.
  - Slides down with the same animation the bottom pill uses.
- **Content.** Reuse end-4's existing bar widgets (`modules/ii/bar/`) restyled. Show only what the bottom pill does **not** have, so nothing appears twice:
  - left: active window title (app · title, ellipsized)
  - centre: media (track · artist, play/pause, and next on scroll), hidden when nothing is playing
  - right: resources (cpu %, ram %), and the GPU state chip "gpu asleep"/"gpu awake" (read from sysfs `runtime_status`, never wakes the GPU)
- **Clicks** behave as they did in end-4's bar:
  - clicking media opens end-4's media controls
  - clicking resources opens the left sidebar if end-4 did that
- **Don't change config:** keep `bar.bottom = true` in `config-overrides.json` for the bottom pill. The top bar is always at the top and doesn't read `bar.bottom`.
- **Verify:**
  - it reveals and hides at the top edge
  - no overlap with the hyprbars title bars of maximized windows when hidden
  - clean `qs log`
  - screenshots of the hidden and shown states

## Task 3: file manager (Dolphin) closer to K12

Today Dolphin only has the Mochi colours (`kdeglobals`). K12 also has dark outlines, rounded pill controls, round back/forward buttons and colourful outlined folder icons. Do two things.

### 3a. Mochi icon theme (GTK and Qt)

- **Where it lives:** create the icon theme in a stow package, e.g. `home/mochi-icons/.local/share/icons/Mochi/`.
- **Inherit:** check which icon theme is active now (kdeglobals `[Icons] Theme`, and `gsettings get org.gnome.desktop.interface icon-theme`) and set `Inherits=` to it, so every icon you don't draw still works.
- **Draw** your own SVG folder icons in the K12 style: rounded folder shape, 3px ink outline, Mochi fills. Cover these:
  - generic `folder` (sky)
  - `folder-documents`, `folder-download`, `folder-music`, `folder-pictures`, `folder-videos`, `folder-desktop`, `folder-templates`, `folder-publicshare`
  - `user-home`, `folder-home`
  - the open/drag variants where the inherited theme has them
  - Rotate the fills between sky, mint, butter and accent so they look like K12. Add a small ink glyph on the special folders, for example ↓ on Downloads and ♪ on Music.
- **Sizes:** provide scalable SVGs plus the 16/22/24/32/48/64 symlinks or sizes the inherited theme expects.
- **Activate** it for Qt (`kdeglobals [Icons] Theme=Mochi`, written by `render.py` or `mochi-apply`) and for GTK (`gsettings set org.gnome.desktop.interface icon-theme Mochi`). Do it from `mochi-apply` so it survives.

### 3b. Mochi Kvantum theme (Qt widget shapes)

- **Check first** how Qt apps are styled right now: env vars in the Hyprland config (`QT_QPA_PLATFORMTHEME`, `QT_STYLE_OVERRIDE`), `qt6ct`/`qt5ct` config, end-4's `Kvantum` folder, and `darklyrc`.
- **Build** a `Mochi` Kvantum theme (`.kvconfig` + `.svg`) in a stow package (`home/mochi-kvantum/.config/Kvantum/Mochi/`) in the K11 style:
  - buttons and tool buttons: pills with a 3px ink border, paper fill, accent when pressed or checked
  - line edits and the breadcrumb/path bar: pills with an ink border
  - view selection: an accent rounded rectangle with an ink border
  - scrollbars: thin, rounded, ink thumb on a line track
  - tabs, menus and tooltips: paper menus with an ink border, ink tooltips with paper text
  - Kvantum can't do the hard drop shadow under every item; skip it rather than faking it with blur
- **Activate:** switch Qt apps to Kvantum with the Mochi theme in the same way end-4 sets the Qt style (Kvantum config + the existing env or qt6ct mechanism). Back up any file you change to `~/.local/share/mochi/backup/<date>/` first.
- **Verify** with screenshots of Dolphin (home folder, like Priyansh's screenshot) and one other Qt app. Compare against K12. Also check that GTK apps and the shell are unchanged.

## Finish

- Update `MOCHI-PROGRESS.md` and `README.md` (new stow packages: `mochi-icons`, `mochi-kvantum`).
- Final short message to Priyansh:
  - what changed
  - anything skipped
  - one commit message per task
  - whether he needs to restart any apps or log out
