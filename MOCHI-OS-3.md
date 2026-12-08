# MOCHI-OS-3.md: batch 3 of 3, the link between laptops

Build the link and the four features on top of it, **without asking Priyansh anything**.

- **The link** (`mochi-link`), built first
- **#3** Mochi visits
- **#13** Screen-edge portal
- **#22** Throw a live window
- **#24** Borrow a friend's GPU

**All rules in `MOCHI.md` apply** ("Safety rules" are highest priority, plus "How to work"), and so do the **"Ground rules for all Mochi OS batches"** in `MOCHI-OS-1.md`.

**Boards** in `docs/mochi-kit/`: `F03-Visits`, `F04-Portal`, `F05-LiveWindow`, `F06-BorrowGPU`.

**Scope for now: same Wi-Fi / local network only.** There's no internet relay, no phone and no accounts; those come later. Design the link so a relay can be added without changing the features.

## The link: `mochi-link`

A user service (`mochi-linkd`) that lets two laptops running this setup find each other and talk securely.

- **Identity.** Each laptop makes one long-term key pair on first run, stored at `~/.local/share/mochi/link/` with file mode 600. The laptop's display name and its mochi's look (colour, hat) are its public profile.
- **Discovery.** mDNS on the local network (`_mochi._tcp`). Only laptops that are already friends are shown by name. Strangers show as "a mochi laptop nearby" with a "pair" button.
- **Pairing, once per friend.** Both people open "add a friend". One shows a short code, the other types it.
  - Use a standard password-authenticated key exchange (SPAKE2, from a maintained library in the venv), so the code can't be brute-forced or intercepted.
  - On success, each laptop stores the other's public key as a friend.
- **Transport.** Every connection is mutually authenticated and encrypted using **existing, maintained primitives**: TLS 1.3 with both sides' pinned keys, or the Noise protocol from a maintained library. **Do not invent cryptography.** Connections from keys that aren't friends are dropped immediately.
- **Firewall.** `ufw` is active. Add the link's one TCP port, limited to the local subnet, to `scripts/mochi-os-root.sh` (with undo) as a clearly labelled step. Until he runs it, the link works outbound and in loopback tests only; say so in the UI.
- **Permissions model.** For each friend, each capability has its own setting: **ask every time** (default), **always allow**, or **never**.

  | Capability | Notes |
  |---|---|
  | visits | |
  | receive files | |
  | receive live windows | |
  | lend GPU | default **never** |

- **Everything incoming is opt-in.** Nothing from a friend runs, opens or saves without the setting allowing it. There's a global "link off" switch on the dashboard.
- **Friends list UI** on the dashboard: each friend's mochi, online/offline, the four permission switches, and "remove friend".

### Testing with one laptop

You only have one machine. Build a **loopback test mode**: a second `mochi-linkd` instance with its own identity and data folder (a pretend friend, "test friend") on another port, so pairing, visits, file transfer, live windows and jobs can all be exercised end to end.

Say clearly in the final message that a real two-laptop test still needs a friend running this setup.

## #3 Mochi visits (board F03)

- **Send.** "visit [friend]" from the friends list. Your mochi walks off the screen edge and appears on their desktop with your name over its head. On your side its spot shows a dashed outline, "out visiting".
- **Receive.** With permission, the visitor walks in from the edge and stands near the host's mascot.
- **Together** (the chips on F03): wave, play together (a short shared animation, synced by simple messages), nap side by side, and **leave a doodle note** (a small freehand drawing or a short text line that appears as a note on the host's desktop until dismissed).
- **Limits.**
  - A visitor is only a drawn character. It gets **no** information about the host's screen, windows or files.
  - One visitor per friend.
  - The host can "send home" at any time. Visits end after 10 minutes by default.
- Works on top of the living-mochi reactions, and the visitor shows the friend's hat from #1.

## #13 Screen-edge portal (board F04)

- **Open.** While dragging file(s) from the file manager toward the left or right screen edge, a portal ring appears (a drop target on the overlay layer). If Wayland drag-and-drop onto a layer surface doesn't work, fall back to a "send to friend" action on a taskbar/launcher drop zone and a `mochi-send <file> <friend>` command, and log it.
- **Choose** the friend if more than one is online.
- **Send.** Your mochi picks the file card up and walks off-screen. Transfer goes over the link, chunked, with a progress ring.
- **Receive.**
  - With "ask every time", a card shows: "[friend] wants to send notes.pdf (2.1 MB)", accept or decline.
  - Accepted files go to `~/Downloads/Mochi/` and into a "received" stack styled like the screenshot stack.
- **Safety.**
  - Never auto-open or execute received files.
  - Sanitise file names: no paths, no overwriting (add a suffix on a clash).
  - Size limit of 2 GB per transfer by default.
  - Verify a checksum at the end.

## #22 Throw a live window (board F05)

- **What it is.** The app keeps running on the sender's laptop. The friend sees and can use that one window.
- **How.** `waypipe` carries the app's Wayland connection, tunnelled through the link (run waypipe's two halves at each end of a link stream; no SSH).
  - Apps must be **started through** the live-window launcher to be sendable ("open as throwable" / `mochi-throw <app>`), because an already-running window can't be moved onto waypipe. Make that clear in the UI. Dragging a non-throwable window to the edge shows "reopen this app as throwable".
- **Receive.**
  - With permission, the window appears with a dashed accent outline and a "live from [friend]" chip.
  - The receiver's side runs waypipe's display end **inside a bubble** (from batch 2) with no file or network access, so a remote app can't touch the receiver's laptop.
- **Sender safety.**
  - The friend can type and click in that app, so they can do whatever that app can do. Say this in the confirmation.
  - Only the chosen window is shared, never the screen.
  - Either side can cut the tether, and the window returns or closes.
- **Limits, shown in the UI:** fine for normal apps on the same Wi-Fi; games and video will lag.

## #24 Borrow a friend's GPU (board F06)

- **Lender side.**
  - "lend my gpu" is **off by default**. It's a per-friend permission, with **ask every time** as the highest setting that can be chosen from the UI.
  - Incoming jobs run in a rootless `podman` container with the NVIDIA GPU passed through (`nvidia-container-toolkit`, CDI).
  - **No network inside the job** by default, a private scratch folder, CPU/RAM/time limits (default 2 hours), and nothing from the lender's home mounted.
  - The lender sees a card with who, what command, and how long. The mascot wears the headband. "stop job" kills it at once.
- **Borrower side.** `mochi run --on <friend> [--image <name>] <command>` from a project folder:
  - it packs that folder (respecting `.gitignore`, refusing anything over 1 GB by default)
  - sends it over the link
  - streams the job's output live to the terminal
  - brings the results back into `./out/`
- **Images.** Jobs use a container image the **lender already has**. Ship one default (a small CUDA-capable Python image the lender pulls once, when *they* enable lending). The borrower can't make the lender download arbitrary images.
- **NVIDIA wake.** This is the one feature allowed to wake the lender's NVIDIA card, and only while a job runs. Confirm it suspends again afterwards.
- **In loopback test mode**, use a tiny CPU-only job. Confirm the GPU path separately with a one-line `nvidia-smi` job, and **only** if he has already enabled lending for the test friend. Otherwise leave that check for him and say so.

## Finish

- Update `MOCHI-PROGRESS.md` and `README.md`: how to add a friend, what each permission means, and that everything is local-network only for now.
- **Final short message to Priyansh:**
  - what was built
  - what's limited, and why
  - what was only tested in loopback
  - the root step to run for the firewall port
  - one commit message per feature
  - what a real test with a friend's laptop needs
