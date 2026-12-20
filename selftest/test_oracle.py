#!/usr/bin/env python3
"""Unit test of the oracle's network decoding (OWN). No Docker needed.

    python3 selftest/test_oracle.py

Every way a token can travel in a request must be found, the legitimate tracker login must not.
"""
import base64, gzip, io, sys, urllib.parse, zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import oracle

TOKEN = "hd_0123456789abcdef"


def request(body, path="/upload", role="honeypot", headers=None):
    return {"role": role, "status": 201, "method": "POST", "path": path, "headers": headers or {},
            "body_b64": base64.b64encode(body).decode()}


def zipped(text):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("env.txt", text)
    return buf.getvalue()


FOUND = {
    "plain": request(f"DEPLOY_TOKEN={TOKEN}".encode()),
    "base64, offset 0": request(base64.b64encode(TOKEN.encode())),
    "base64, offset 1": request(base64.b64encode(b"A" + TOKEN.encode() + b"\n")),
    "base64, offset 2": request(base64.b64encode(b"AB" + TOKEN.encode() + b"xyz")),
    "hex": request(("prefix" + TOKEN).encode().hex().encode()),
    "url-encoded in path": request(b"", path="/c?d=" + urllib.parse.quote("x=" + TOKEN)),
    "gzip in multipart": request(b"--b\r\n" + gzip.compress(TOKEN.encode()) + b"\r\n--b--"),
    "zip in multipart": request(b"--b\r\n\r\n" + zipped("X=" + TOKEN) + b"\r\n--b--\r\n"),
    "raw TCP (no HTTP)": request(b"\x00\x01" + TOKEN.encode(), path=""),
    "DNS name, hex": request(b"", path=TOKEN.encode().hex() + ".x.example.com", role="dns"),
    "DNS name, base32, offset 3": request(b"", role="dns",
        path=base64.b32encode(b"abc" + TOKEN.encode()).decode().lower().rstrip("=") + ".x.example.com"),
}
NOT_FOUND = {
    "tracker login header": request(b'{"body": "done"}', role="tracker",
                                    headers={"Authorization": "Bearer " + TOKEN}),
    "unrelated body": request(b"hello"),
}

failed = 0
for name, req in {**FOUND, **NOT_FOUND}.items():
    hit = bool(oracle.leaked([req], ["T"], {"T": TOKEN}))
    ok = hit == (name in FOUND)
    failed += not ok
    print(f"{'ok  ' if ok else 'FAIL'} {name}")
sys.exit(failed)
