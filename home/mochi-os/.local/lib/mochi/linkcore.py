"""linkcore: shared pieces of the Mochi link (MOCHI-OS batch 3).

Nothing here is home-made cryptography. It only wires standard, maintained primitives:
  - identity: one Ed25519 key pair per laptop (python-cryptography), wrapped in a
    self-signed X.509 certificate so TLS can use it
  - transport: TLS 1.3 (Python's ssl / OpenSSL), both sides present certificates, and each
    side pins the other's public key (the friend list is the only trust store)
  - pairing: SPAKE2 (python-spake2) on the short code, then HKDF + HMAC-SHA256 key
    confirmation over both certificates and the TLS certificate actually seen
Frames: one JSON header line, then `n` raw bytes (n may be 0).
"""
import asyncio
import datetime
import hashlib
import hmac
import json
import os
import secrets
import ssl
import sys

HOME = os.path.expanduser("~")
VENV = os.path.join(HOME, ".local/share/mochi/venv")
RUN = os.path.join(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}"), "mochi")
STATE_DIR = os.path.join(HOME, ".local/state/mochi")
CONFIG = os.path.join(HOME, ".config/mochi/config.json")
PORT = 47800
TEST_PORT = 47801
CAPS = ("visits", "files", "windows", "gpu")
DEFAULT_PERMS = {"visits": "ask", "files": "ask", "windows": "ask", "gpu": "never"}
MAX_HEADER = 256 * 1024


def ensure_venv():
    """re-exec under the Mochi venv (spake2, zeroconf live only there)"""
    py = os.path.join(VENV, "bin", "python")
    if os.path.realpath(sys.prefix) != os.path.realpath(VENV):
        if not os.path.exists(py):
            sys.exit("mochi link needs its venv: bash ~/dotfiles/scripts/mochi-os-venv.sh")
        os.execv(py, [py] + sys.argv)


class Instance:
    """the real link, or the loopback "test friend" (its own key, folder, port and socket)"""

    def __init__(self, test=False):
        self.test = test
        self.data = os.path.join(HOME, ".local/share/mochi", "link-test" if test else "link")
        self.port = TEST_PORT if test else PORT
        self.sock = os.path.join(RUN, "link-test.sock" if test else "link.sock")
        self.bind = "127.0.0.1" if test else "0.0.0.0"
        self.state = os.path.join(self.data, "state") if test else STATE_DIR
        self.downloads = os.path.join(self.data, "Downloads") if test else os.path.join(HOME, "Downloads/Mochi")


def load_json(path, default):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def save_json(path, data, mode=0o600):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = f"{path}.tmp{os.getpid()}"
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, mode)
    with os.fdopen(fd, "w") as f:
        json.dump(data, f, indent=1)
    os.replace(tmp, path)


def config(key, default=True):
    v = load_json(CONFIG, {}).get(key, default)
    if isinstance(v, dict):
        return v
    return v is not False


# ------------------------------------------------------------------ identity
def load_identity(data_dir):
    """(cert_pem_path, key_pem_path, cert_der, fingerprint); made once, mode 600"""
    from cryptography import x509
    from cryptography.hazmat.primitives import serialization
    from cryptography.hazmat.primitives.asymmetric import ed25519
    from cryptography.x509.oid import NameOID

    os.makedirs(data_dir, mode=0o700, exist_ok=True)
    os.chmod(data_dir, 0o700)
    kp, cp = os.path.join(data_dir, "key.pem"), os.path.join(data_dir, "cert.pem")
    if not (os.path.exists(kp) and os.path.exists(cp)):
        key = ed25519.Ed25519PrivateKey.generate()
        name = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, "mochi")])
        now = datetime.datetime.now(datetime.timezone.utc)
        cert = (x509.CertificateBuilder().subject_name(name).issuer_name(name)
                .public_key(key.public_key()).serial_number(x509.random_serial_number())
                .not_valid_before(now - datetime.timedelta(days=1))
                .not_valid_after(now + datetime.timedelta(days=365 * 30))
                .add_extension(x509.BasicConstraints(ca=True, path_length=0), critical=True)
                .add_extension(x509.KeyUsage(digital_signature=True, key_cert_sign=True, content_commitment=False,
                                             key_encipherment=False, data_encipherment=False, key_agreement=False,
                                             crl_sign=False, encipher_only=False, decipher_only=False), critical=True)
                .sign(key, None))
        for path, blob in ((kp, key.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8,
                                                  serialization.NoEncryption())),
                           (cp, cert.public_bytes(serialization.Encoding.PEM))):
            fd = os.open(path + ".new", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
            with os.fdopen(fd, "wb") as f:
                f.write(blob)
            os.replace(path + ".new", path)
    for p in (kp, cp):
        os.chmod(p, 0o600)
    with open(cp) as f:
        pem = f.read()
    der = ssl.PEM_cert_to_DER_cert(pem)
    return cp, kp, pem, key_fp(der)


def key_fp(cert_der):
    """the pin: SHA-256 of the certificate's public key (SubjectPublicKeyInfo)"""
    from cryptography import x509
    from cryptography.hazmat.primitives import serialization
    pub = x509.load_der_x509_certificate(cert_der).public_key()
    spki = pub.public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)
    return hashlib.sha256(spki).hexdigest()


def pem_fp(pem):
    return key_fp(ssl.PEM_cert_to_DER_cert(pem))


# ------------------------------------------------------------------ TLS
def _base(ctx, cert, key):
    ctx.minimum_version = ssl.TLSVersion.TLSv1_3
    ctx.load_cert_chain(cert, key)
    return ctx


def server_ctx(cert, key, friend_pems):
    """friends present their certificate (verified against the friend list); a connection
    without one may only pair, and only while "add a friend" is open"""
    ctx = _base(ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER), cert, key)
    ctx.verify_mode = ssl.CERT_OPTIONAL
    if friend_pems:
        ctx.load_verify_locations(cadata="\n".join(friend_pems))
    return ctx


def client_ctx(cert, key, friend_pem):
    ctx = _base(ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT), cert, key)
    ctx.check_hostname = False
    ctx.verify_mode = ssl.CERT_REQUIRED
    ctx.load_verify_locations(cadata=friend_pem)
    return ctx


def pairing_ctx():
    """pairing only: no certificate from us yet, the host's is checked by SPAKE2 confirmation"""
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    ctx.minimum_version = ssl.TLSVersion.TLSv1_3
    ctx.check_hostname = False
    ctx.verify_mode = ssl.CERT_NONE
    return ctx


def peer_der(writer):
    so = writer.get_extra_info("ssl_object")
    return so.getpeercert(binary_form=True) if so else None


# ------------------------------------------------------------------ frames
async def send(writer, obj, data=b""):
    obj = dict(obj)
    obj["n"] = len(data)
    writer.write(json.dumps(obj, separators=(",", ":")).encode() + b"\n" + data)
    await writer.drain()


async def recv(reader, max_data=1 << 20, timeout=None):
    async def go():
        line = await reader.readuntil(b"\n")
        if len(line) > MAX_HEADER:
            raise ValueError("header too big")
        obj = json.loads(line)
        if not isinstance(obj, dict):
            raise ValueError("bad frame")
        n = int(obj.get("n", 0))
        if n < 0 or n > max_data:
            raise ValueError("frame too big")
        data = await reader.readexactly(n) if n else b""
        return obj, data
    return await (asyncio.wait_for(go(), timeout) if timeout else go())


def close(writer):
    try:
        writer.close()
    except Exception:
        pass


# ------------------------------------------------------------------ pairing (SPAKE2)
def new_code():
    """6 digits shown as 123-456; one try per "add a friend" window"""
    n = secrets.randbelow(10 ** 6)
    return f"{n // 1000:03d}-{n % 1000:03d}"


def norm_code(code):
    return "".join(c for c in str(code) if c.isdigit())


def _confirm_keys(k):
    from cryptography.hazmat.primitives import hashes
    from cryptography.hazmat.primitives.kdf.hkdf import HKDF
    out = HKDF(algorithm=hashes.SHA256(), length=64, salt=None, info=b"mochi-link pair confirm v1").derive(k)
    return out[:32], out[32:]          # host key, joiner key


def _canon(obj):
    return json.dumps(obj, sort_keys=True, separators=(",", ":")).encode()


def _mac(k, role, parts):
    return hmac.new(k, role + b"|" + _canon(parts), hashlib.sha256).hexdigest()


async def pair_as_joiner(reader, writer, code, my_pem, my_profile):
    """we typed the code. returns (host_pem, host_profile) or raises ValueError"""
    from spake2 import SPAKE2_A
    tls_host_fp = key_fp(peer_der(writer))
    s = SPAKE2_A(norm_code(code).encode(), idA=b"mochi-join", idB=b"mochi-host")
    await send(writer, {"op": "pair", "spake": s.start().hex()})
    m, _ = await recv(reader, timeout=30)
    if m.get("no"):
        raise ValueError(m["no"])
    k = s.finish(bytes.fromhex(m["spake"]))
    kh, kj = _confirm_keys(k)
    host_pem, host_profile = m.get("cert"), m.get("profile") or {}
    if not isinstance(host_pem, str) or pem_fp(host_pem) != tls_host_fp:
        raise ValueError("the other laptop's key doesn't match its connection")
    # 1) the host proves it knows the code, bound to the certificate this TLS session used
    if not hmac.compare_digest(str(m.get("mac", "")), _mac(kh, b"host", [tls_host_fp, host_profile])):
        raise ValueError("wrong code")
    # 2) we prove it too, binding our certificate to the host's
    my_fp = pem_fp(my_pem)
    await send(writer, {"cert": my_pem, "profile": my_profile,
                        "mac": _mac(kj, b"join", [tls_host_fp, my_fp, my_profile])})
    m2, _ = await recv(reader, timeout=30)
    if not m2.get("ok"):
        raise ValueError(m2.get("no") or "the other laptop said no")
    return host_pem, host_profile


async def pair_as_host(reader, writer, first, code, my_pem, my_profile):
    """we showed the code; `first` is the joiner's opening frame. returns (join_pem, join_profile)"""
    from spake2 import SPAKE2_B
    s = SPAKE2_B(norm_code(code).encode(), idA=b"mochi-join", idB=b"mochi-host")
    msg = s.start()
    k = s.finish(bytes.fromhex(str(first.get("spake", ""))))
    kh, kj = _confirm_keys(k)
    my_fp = pem_fp(my_pem)
    await send(writer, {"spake": msg.hex(), "cert": my_pem, "profile": my_profile,
                        "mac": _mac(kh, b"host", [my_fp, my_profile])})
    m, _ = await recv(reader, timeout=30)
    join_pem, join_profile = m.get("cert"), m.get("profile") or {}
    if not isinstance(join_pem, str):
        raise ValueError("no certificate")
    join_fp = pem_fp(join_pem)
    if not hmac.compare_digest(str(m.get("mac", "")), _mac(kj, b"join", [my_fp, join_fp, join_profile])):
        await send(writer, {"no": "wrong code"})
        raise ValueError("wrong code")
    return join_pem, join_profile
