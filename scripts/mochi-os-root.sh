#!/usr/bin/env bash
# Mochi OS batch 2: the one root step. Run once:  sudo bash ~/dotfiles/scripts/mochi-os-root.sh
# Undo everything with:                          sudo bash ~/dotfiles/scripts/mochi-os-root-undo.sh
#
# Installs "mochid", the small root helper behind trap mochi (#27) and sixth sense (#32).
# What it does (only adds files; nothing existing is changed):
#   0. Timeshift snapshot "before mochi os-2"
#   1. /usr/local/lib/mochid/mochid.py          (a root-owned copy of system/mochid/mochid.py)
#   2. /etc/mochid/watch.conf                   (which paths in your home it watches; from watch.conf.in)
#   3. /etc/systemd/system/mochid.socket + mochid.service, then enables the socket
#   4. ONLY with --open-trap-port: one ufw rule "allow 2222/tcp" so other devices on your network
#      can knock on trap mochi's fake door. Off by default: the door still works for programs on
#      this laptop without it.
#   5. MOCHI-OS-3 (the link between laptops): ufw rules "allow 47800/tcp from local networks only"
#      (10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16: the private ranges every home Wi-Fi uses, so it
#      keeps working when you change networks; never from the internet). Only friends' pinned keys
#      get past the TLS handshake on that port. mDNS (finding each other) is already allowed by ufw.
#      Skip it with --no-link-port.
#   6. MOCHI-OS-4 (#4-D, what your phone shouts): monitor mode, only while that demo is open.
#      - installs the small "iw" tool if it's missing (pacman -S --needed iw; adds only, no upgrade)
#      - /usr/local/lib/mochi/mochi-monitor  (a root-owned copy of system/mochi-monitor/mochi-monitor)
#      - /etc/sudoers.d/50-mochi-monitor: your user may run exactly
#          /usr/local/lib/mochi/mochi-monitor listen   and   ... cleanup
#        without a password, and nothing else. Checked with `visudo -cf` before it's installed.
#      The helper adds a separate temporary "mochimon0" interface (your normal Wi-Fi stays as it
#      is), removes it when the demo closes or after 5 minutes at most, and prints only shortened
#      MACs. If the card refuses, the demo falls back to nearby network and Bluetooth names.
#   7. MOCHI-OS-4 (#1 QR that reads you, #21 pocket mochi): ufw rules, local networks only, for
#      47802/tcp (pocket mochi, the phone companion) and 47810:47899/tcp (the QR demo's page,
#      only listening while that demo is open). Skip with --no-demo-ports.
#
# What mochid can do: watch opens of the files listed in watch.conf, all inside your home, with
# fanotify; for "sense" files, hold the open until your Mochi says allow/deny (30 s timeout = deny).
# What it can't: no network at all (PrivateNetwork), it never reads file contents, never runs
# commands, has no general root interface; its socket /run/mochid.sock is for root and you only.
# If it crashes, the watches are dropped and every file opens normally.
# It never touches PAM, partitions or the bootloader. The only sudoers file is step 6's one-command
# drop-in; the only package is step 6's "iw". Safe to re-run.
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "run me with sudo: sudo bash $0" >&2
    exit 1
fi

OPEN_PORT=0
LINK_PORT=1
DEMO_PORTS=1
for a in "$@"; do
    case "$a" in
        --open-trap-port) OPEN_PORT=1 ;;
        --no-link-port) LINK_PORT=0 ;;
        --no-demo-ports) DEMO_PORTS=0 ;;
        *) echo "unknown option: $a (--open-trap-port, --no-link-port, --no-demo-ports)" >&2; exit 1 ;;
    esac
done

USER_NAME="${SUDO_USER:-priyansh}"
USER_HOME="$(getent passwd "$USER_NAME" | cut -d: -f6)"
USER_GROUP="$(id -gn "$USER_NAME")"
REPO="$USER_HOME/dotfiles"
SRC="$REPO/system/mochid"
say() { printf '\033[1m[mochi os]\033[0m %s\n' "$*"; }

for f in mochid.py mochid.socket mochid.service watch.conf.in; do
    [ -f "$SRC/$f" ] || { echo "can't find $SRC/$f" >&2; exit 1; }
done
MON_SRC="$REPO/system/mochi-monitor/mochi-monitor"
[ -f "$MON_SRC" ] || { echo "can't find $MON_SRC" >&2; exit 1; }
[ -x /usr/bin/python3 ] || { echo "/usr/bin/python3 is missing" >&2; exit 1; }
[ "$USER_NAME" != "root" ] || { echo "run it with sudo from your own account (SUDO_USER is root)" >&2; exit 1; }

# ---- 0. snapshot first ----------------------------------------------------
say "0/7 timeshift snapshot (this can take a minute)"
timeshift --create --comments "before mochi os root step" --scripted
say "    snapshot done (see: sudo timeshift --list)"

# ---- 1. the helper ----------------------------------------------------------
say "1/7 helper -> /usr/local/lib/mochid/mochid.py (root-owned copy, so a change in the repo can't change root code)"
install -d -o root -g root -m 755 /usr/local/lib/mochid
install -o root -g root -m 644 "$SRC/mochid.py" /usr/local/lib/mochid/mochid.py

# ---- 2. what it watches -----------------------------------------------------
say "2/7 watch list -> /etc/mochid/watch.conf (owner $USER_NAME, paths under $USER_HOME only)"
install -d -o root -g root -m 755 /etc/mochid
sed -e "s|@USER@|$USER_NAME|g" -e "s|@HOME@|$USER_HOME|g" "$SRC/watch.conf.in" > /etc/mochid/watch.conf.new
chown root:root /etc/mochid/watch.conf.new
chmod 644 /etc/mochid/watch.conf.new
mv -f /etc/mochid/watch.conf.new /etc/mochid/watch.conf

# ---- 3. systemd units ---------------------------------------------------------
say "3/7 units -> /etc/systemd/system/mochid.socket + mochid.service (socket group: $USER_GROUP)"
sed -e "s|@GROUP@|$USER_GROUP|g" "$SRC/mochid.socket" > /etc/systemd/system/mochid.socket
install -o root -g root -m 644 "$SRC/mochid.service" /etc/systemd/system/mochid.service
chmod 644 /etc/systemd/system/mochid.socket
systemd-analyze verify /etc/systemd/system/mochid.socket /etc/systemd/system/mochid.service 2>&1 \
    | grep -v 'Unit configured to use KillMode=none' || true
systemctl daemon-reload
systemctl enable --now mochid.socket
if systemctl is-active --quiet mochid.service; then
    systemctl restart mochid.service      # re-run: pick up a new copy and watch list
fi
say "    socket: $(systemctl is-active mochid.socket) ($(stat -c '%U:%G %a' /run/mochid.sock 2>/dev/null || echo 'not there?'))"

# ---- 4. optional firewall rule -----------------------------------------------
if [ "$OPEN_PORT" -eq 1 ]; then
    say "4/7 --open-trap-port: ufw allow 2222/tcp (trap mochi's fake door, reachable from your network)"
    ufw allow 2222/tcp comment 'mochi trap door'
    touch /etc/mochid/.opened-trap-port
else
    say "4/7 trap door firewall: unchanged (pass --open-trap-port to let other devices knock on the fake door)"
fi

# ---- 5. the link's port (MOCHI-OS-3) --------------------------------------------
if [ "$LINK_PORT" -eq 1 ]; then
    say "5/7 link: ufw allow 47800/tcp from 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 (local networks only)"
    for net in 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16; do
        ufw allow proto tcp from "$net" to any port 47800 comment 'mochi link (local networks only)'
    done
    touch /etc/mochid/.link-port
else
    say "5/7 link firewall: unchanged (--no-link-port): friends can't reach you, you can still reach them"
fi

# ---- 6. monitor mode for the phone demo (MOCHI-OS-4 #4-D) ----------------------
say "6/7 phone demo: monitor-mode helper, allowed only as two exact sudo commands"
if ! command -v iw >/dev/null 2>&1; then
    say "    installing iw (the standard wi-fi tool; --needed, nothing else is upgraded)"
    pacman -S --needed --noconfirm iw || say "    couldn't install iw: the phone demo stays passive (nearby names only)"
fi
install -d -o root -g root -m 755 /usr/local/lib/mochi
install -o root -g root -m 755 "$MON_SRC" /usr/local/lib/mochi/mochi-monitor
say "    /usr/local/lib/mochi/mochi-monitor (root:root 755)"
SUDOERS_TMP="$(mktemp)"
cat > "$SUDOERS_TMP" <<EOF
# Mochi OS (MOCHI-OS-4 #4-D): the phone demo may add/remove its temporary monitor interface.
# Exactly these two commands, nothing else. Remove this file (or run mochi-os-root-undo.sh) to revoke.
$USER_NAME ALL=(root) NOPASSWD: /usr/local/lib/mochi/mochi-monitor listen, /usr/local/lib/mochi/mochi-monitor cleanup
EOF
if visudo -cf "$SUDOERS_TMP" >/dev/null; then
    install -o root -g root -m 440 "$SUDOERS_TMP" /etc/sudoers.d/50-mochi-monitor
    say "    /etc/sudoers.d/50-mochi-monitor (checked by visudo)"
else
    say "    sudoers drop-in failed visudo's check: NOT installed, the phone demo stays passive"
fi
rm -f "$SUDOERS_TMP"
if command -v iw >/dev/null 2>&1; then
    PHY="$(basename "$(readlink -f /sys/class/net/*/phy80211 2>/dev/null | head -1 || true)")"
    if iw phy "$PHY" info 2>/dev/null | grep -q '\* monitor'; then
        say "    $PHY supports monitor mode (it is NOT switched on now; only while the demo listens)"
    else
        say "    $PHY doesn't list monitor mode: the phone demo will fall back to passive names"
    fi
fi

# ---- 7. demo ports (MOCHI-OS-4 #1 and #21) ---------------------------------------
if [ "$DEMO_PORTS" -eq 1 ]; then
    say "7/7 demos: ufw allow 47802/tcp and 47810:47899/tcp from local networks only"
    for net in 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16; do
        ufw allow proto tcp from "$net" to any port 47802 comment 'mochi pocket (local networks only)'
        ufw allow proto tcp from "$net" to any port 47810:47899 comment 'mochi qr demo (local networks only)'
    done
    install -d -o root -g root -m 755 /etc/mochid
    touch /etc/mochid/.demo-ports
else
    say "7/7 demo ports: unchanged (--no-demo-ports): phones can't open the QR page or pocket mochi"
fi

say "done. your Mochi connects on its own within ~15 s (mochi-guard). undo: sudo bash $REPO/scripts/mochi-os-root-undo.sh"
