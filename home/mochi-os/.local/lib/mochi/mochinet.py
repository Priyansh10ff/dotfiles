"""Shared network bits for Mochi OS helpers (mochi-xray, mochi-guard).

ConnectionSource is the one interface batch 2+ can swap: anything with .poll() -> list[Conn].
v1 is SsSource: `ss -tunpiH state established` (your own processes' sockets, no root).
"""
import concurrent.futures as cf
import ipaddress
import re
import socket
import subprocess
import threading

# ---------------------------------------------------------------- connection sources
class Conn:
    __slots__ = ("proto", "pid", "comm", "ip", "port", "tx", "rx")

    def __init__(self, proto, pid, comm, ip, port, tx=None, rx=None):
        self.proto, self.pid, self.comm, self.ip, self.port, self.tx, self.rx = proto, pid, comm, ip, port, tx, rx


class ConnectionSource:
    """Interface: poll() returns the current remote connections (list of Conn)."""

    def poll(self):
        raise NotImplementedError


class SsSource(ConnectionSource):
    USERS = re.compile(r'\("([^"]*)",pid=(\d+),fd=\d+\)')
    TX = re.compile(r"bytes_sent:(\d+)")
    RX = re.compile(r"bytes_received:(\d+)")

    def poll(self):
        try:
            out = subprocess.run(["ss", "-tunpiH", "state", "established"], capture_output=True, text=True,
                                 timeout=3).stdout
        except (OSError, subprocess.SubprocessError):
            return []
        conns, cur = [], None
        for line in out.splitlines():
            if not line.startswith((" ", "\t")):
                # proto Recv-Q Send-Q local peer users  (state column is dropped by the filter)
                parts = line.split()
                if len(parts) < 5:
                    cur = None
                    continue
                proto, peer = parts[0], parts[4]
                host, _, port = peer.rpartition(":")
                host = host.strip("[]").split("%")[0]
                try:
                    ip = ipaddress.ip_address(host)
                except ValueError:
                    cur = None
                    continue
                if ip.is_loopback or ip.is_link_local or ip.is_multicast or ip.is_unspecified:
                    cur = None
                    continue
                if getattr(ip, "ipv4_mapped", None):
                    ip = ip.ipv4_mapped
                users = self.USERS.findall(line)
                cur = []
                for comm, pid in users[:1]:
                    c = Conn(proto, int(pid), comm, str(ip), int(port) if port.isdigit() else 0)
                    cur.append(c)
                    conns.append(c)
            elif cur:
                tx, rx = self.TX.search(line), self.RX.search(line)
                for c in cur:
                    c.tx = int(tx.group(1)) if tx else None
                    c.rx = int(rx.group(1)) if rx else None
        return conns


def make_source():
    return SsSource()


# ---------------------------------------------------------------- names and countries
KNOWN = {"1e100.net": "google", "googleusercontent.com": "google cloud", "amazonaws.com": "amazon aws",
         "cloudfront.net": "amazon cloudfront", "akamaitechnologies.com": "akamai", "akamaiedge.net": "akamai",
         "fastly.net": "fastly", "cloudflare.com": "cloudflare", "githubusercontent.com": "github",
         "spotify.com": "spotify", "scdn.co": "spotify"}
SECOND_LEVEL = {"co", "com", "net", "org", "ac", "gov", "edu"}


def short_name(host):
    """lb-140-82-112-26-iad.github.com -> github.com; ...1e100.net -> google"""
    parts = host.split(".")
    if len(parts) < 2:
        return host
    n = 3 if len(parts) >= 3 and parts[-2] in SECOND_LEVEL and len(parts[-1]) == 2 else 2
    base = ".".join(parts[-n:])
    return KNOWN.get(base, base)


class Names:
    def __init__(self):
        self.cache = {}
        self.pool = cf.ThreadPoolExecutor(max_workers=4)
        self.pending = {}

    def get(self, ip):
        """name, "" (no name), or None (not known yet)"""
        if ip in self.cache:
            return self.cache[ip]
        fut = self.pending.get(ip)
        if fut is None:
            self.pending[ip] = (self.pool.submit(self._lookup, ip), 0)
            return None
        fut, tries = fut
        if fut.done():
            r = fut.result()
            del self.pending[ip]
            if r is None and tries < 2:          # timed out: ask again
                self.pending[ip] = (self.pool.submit(self._lookup, ip), tries + 1)
                return None
            self.cache[ip] = r or ""
            return self.cache[ip]
        return None

    @staticmethod
    def _lookup(ip):
        done = {}

        def go():
            try:
                done["n"] = socket.gethostbyaddr(ip)[0].rstrip(".").lower()
            except socket.herror:
                done["n"] = ""                      # no reverse name
            except OSError:
                pass                                # resolver trouble: unknown, retried
        th = threading.Thread(target=go, daemon=True)
        th.start()
        th.join(3.0)
        return done.get("n")


