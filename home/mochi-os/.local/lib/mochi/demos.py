"""Shared bits for the Mochi demos (MOCHI-OS-4): LAN address, QR codes as SVG, and the
radar's "is this network mine?" answer. Imported by mochi-qrreads, mochi-shouts and mochi-pocket.
"""
import importlib.machinery
import importlib.util
import io
import json
import os
import socket
import subprocess

HOME = os.path.expanduser("~")
RADAR_CONF = os.path.join(HOME, ".config/mochi/radar.json")


def lan_ip():
    """the address other devices on this Wi-Fi reach us at (no packet is sent: UDP connect only picks a route)"""
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("192.0.2.1", 9))      # TEST-NET-1: never routed anywhere, just selects the default interface
        ip = s.getsockname()[0]
    except OSError:
        ip = ""
    finally:
        s.close()
    return ip if ip and not ip.startswith("127.") else ""


def qr_svg(text, ink="#4a3530", paper="#fffaf5", scale=8):
    import segno
    q = segno.make(text, error="m")
    buf = io.BytesIO()
    q.save(buf, kind="svg", scale=scale, dark=ink, light=paper, border=2, xmldecl=False, svgns=True)
    return buf.getvalue().decode()


def _load(name, path):
    loader = importlib.machinery.SourceFileLoader(name, path)
    spec = importlib.util.spec_from_loader(name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


def network_mine():
    """(net dict or None, mine True/False/None): the radar's answer for the current network"""
    try:
        radar = _load("mochi_radar", os.path.join(HOME, ".local/bin/mochi-radar"))
        net = radar.network()
    except Exception:
        return None, None
    if not net:
        return None, None
    try:
        with open(RADAR_CONF) as f:
            c = json.load(f)
    except (OSError, ValueError):
        c = {}
    return net, (c.get("networks", {}).get(net["id"], {}) or {}).get("mine")


def geo():
    """X-ray's local country database (DB-IP lite), or None"""
    try:
        xr = _load("mochi_xray", os.path.join(HOME, ".local/bin/mochi-xray"))
        return xr.Geo()
    except Exception:
        return None


def battery():
    """(percent, charging) from sysfs, or (None, None)"""
    base = "/sys/class/power_supply"
    try:
        for n in os.listdir(base):
            p = os.path.join(base, n)
            try:
                if open(os.path.join(p, "type")).read().strip() != "Battery":
                    continue
                pct = int(open(os.path.join(p, "capacity")).read().strip())
                st = open(os.path.join(p, "status")).read().strip().lower()
                return pct, st in ("charging", "full")
            except (OSError, ValueError):
                continue
    except OSError:
        pass
    return None, None


def notify(title, body=""):
    try:
        subprocess.Popen(["notify-send", "-a", "mochi", title, body], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        pass


# ------------------------------------------------------------------ Bluetooth (BlueZ over D-Bus, venv: dbus-fast)
async def bt_bus():
    from dbus_fast import BusType
    from dbus_fast.aio import MessageBus
    return await MessageBus(bus_type=BusType.SYSTEM).connect()


async def bt_adapter(bus):
    """(adapter path, Adapter1 interface, Properties interface) of the first powered adapter, or (None, None, None)"""
    om = bus.get_proxy_object("org.bluez", "/", await bus.introspect("org.bluez", "/")).get_interface("org.freedesktop.DBus.ObjectManager")
    objs = await om.call_get_managed_objects()
    for path, ifs in objs.items():
        a = ifs.get("org.bluez.Adapter1")
        if a and a.get("Powered") and a["Powered"].value:
            obj = bus.get_proxy_object("org.bluez", path, await bus.introspect("org.bluez", path))
            return path, obj.get_interface("org.bluez.Adapter1"), obj.get_interface("org.freedesktop.DBus.Properties")
    return None, None, None


async def bt_devices(bus):
    om = bus.get_proxy_object("org.bluez", "/", await bus.introspect("org.bluez", "/")).get_interface("org.freedesktop.DBus.ObjectManager")
    objs = await om.call_get_managed_objects()
    out = []
    for path, ifs in objs.items():
        d = ifs.get("org.bluez.Device1")
        if not d:
            continue
        g = lambda k, dflt=None: d[k].value if k in d else dflt
        out.append({"path": path, "addr": g("Address", ""), "name": g("Alias", "") or g("Name", ""),
                    "rssi": g("RSSI"), "paired": bool(g("Paired", False)), "connected": bool(g("Connected", False)),
                    "icon": g("Icon", "")})
    return out


async def bt_scan(bus, seconds=4.0):
    """a short discovery burst; returns devices with fresh RSSI. Stops discovery afterwards."""
    import asyncio
    from dbus_fast import Variant
    path, ad, _ = await bt_adapter(bus)
    if not ad:
        return None
    try:
        await ad.call_set_discovery_filter({"Transport": Variant("s", "auto"), "DuplicateData": Variant("b", True)})
    except Exception:
        pass
    started = False
    try:
        await ad.call_start_discovery()
        started = True
    except Exception:
        pass   # someone else is already discovering: their results are just as good
    await asyncio.sleep(seconds)
    devs = await bt_devices(bus)
    if started:
        try:
            await ad.call_stop_discovery()
        except Exception:
            pass
    return devs


def short_mac(addr):
    """shown, never stored: only the last two bytes"""
    p = str(addr).split(":")
    return "…" + ":".join(p[-2:]).lower() if len(p) >= 2 else "…"


def home():
    """{"lat", "lon", "cc"} of this laptop's time zone city (tzdata's zone1970.tab), no network"""
    try:
        zone = os.path.realpath("/etc/localtime").split("/zoneinfo/", 1)[1]
        with open("/usr/share/zoneinfo/zone1970.tab") as f:
            for line in f:
                if line.startswith("#"):
                    continue
                p = line.rstrip("\n").split("\t")
                if len(p) >= 3 and p[2] == zone:
                    c = p[1]
                    i = max(c.rfind("+"), c.rfind("-"))
                    la, lo = c[:i], c[i:]

                    def deg(s, w):
                        sign = -1 if s[0] == "-" else 1
                        s = s[1:]
                        d, m, sec = int(s[:w]), int(s[w:w + 2]), int(s[w + 2:w + 4] or 0)
                        return sign * (d + m / 60 + sec / 3600)
                    return {"lat": round(deg(la, 2), 2), "lon": round(deg(lo, 3), 2), "cc": p[0].split(",")[0]}
    except (OSError, IndexError, ValueError):
        pass
    return {"lat": 20.0, "lon": 78.0, "cc": ""}
