#!/usr/bin/python3 -I
"""mochid: Mochi OS root helper (MOCHI-OS-2). Small on purpose; read it all before installing.

What it does
  - Watches the paths listed in /etc/mochid/watch.conf (root-owned, written by
    scripts/mochi-os-root.sh) with fanotify and reports which process opened them.
  - "trap" paths: open events, allowed at once (nothing is ever held; the permission event only keeps the opener alive long enough to name it).
  - "sense" paths: permission events. An open by the user's processes is HELD until the
    client answers allow/deny. No answer in 30 s = deny.
What it never does
  - no network (the unit has PrivateNetwork=yes and only AF_UNIX)
  - never reads file contents (the event's file descriptor is closed unread at once)
  - runs no commands, has no "run as root" interface
  - only accepts paths inside the owner's home (/home/<owner>), never system directories
Interface
  Unix socket /run/mochid.sock (systemd socket unit: root and the owner's group only).
  One client at a time (a new connection replaces the old one). JSON lines:
    out: {"t":"hi","watching":N}
         {"t":"ev","id":7,"perm":true,"kind":"sense","path":"...","pid":1,"exe":"...","comm":"...",
          "ppid":1,"pexe":"...","uid":1000}
    in:  {"t":"res","id":7,"allow":true}
Failure behaviour
  - no client connected: held opens are allowed at once (as if the feature were off)
  - client disconnects: everything pending is allowed
  - mochid stops/crashes: the kernel drops the fanotify group and its marks
  - processes of other users (root, system services) are never held
"""
import ctypes
import ctypes.util
import glob
import json
import os
import pwd
import select
import socket
import struct
import sys
import time

CONF = "/etc/mochid/watch.conf"
SOCK = "/run/mochid.sock"
HOLD_SECONDS = 30
RESCAN_SECONDS = 600
MAX_MARKS = 4000

FAN_CLOEXEC, FAN_NONBLOCK, FAN_CLASS_CONTENT, FAN_UNLIMITED_QUEUE = 0x1, 0x2, 0x4, 0x10
FAN_MARK_ADD, FAN_MARK_FLUSH = 0x1, 0x80
FAN_OPEN, FAN_OPEN_PERM = 0x20, 0x10000
FAN_EVENT_ON_CHILD, FAN_ONDIR = 0x08000000, 0x40000000
FAN_ALLOW, FAN_DENY = 1, 2
AT_FDCWD = -100
META = struct.Struct("=IBBHQii")     # event_len, vers, reserved, metadata_len, mask, fd, pid
RESP = struct.Struct("=iI")

libc = ctypes.CDLL(ctypes.util.find_library("c"), use_errno=True)
libc.fanotify_init.argtypes = [ctypes.c_uint, ctypes.c_uint]
libc.fanotify_mark.argtypes = [ctypes.c_int, ctypes.c_uint, ctypes.c_uint64, ctypes.c_int, ctypes.c_char_p]


def log(*a):
    print("mochid:", *a, file=sys.stderr, flush=True)


def owner():
    """The one user this helper serves: from watch.conf's 'owner' line."""
    try:
        with open(CONF) as f:
            for line in f:
                p = line.split()
                if len(p) == 2 and p[0] == "owner":
                    pw = pwd.getpwnam(p[1])
                    return pw.pw_uid, os.path.realpath(pw.pw_dir)
    except (OSError, KeyError):
        pass
    sys.exit("mochid: no valid 'owner' in " + CONF)


def inside(path, home):
    return path == home or path.startswith(home + "/")


def read_conf(home):
    """[(kind, path)] for existing paths inside home. kind: trap | sense."""
    out = []
    try:
        with open(CONF) as f:
            lines = f.read().splitlines()
    except OSError:
        return out
    for line in lines:
        p = line.split(None, 1)
        if len(p) != 2 or p[0] not in ("trap", "sense", "sense-glob", "sense-tree"):
            continue
        kind, pat = p[0], p[1].strip()
        if not pat.startswith("/"):
            continue
        if kind == "sense-glob":
            paths = glob.glob(pat, recursive=True)[:500]
            kind = "sense"
        elif kind == "sense-tree":        # the directory and its subdirectories (depth 3)
            paths = []
            base = os.path.realpath(pat)
            if os.path.isdir(base):
                for root, dirs, _ in os.walk(base):
                    paths.append(root)
                    if root.count("/") - base.count("/") >= 3:
                        dirs[:] = []
                    if len(paths) > 400:
                        break
            kind = "sense"
        else:
            paths = [pat]
        for path in paths:
            real = os.path.realpath(path)
            if inside(real, home) and real != home and os.path.exists(real):
                out.append((kind, real))
    return out


class Daemon:
    def __init__(self):
        self.uid, self.home = owner()
        self.fan = libc.fanotify_init(FAN_CLOEXEC | FAN_NONBLOCK | FAN_CLASS_CONTENT | FAN_UNLIMITED_QUEUE,
                                      os.O_RDONLY | os.O_LARGEFILE | os.O_CLOEXEC)
        if self.fan < 0:
            sys.exit(f"mochid: fanotify_init failed: {os.strerror(ctypes.get_errno())}")
        self.kinds = {}               # path -> kind
        self.pending = {}             # id -> (fd, deadline)
        self.next_id = 1
        self.client = None
        self.buf = b""
        self.listener = self.listen()
        self.mark_all()

    def listen(self):
        if os.environ.get("LISTEN_FDS") == "1" and os.environ.get("LISTEN_PID") == str(os.getpid()):
            return socket.socket(fileno=3)
        try:
            os.unlink(SOCK)
        except FileNotFoundError:
            pass
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.bind(SOCK)
        os.chown(SOCK, 0, pwd.getpwuid(self.uid).pw_gid)
        os.chmod(SOCK, 0o660)
        s.listen(2)
        return s

    def mark_all(self):
        libc.fanotify_mark(self.fan, FAN_MARK_FLUSH, 0, AT_FDCWD, None)
        self.kinds = {}
        n = 0
        for kind, path in read_conf(self.home):
            if n >= MAX_MARKS:
                break
            isdir = os.path.isdir(path)
            mask = FAN_OPEN_PERM        # bait too: so the opener is still alive to be named (bait is allowed at once)
            if isdir:
                mask |= FAN_EVENT_ON_CHILD | FAN_ONDIR
            if libc.fanotify_mark(self.fan, FAN_MARK_ADD, mask, AT_FDCWD, path.encode()) == 0:
                self.kinds[path] = kind
                n += 1
            else:
                log("can't watch", path, os.strerror(ctypes.get_errno()))
        self.last_scan = time.monotonic()
        log(f"watching {n} paths")

    def respond(self, fd, allow):
        try:
            os.write(self.fan, RESP.pack(fd, FAN_ALLOW if allow else FAN_DENY))
        except OSError:
            pass
        os.close(fd)

    def send(self, obj):
        if not self.client:
            return False
        try:
            self.client.sendall((json.dumps(obj) + "\n").encode())
            return True
        except OSError:
            self.drop_client()
            return False

    def drop_client(self):
        if self.client:
            try:
                self.client.close()
            except OSError:
                pass
        self.client, self.buf = None, b""
        for i in list(self.pending):           # nobody to ask: behave as if off
            fd, _ = self.pending.pop(i)
            self.respond(fd, True)

    @staticmethod
    def proc(pid):
        info = {"pid": pid, "exe": "", "comm": "", "ppid": 0, "pexe": "", "uid": -1}
        try:
            info["exe"] = os.readlink(f"/proc/{pid}/exe")
        except OSError:
            pass
        try:
            with open(f"/proc/{pid}/status") as f:
                for line in f:
                    if line.startswith("Name:"):
                        info["comm"] = line.split(None, 1)[1].strip()
                    elif line.startswith("PPid:"):
                        info["ppid"] = int(line.split()[1])
                    elif line.startswith("Uid:"):
                        info["uid"] = int(line.split()[2])       # effective uid
        except (OSError, ValueError, IndexError):
            pass
        if info["ppid"] > 0:
            try:
                info["pexe"] = os.readlink(f"/proc/{info['ppid']}/exe")
            except OSError:
                pass
        return info

    def kind_of(self, path):
        p = path
        while p and p != "/":
            if p in self.kinds:
                return self.kinds[p]
            p = os.path.dirname(p)
        return "sense"

    def on_fanotify(self):
        while True:
            try:
                data = os.read(self.fan, 8192)
            except BlockingIOError:
                return
            off = 0
            while off + META.size <= len(data):
                ev_len, _, _, _, mask, fd, pid = META.unpack_from(data, off)
                off += ev_len
                if fd < 0:
                    continue
                try:
                    path = os.readlink(f"/proc/self/fd/{fd}")   # the name only; the file is never read
                except OSError:
                    path = "?"
                perm = bool(mask & FAN_OPEN_PERM)
                info = self.proc(pid)
                ev = {"t": "ev", "perm": perm, "kind": self.kind_of(path), "path": path, **info}
                if not perm:
                    os.close(fd)
                    self.send(ev)
                    continue
                if ev["kind"] == "trap":                # bait: name the opener, never hold it
                    self.respond(fd, True)
                    ev["perm"] = False
                    self.send(ev)
                    continue
                if info["uid"] != self.uid or self.client is None:
                    self.respond(fd, True)            # never hold other users / no client = off
                    if self.client:
                        ev["perm"] = False
                        self.send(ev)
                    continue
                ev["id"] = self.next_id
                self.next_id += 1
                self.pending[ev["id"]] = (fd, time.monotonic() + HOLD_SECONDS)
                if not self.send(ev):
                    pass                                # drop_client already allowed it

    def on_client(self):
        try:
            data = self.client.recv(65536)
        except OSError:
            data = b""
        if not data:
            self.drop_client()
            return
        self.buf += data
        if len(self.buf) > 1 << 20:
            self.drop_client()
            return
        while b"\n" in self.buf:
            line, self.buf = self.buf.split(b"\n", 1)
            try:
                msg = json.loads(line)
            except ValueError:
                continue
            if isinstance(msg, dict) and msg.get("t") == "res" and msg.get("id") in self.pending:
                fd, _ = self.pending.pop(msg["id"])
                self.respond(fd, msg.get("allow") is True)

    def run(self):
        while True:
            rl = [self.fan, self.listener] + ([self.client] if self.client else [])
            now = time.monotonic()
            wait = min([d - now for _, d in self.pending.values()] + [RESCAN_SECONDS - (now - self.last_scan)])
            r, _, _ = select.select(rl, [], [], max(0.05, wait))
            if self.fan in r:
                self.on_fanotify()
            if self.listener in r:
                conn, _ = self.listener.accept()
                cred = conn.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, struct.calcsize("3i"))
                _, cuid, _ = struct.unpack("3i", cred)
                if cuid not in (0, self.uid):
                    conn.close()
                else:
                    self.drop_client()
                    self.client = conn
                    self.send({"t": "hi", "watching": len(self.kinds)})
            if self.client and self.client in r:
                self.on_client()
            now = time.monotonic()
            for i, (fd, deadline) in list(self.pending.items()):
                if now >= deadline:                     # no answer: deny (secret files only)
                    del self.pending[i]
                    self.respond(fd, False)
                    self.send({"t": "timeout", "id": i})
            if now - self.last_scan >= RESCAN_SECONDS:
                self.mark_all()


if __name__ == "__main__":
    Daemon().run()
