#!/usr/bin/python3
"""Tasting room recorder (MOCHI-OS #31). Runs INSIDE the throwaway VM as root, never on the laptop.

Sets up a fake network (every connection lands on a local sink, every DNS name resolves to a
fake address), runs the sample as an ordinary user for at most LIMIT seconds, and records:
processes started, files created/changed/deleted/renamed, network attempts. Each event is one
JSON line on the virtio port /dev/virtio-ports/mochi.timeline. Then the VM powers off.
"""
import ctypes
import json
import os
import pwd
import select
import shutil
import socket
import struct
import subprocess
import sys
import threading
import time

SEED = "/mnt/seed"
LIMIT = 60
USER = "taster"
OUT_PATH = "/dev/virtio-ports/mochi.timeline"
T0 = time.monotonic()
lock = threading.Lock()
out = None


def emit(kind, **kw):
    rec = {"t": round(time.monotonic() - T0, 2), "kind": kind, **kw}
    with lock:
        try:
            out.write(json.dumps(rec) + "\n")
            out.flush()
        except (OSError, ValueError):
            pass


# ------------------------------------------------------------------ fake network
def dns_server():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind(("127.0.0.1", 53))
    while True:
        try:
            data, addr = s.recvfrom(2048)
        except OSError:
            return
        try:
            qid = data[:2]
            i, labels = 12, []
            while data[i]:
                n = data[i]
                labels.append(data[i + 1:i + 1 + n].decode(errors="replace"))
                i += n + 1
            qtype = struct.unpack("!H", data[i + 1:i + 3])[0]
            name = ".".join(labels)
            emit("dns", name=name)
            q = data[12:i + 5]
            if qtype == 1:      # A -> 10.66.0.1 (lands on the sink)
                ans = b"\xc0\x0c" + struct.pack("!HHIH", 1, 1, 30, 4) + socket.inet_aton("10.66.0.1")
                resp = qid + b"\x81\x80" + struct.pack("!HHHH", 1, 1, 0, 0) + q + ans
            else:
                resp = qid + b"\x81\x80" + struct.pack("!HHHH", 1, 0, 0, 0) + q
            s.sendto(resp, addr)
        except (IndexError, struct.error):
            continue


def sink(port):
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(("0.0.0.0", port))
    s.listen(64)
    while True:
        try:
            c, _ = s.accept()
        except OSError:
            return
        threading.Thread(target=handle, args=(c,), daemon=True).start()


def handle(c):
    try:
        dst = c.getsockopt(socket.SOL_IP, 80, 16)          # SO_ORIGINAL_DST
        dport = struct.unpack("!H", dst[2:4])[0]
        dip = socket.inet_ntoa(dst[4:8])
    except OSError:
        dip, dport = c.getsockname()
    c.settimeout(2)
    try:
        first = c.recv(1024)
    except OSError:
        first = b""
    host, what = "", ""
    if first[:1] == b"\x16":                                # TLS ClientHello: find SNI
        what = "encrypted (https)"
        i = first.find(b"\x00\x00")
        try:
            j = 43 + first[43] + 1
            j += 2 + struct.unpack("!H", first[j:j + 2])[0]
            j += 1 + first[j]
            end = j + 2 + struct.unpack("!H", first[j:j + 2])[0]
            j += 2
            while j < end:
                et, el = struct.unpack("!HH", first[j:j + 4])
                if et == 0:
                    host = first[j + 9:j + 9 + struct.unpack("!H", first[j + 7:j + 9])[0]].decode(errors="replace")
                    break
                j += 4 + el
        except (IndexError, struct.error):
            pass
    elif first:
        text = first.decode(errors="replace")
        line = text.split("\r\n", 1)[0]
        what = line[:120]
        for h in text.split("\r\n"):
            if h.lower().startswith("host:"):
                host = h[5:].strip()
        try:
            c.sendall(b"HTTP/1.0 404 Not Found\r\nContent-Length: 0\r\n\r\n")
        except OSError:
            pass
    emit("net", ip=dip, port=dport, host=host, what=what)
    c.close()


def fake_net():
    cmds = [["ip", "link", "set", "lo", "up"],
            ["ip", "addr", "add", "10.66.0.1/32", "dev", "lo"],
            ["ip", "route", "add", "default", "dev", "lo"]]
    for c in cmds:
        subprocess.run(c, capture_output=True)
    nft = shutil.which("nft")
    if nft:
        rules = ("table ip mochi { chain out { type nat hook output priority -100; "
                 "ip daddr != 127.0.0.0/8 tcp dport != 9999 redirect to :9999; "
                 "udp dport 53 redirect to :53 } }")
        subprocess.run([nft, "-f", "-"], input=rules, text=True, capture_output=True)
    try:
        os.remove("/etc/resolv.conf")                       # usually a symlink to resolved's stub
    except OSError:
        pass
    subprocess.run(["systemctl", "stop", "systemd-resolved"], capture_output=True)
    with open("/etc/resolv.conf", "w") as f:
        f.write("nameserver 127.0.0.1\n")
    threading.Thread(target=dns_server, daemon=True).start()
    for p in (9999, 80, 443, 8080):
        threading.Thread(target=sink, args=(p,), daemon=True).start()


# ------------------------------------------------------------------ files (inotify)
libc = ctypes.CDLL("libc.so.6", use_errno=True)
IN_MODIFY, IN_ATTRIB, IN_CLOSE_WRITE, IN_MOVED_FROM, IN_MOVED_TO, IN_CREATE, IN_DELETE = \
    0x2, 0x4, 0x8, 0x40, 0x80, 0x100, 0x200
IN_ISDIR = 0x40000000
MASK = IN_ATTRIB | IN_CLOSE_WRITE | IN_MOVED_FROM | IN_MOVED_TO | IN_CREATE | IN_DELETE


class Files:
    def __init__(self, roots):
        self.fd = libc.inotify_init1(0o4000)               # IN_NONBLOCK
        self.wd = {}
        for r in roots:
            self.add_tree(r)

    def add(self, path):
        w = libc.inotify_add_watch(self.fd, path.encode(), MASK)
        if w >= 0:
            self.wd[w] = path

    def add_tree(self, root):
        if not os.path.isdir(root):
            return
        for d, dirs, _ in os.walk(root):
            self.add(d)
            if len(self.wd) > 2000:
                break

    def read(self):
        try:
            data = os.read(self.fd, 65536)
        except BlockingIOError:
            return
        i = 0
        while i + 16 <= len(data):
            w, mask, _, ln = struct.unpack_from("iIII", data, i)
            name = data[i + 16:i + 16 + ln].rstrip(b"\0").decode(errors="replace")
            i += 16 + ln
            base = self.wd.get(w)
            if not base:
                continue
            path = os.path.join(base, name) if name else base
            if path.startswith(("/proc", "/sys", "/run/mochi")) or "/.cache/" in path:
                continue
            isdir = bool(mask & IN_ISDIR)
            if mask & IN_CREATE:
                if isdir:
                    self.add_tree(path)
                emit("file", op="created", path=path, dir=isdir)
            elif mask & IN_DELETE:
                emit("file", op="deleted", path=path, dir=isdir)
            elif mask & IN_MOVED_FROM:
                emit("file", op="moved away", path=path)
            elif mask & IN_MOVED_TO:
                emit("file", op="moved here", path=path)
            elif mask & IN_CLOSE_WRITE:
                emit("file", op="changed", path=path)
            elif mask & IN_ATTRIB:
                try:
                    st = os.stat(path)
                    if st.st_mode & 0o111 and not isdir:
                        emit("file", op="made runnable", path=path)
                except OSError:
                    pass


# ------------------------------------------------------------------ processes
def snapshot():
    out = {}
    for n in os.listdir("/proc"):
        if n.isdigit():
            out[int(n)] = None
    return out


def describe(pid):
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            cmd = [a.decode(errors="replace") for a in f.read().split(b"\0") if a]
        with open(f"/proc/{pid}/stat") as f:
            s = f.read()
        ppid = int(s[s.rfind(")") + 2:].split()[1])
        exe = os.readlink(f"/proc/{pid}/exe")
    except (OSError, ValueError, IndexError):
        return None
    return {"pid": pid, "ppid": ppid, "exe": exe, "cmd": " ".join(cmd)[:300]}


def main():
    global out
    out = open(OUT_PATH, "w") if os.path.exists(OUT_PATH) else sys.stdout
    # let the guest finish booting first, so its own start-up isn't mistaken for the sample
    for _ in range(80):
        st = subprocess.run(["systemctl", "is-system-running"], capture_output=True, text=True).stdout.strip()
        if st in ("running", "degraded"):
            break
        time.sleep(0.5)
    emit("start")
    cfg = json.load(open(os.path.join(SEED, "room.json")))
    limit = int(cfg.get("limit", LIMIT))
    subprocess.run(["useradd", "-m", "-s", "/bin/bash", USER], capture_output=True)
    pw = pwd.getpwnam(USER)
    home = pw.pw_dir
    for d in ("Documents", "Downloads", "Pictures", ".config"):
        os.makedirs(os.path.join(home, d), exist_ok=True)
    for i in range(1, 6):                                   # decoy documents to notice scrambling
        with open(os.path.join(home, "Documents", f"note-{i}.txt"), "w") as f:
            f.write(f"my note {i}\n")
    sample = os.path.join(home, "Downloads", cfg["name"])
    shutil.copy(os.path.join(SEED, "sample"), sample)
    os.chmod(sample, 0o755)
    subprocess.run(["chown", "-R", f"{USER}:{USER}", home])
    fake_net()
    files = Files([home, "/tmp", "/var/tmp", "/etc", "/dev/shm", "/usr/local/bin"])
    before = set(snapshot())
    libc.prctl(36, 1, 0, 0, 0)                              # PR_SET_CHILD_SUBREAPER
    argv = [sample] if cfg.get("kind") == "elf" or cfg.get("shebang") else [cfg.get("interp", "sh"), sample]
    emit("run", argv=argv)
    proc = subprocess.Popen(["runuser", "-u", USER, "--", *argv], cwd=os.path.join(home, "Downloads"),
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    seen = set(before)
    tree = {proc.pid, os.getpid()}       # orphans of the sample re-parent to us (subreaper)
    end = time.monotonic() + limit
    os.set_blocking(proc.stdout.fileno(), False)
    outbuf = b""
    exited_at = None
    while time.monotonic() < end:
        for pid in sorted(set(snapshot()) - seen):
            d = describe(pid)
            if d is None:
                continue
            seen.add(pid)
            if d["ppid"] in tree:                          # only the sample's own process tree
                tree.add(pid)
                if d["exe"] not in ("/usr/sbin/runuser",):
                    emit("proc", **d)
        files.read()
        try:
            chunk = proc.stdout.read(4096)
            if chunk:
                outbuf = (outbuf + chunk)[-4000:]
        except (OSError, TypeError):
            pass
        if proc.poll() is not None and exited_at is None:
            exited_at = time.monotonic()
            emit("exit", code=proc.returncode)
        try:
            while os.waitpid(-1, os.WNOHANG)[0] > 0:      # reap adopted orphans
                pass
        except ChildProcessError:
            pass
        if exited_at and time.monotonic() - exited_at > 3:   # let children and files settle
            break
        time.sleep(0.05)
    else:
        emit("timeout", limit=limit)
    files.read()
    emit("output", text=outbuf.decode(errors="replace")[-2000:])
    emit("end")
    out.close() if out is not sys.stdout else None
    subprocess.run(["systemctl", "poweroff", "--force"], capture_output=True)


if __name__ == "__main__":
    main()
