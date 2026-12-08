# MOCHI-OS-2.md: batch 2 of 3, the security set

Build the eight features below **without asking Priyansh anything**. There is one planned stop in the middle, where he must run a root script (see "Two stages").

- **#27** Trap mochi
- **#28** Bubble
- **#35** Glass pipe
- **#32** Sixth sense
- **#25** Wi-Fi radar
- **#26** Hoodie mode
- **#31** Tasting room
- **#33** Dojo

**All rules in `MOCHI.md` apply** ("Safety rules" are highest priority, plus "How to work"), and so do the **"Ground rules for all Mochi OS batches"** in `MOCHI-OS-1.md`.

**Boards** in `docs/mochi-kit/`: `F12-Trap`, `F13-Bubble`, `F11-GlassPipe`, `F16-SixthSense`, `F10-Radar`, `F17-Hoodie`, `F18-TastingRoom`, `F19-Dojo`.

## Purpose and limits (read first)

These are **defensive and learning tools for Priyansh's own laptop, his own network, and practice labs**. Build them that way:

- **No real attack code.** Nothing here should exploit, break into, or damage anything. The Dojo's "attacks" are harmless imitations you write yourself (see #33).
- **No real malware, ever.** Don't download, fetch or generate malware samples to test the Tasting room. Test only with small harmless scripts you write.
- **Scanning stays home.** The radar and any port check run only on a network Priyansh has marked as his own (see #25).
- If a step would need anything outside these limits, skip it and log it under "Skipped for safety".

## Two stages

Several features need a small root helper, and you can't run root commands.

1. **Stage A:** build everything, and verify every part that works without root.
2. **Write `scripts/mochi-os-root.sh`** (and `scripts/mochi-os-root-undo.sh`) that installs the helper described below. Follow MOCHI.md's rules for root scripts: Timeshift snapshot first, only adds files, prints what it does, and the undo reverses every step.
3. **Stop** and tell Priyansh to run `sudo bash ~/dotfiles/scripts/mochi-os-root.sh` and then reply "continue".
4. **Stage B** (after "continue"): verify the root-dependent parts and finish.

### The root helper: `mochid`

One small system service, kept as small as possible:

- **What it does:** watches a short list of paths with fanotify and reports **which process** opened them. For the Sixth sense list it can **hold** an open until the user decides (permission events).
- **What it must not do:**
  - no network access
  - no reading file contents
  - no running commands on request
  - no general "run as root" interface
- **Interface:** a Unix socket at `/run/mochid.sock`, readable and writable only by root and the `priyansh` user. A tiny line-based JSON protocol: events out, "allow/deny this pending open" in.
- **Config:** watched paths come from a root-owned file written by the root script from a template. It only ever contains paths inside `/home/priyansh`.
- **Fail-open for the system, safe for secrets:**
  - a pending decision times out after 30 seconds as **deny** (these are only his secret files, never system files)
  - if `mochid` stops or crashes, the kernel drops its watches and everything behaves as if the feature were off
  - never watch system directories
- **Hardening:** a systemd unit with `NoNewPrivileges`, `ProtectSystem=strict`, `PrivateNetwork=yes`, and a minimal capability set.
- **Language:** keep it small and reviewable (Python with ctypes/fanotify, or a small C/Go/Rust program if the toolchain is installed). Put the source in the repo.

## #27 Trap mochi (board F12)

- **Bait files.** Create decoys in believable places: `~/Documents/passwords.txt`, `~/wallet-backup.dat`, `~/.aws/credentials.bak`. Fill them with obviously fake content. Record their paths in `~/.config/mochi/trap.json`.
  - **Never** use, move or imitate his real secret files.
  - Skip any path that already exists.
- **Catch.** `mochid` reports any process that opens a bait file. Ignore Priyansh's own file manager thumbnailer, the indexer, and backup tools (a small allowlist he can edit). Everything else springs the trap.
- **Fake door.** A user-level listener on a high port (default 2222) that accepts a connection, records the remote address and time, sends nothing useful, and closes.
  - Bind it to the LAN interface.
  - `ufw` is active, so the port is only reachable if he opens it. Add an **optional**, clearly labelled rule to the root script (off unless he passes `--open-trap-port`). The feature still works for local programs without it.
- **Alert** (as on F12): a red-outlined card, "caught! [program] opened passwords.txt · time · started by [parent]", with buttons:
  - **freeze it:** `SIGSTOP` the process (his own processes need no root)
  - **see in x-ray**
  - **show on radar** (for the door)

  The mascot does the "oh!" face. Keep a log in `~/.local/state/mochi/trap.jsonl`.

## #28 Bubble (board F13)

- **Runner.** `mochi-bubble <app or .desktop id>` launches the app with `bubblewrap`:
  - new user, PID, IPC and network namespaces (**network off by default**)
  - read-only system directories
  - a private home at `~/.local/share/mochi/bubbles/<name>/home`
  - no access to his real home
  - pass through only what's needed to draw and play sound: the Wayland socket, PipeWire, fonts, GPU nodes for the Intel card. **Not** the NVIDIA device.
- **Holes.** Per-bubble switches saved in the bubble's config: allow network; allow one folder read-only or read-write (default offer: `~/Downloads`); allow camera/mic.
- **How to start one:**
  - "open in a bubble" in the launcher's right-click menu, and on taskbar tiles
  - dragging an app tile onto a bubble-wand button in the taskbar
- **Looks.** Windows from a bubble get a sky-blue border and a small "bubble" chip. Find them by matching the window's PID to the bubble's process tree, and set a per-window property.
  - A permission panel like F13 opens from that chip, with ✓ / ✕ chips for files, network, camera, own folder, downloads, other apps.
- **Pop.** Closing the app offers "pop" (delete the bubble's home) or "keep for next time".
- **Be honest in the UI.** Some apps won't start without a hole or two. When a launch fails, show which permission it probably needs.

## #35 Glass pipe (board F11)

- Works only on an app **inside a bubble**.
- **v1 approach:** start `mitmdump` (from `mitmproxy`) on a loopback port for that bubble. Launch the app with network allowed **only through that proxy**: set the proxy environment variables, and have the bubble's own certificate store trust a certificate generated **for that bubble only** (the `SSL_CERT_FILE`-style variables, and the bubble home's NSS store for Chromium/Firefox-based apps).
- **Never** install that certificate into the system or his real browser profile.
- **View** (as on F11): a glass tube from the app to "[their server]", request cards flowing through it, and a log underneath: time, method, host, path, and a short plain summary of the body's field names. Flag requests whose fields look like tracking (device ids, installed apps, location).
- **Limits, shown in the UI:** if the app ignores proxy settings or refuses the certificate (pinning), show "this app blocks inspection" and don't try to defeat it.
- **Storage.** Captured bodies stay in the bubble's folder and are deleted when it pops.

## #32 Sixth sense (board F16)

- **What it learns, per app** (keyed by executable path):
  1. which **sensitive locations** it opens. The watch list is his secrets only: `~/.ssh`, `~/.gnupg`, `~/.aws`, `~/.config/gh`, browser profile password/cookie stores, `~/.local/share/keyrings`, and `.env` files under `~/Projects` and `~/dotfiles`.
  2. which destinations it talks to (from the X-ray data source).
  3. which child programs it starts.
- **Learning period:** 14 days, counted from first run. During it, nothing is ever blocked. The dashboard shows "learning: day N of 14".
- **Sensible defaults from day 1** so normal tools never trip it: `ssh`, `git`, `gpg`, `gh`, his terminal's shell reading `.env`, each browser reading its own profile, the keyring daemon.
- **After learning:**
  - a **new sensitive-file access** by an app that has never done it is **held** by `mochid` before it completes. The mascot's hair stands up and the F16 card appears: "[app] has never opened ~/.ssh before · frozen", with **allow once**, **always allow** and **kill it**. No answer in 30s = denied.
  - a new destination or a new child program is only **flagged** (a card, no hold), with a "freeze app" button that uses `SIGSTOP`.
- **Controls:** a per-app view to review and delete what it learned, a global pause, and "learn again".
- **Verify in stage B** with a tiny test program you write that opens a watched file. Confirm it's held, that allow and deny both work, and that timing out denies.

## #25 Wi-Fi radar (board F10)

- **Home networks only.** The first time on a network, ask "is this your network?". Save the answer per network. On networks not marked as his, the radar shows only his own laptop and a note explaining why.
- **Discover, without root:**
  - a parallel ping sweep of the local subnet
  - read `ip neigh` for addresses and MACs
  - maker names from the local `hwdata` OUI list
  - friendly names from mDNS (`avahi-browse`) when available
  - Bluetooth devices from BlueZ's known and nearby list
- **View** (as on F10):
  - rings and a rotating sweep
  - his laptop in the middle
  - one small creature per device at a distance based on signal or latency
  - devices he's named keep their name and colour
  - new ones are accent-coloured with a "?"
- **Tap a device** for a card: maker, first seen, signal, and what it exposes (a quick `nmap` connect scan of common ports on **that one device only**, run when he taps, never automatically). Buttons: **name it**, **watch** (notify when it appears or disappears).
- **Open it** from the dashboard and the launcher ("radar"). Scanning runs only while the radar is open, plus one light sweep every 10 minutes if "watch" is on for any device.

## #26 Hoodie mode (board F17)

- **First run:** a one-time notice he must accept: "for your own systems, practice labs and CTFs".
- **The lab.** A rootless `podman` container with an Arch base and a **small starter set** of standard security tools: `nmap`, `curl`, `whois`, `dnsutils`, `netcat`, `tcpdump`, `python`.
  - **Do not** bulk-install tool collections; disk is limited.
  - Let him add more later from inside the lab.
- **Isolation:**
  - his real home is **not** mounted
  - the lab has its own home at `~/.local/share/mochi/lab/home`
  - one shared folder, `~/lab-share`, for moving files in and out on purpose
- **Route.** Default is a **Tor** sidecar container in the same pod. The lab's only way out is through it (no direct route; a kill switch by design).
  - Alternative: "direct" (plain internet), which he must pick explicitly.
  - A VPN option can be a stub that says "add your VPN config here".
- **MAC randomisation** is a NetworkManager setting on the real Wi-Fi card and makes it reconnect. Offer it as a switch, **off by default**, and say so on the chip.
- **Workspace.** **Super+Shift+H** (check for a clash) opens a dedicated workspace:
  - it starts the pod
  - opens a kitty attached to the lab
  - tints that workspace dark (as on F17)
  - puts the hood on the mascot
  - shows the status chips

  GUI apps started from the lab draw on that workspace through the passed Wayland socket.
- **Leaving.** Switching away keeps it running. A "destroy lab" button (and a prompt when closing the last lab window) removes the pod and the lab home.

## #31 Tasting room (board F18)

- **Scope for v1: Linux files** (scripts and Linux programs).
  - For anything else (Windows `.exe`, documents), don't run it. Show a static card instead: type, size, SHA-256, and "the tasting room can only run Linux files for now".
- **Room.** A throwaway `qemu` virtual machine (KVM) booted from a small Linux cloud image downloaded once to `~/.local/share/mochi/room/`:
  - snapshot mode, so nothing is ever written back
  - **no network** to the outside. Inside, a tiny fake DNS/HTTP sink records what the file *tries* to reach.
  - no shared folders. The sample goes in on a read-only disk image.
  - hard time limit (60s by default), then power off and delete the overlay
- **Record inside the guest:** processes started, files created/changed/deleted, and network attempts. Export one timeline JSON over the serial console or a virtio port.
- **Replay** (as on F18): a scrubbable timeline with plain-language steps ("made a hidden copy of itself", "tried to reach a server"). The verdict comes from simple written rules: **nothing unusual seen**, **suspicious**, or **looks dangerous**. State clearly that it's a guide, not a guarantee.
- **Start it** by dropping a file on the mascot, or "taste this file" in the file manager's context menu if that's easy to add.
- **Testing:** only with harmless scripts you write (create a few files, start a child, try to fetch a URL).

## #33 Dojo (board F19)

- **Red mochi's moves are harmless imitations you write yourself.** Each one is a small, self-contained action that only *looks* like the technique to the defences, then cleans up. Label each with its MITRE ATT&CK technique name for learning. Start with:
  1. open a bait file (should be caught by Trap)
  2. a fresh unknown program opens a Sixth-sense watched folder, reads nothing (should be held)
  3. create an autostart entry named `mochi-dojo-test`, then remove it (currently expected to be **missed**; say which future feature would catch it)
  4. a fresh program connects to a local sink address (should be flagged by Sixth sense / visible in X-ray)
  5. from inside a bubble, try to read a file in his real home (should be blocked by Bubble)
- **Rules for every move:**
  - no privilege escalation
  - no real secrets read or copied
  - nothing sent off the laptop
  - nothing left behind. A `finally` clean-up runs even if the match is interrupted.
  - Do **not** import a third-party attack-simulation suite.
- **Match screen** (as on F19): the red and blue mochis bump for each round. The scorecard lists each move with ✓ caught-by or ✕ missed, then a score and one fix suggestion per miss.
- **Only runs when he starts it**, and it tells the defences "a dojo match is running" so their alerts are marked as part of the match.

## Finish (end of stage B)

- Update `MOCHI-PROGRESS.md` and `README.md`.
- **Final short message to Priyansh:**
  - what was built
  - what's limited, and why
  - anything "Skipped for safety"
  - idle CPU before and after
  - the keys (Hoodie mode)
  - one commit message per feature
  - a reminder that batch 3 is in `MOCHI-OS-3.md`
