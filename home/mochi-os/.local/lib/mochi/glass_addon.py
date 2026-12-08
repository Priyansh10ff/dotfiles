"""mitmdump addon for Mochi's glass pipe (MOCHI-OS #35). Loaded only for one bubble.

Writes one JSON line per request to the bubble's glass/flows.jsonl (inside the bubble's
folder, deleted when the bubble pops): time, method, host, path, the body's field names,
a short plain summary, whether it looks like tracking, and the first 4 KB of the body.
TLS handshakes the app refuses (certificate pinning) are recorded as "blocked".
"""
import json
import re
import time
from urllib.parse import parse_qsl, urlsplit

from mitmproxy import ctx

TRACK = re.compile(r"(device[_-]?id|android[_-]?id|advertis|idfa|gaid|install(ed)?[_-]?(apps|packages)|imei|"
                   r"mac[_-]?addr|latitude|longitude|\blat\b|\blon\b|\blng\b|geo|location|fingerprint|serial|hwid|"
                   r"machine[_-]?id|user[_-]?agent|screen[_-]?(size|res)|timezone|locale|session[_-]?id|tracking|"
                   r"analytics|telemetry)", re.I)
PLAIN = {"device_id": "device id", "deviceid": "device id", "installed_apps": "installed apps", "apps": "apps",
         "lat": "location", "lon": "location", "lng": "location", "latitude": "location", "longitude": "location",
         "screen": "screen size", "screen_size": "screen size", "v": "version", "version": "version"}


def field_names(flow):
    names = [k for k, _ in parse_qsl(urlsplit(flow.request.url).query, keep_blank_values=True)]
    body = flow.request.get_content(strict=False) or b""
    ctype = flow.request.headers.get("content-type", "")
    if body:
        try:
            obj = json.loads(body)
            stack = [(obj, 0)]
            while stack:
                o, depth = stack.pop()
                if isinstance(o, dict):
                    for k, v in o.items():
                        names.append(str(k))
                        if depth < 1:
                            stack.append((v, depth + 1))
                elif isinstance(o, list) and o and depth < 1:
                    stack.append((o[0], depth + 1))
        except ValueError:
            if "form" in ctype:
                names += [k for k, _ in parse_qsl(body.decode(errors="replace"), keep_blank_values=True)]
    seen, out = set(), []
    for n in names:
        if n not in seen:
            seen.add(n)
            out.append(n)
    return out[:40]


class Glass:
    def load(self, loader):
        loader.add_option("glass_out", str, "", "where Mochi's glass pipe writes flows")

    def write(self, rec):
        if ctx.options.glass_out:
            with open(ctx.options.glass_out, "a") as f:
                f.write(json.dumps(rec) + "\n")

    def request(self, flow):
        fields = field_names(flow)
        nosy = [f for f in fields if TRACK.search(f)]
        plain = ", ".join(dict.fromkeys(PLAIN.get(f.lower(), f.replace("_", " ")) for f in fields[:8]))
        if not fields:
            path = flow.request.path.split("?")[0].lower()
            plain = "version check" if "update" in path or "version" in path else ""
        body = (flow.request.get_content(strict=False) or b"")[:4096]
        self.write({"t": "req", "time": time.time(), "method": flow.request.method, "host": flow.request.pretty_host,
                    "path": flow.request.path[:300], "fields": fields, "summary": plain, "nosy": nosy,
                    "size": len(flow.request.raw_content or b""), "body": body.decode(errors="replace")})

    def tls_failed_client(self, data):
        sni = getattr(data.context.client, "sni", None) or "?"
        self.write({"t": "blocked", "time": time.time(), "host": sni,
                    "why": "the app refused the inspection certificate (pinning)"})


addons = [Glass()]
