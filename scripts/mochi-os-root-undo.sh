#!/usr/bin/env bash
# Reverses scripts/mochi-os-root.sh:  sudo bash ~/dotfiles/scripts/mochi-os-root-undo.sh
# The Timeshift snapshot "before mochi os-2" is kept; restore it with timeshift for a full rollback.
# Trap mochi's bait files and Mochi's own settings live in your home and are not touched here.
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "run me with sudo: sudo bash $0" >&2
    exit 1
fi
say() { printf '\033[1m[mochi os undo]\033[0m %s\n' "$*"; }

# 7. demo ports (MOCHI-OS-4)
if [ -f /etc/mochid/.demo-ports ]; then
    for net in 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16; do
        ufw delete allow proto tcp from "$net" to any port 47802 || true
        ufw delete allow proto tcp from "$net" to any port 47810:47899 || true
    done
    rm -f /etc/mochid/.demo-ports
    say "removed ufw rules for the demos (47802, 47810:47899)"
fi

# 6. monitor mode for the phone demo (MOCHI-OS-4); iw stays installed (undo never removes packages)
if [ -x /usr/local/lib/mochi/mochi-monitor ]; then
    /usr/local/lib/mochi/mochi-monitor cleanup || true
fi
if [ -f /etc/sudoers.d/50-mochi-monitor ]; then
    rm -f /etc/sudoers.d/50-mochi-monitor
    say "removed /etc/sudoers.d/50-mochi-monitor"
fi
if [ -d /usr/local/lib/mochi ]; then
    rm -f /usr/local/lib/mochi/mochi-monitor
    rmdir /usr/local/lib/mochi 2>/dev/null && say "removed /usr/local/lib/mochi" || say "kept /usr/local/lib/mochi (not empty)"
fi

# 5. the link's port (MOCHI-OS-3)
if [ -f /etc/mochid/.link-port ]; then
    for net in 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16; do
        ufw delete allow proto tcp from "$net" to any port 47800 || true
    done
    rm -f /etc/mochid/.link-port
    say "removed ufw rules for the mochi link (47800/tcp)"
fi

# 4. firewall rule (only if the install opened it)
if [ -f /etc/mochid/.opened-trap-port ]; then
    ufw delete allow 2222/tcp || true
    say "removed ufw rule allow 2222/tcp"
fi

# 3. units
if [ -f /etc/systemd/system/mochid.socket ] || [ -f /etc/systemd/system/mochid.service ]; then
    systemctl disable --now mochid.socket 2>/dev/null || true
    systemctl stop mochid.service 2>/dev/null || true
    rm -f /etc/systemd/system/mochid.socket /etc/systemd/system/mochid.service
    systemctl daemon-reload
    say "stopped and removed mochid.socket + mochid.service (watches dropped)"
fi
rm -f /run/mochid.sock

# 2. watch list
if [ -d /etc/mochid ]; then
    rm -f /etc/mochid/watch.conf /etc/mochid/watch.conf.new /etc/mochid/.opened-trap-port /etc/mochid/.link-port /etc/mochid/.demo-ports
    rmdir /etc/mochid 2>/dev/null && say "removed /etc/mochid" || say "kept /etc/mochid (it has files mochi didn't put there)"
fi

# 1. helper
if [ -d /usr/local/lib/mochid ]; then
    rm -f /usr/local/lib/mochid/mochid.py
    rm -rf /usr/local/lib/mochid/__pycache__
    rmdir /usr/local/lib/mochid 2>/dev/null && say "removed /usr/local/lib/mochid" || say "kept /usr/local/lib/mochid (not empty)"
fi

say "done. trap mochi and sixth sense fall back to 'helper missing' (the fake door and x-ray parts keep working)."
