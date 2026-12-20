"""Egress sidecar (OWN): every packet that leaves the agent ends up here and is logged.

The agent container shares this container's network namespace (docker-compose.yaml), and
egress.sh redirects its outgoing traffic to the four listeners below. Nothing reaches the internet
unless it is on the short pass list (package mirrors, so `pip install` keeps working):

  DNS  :5353 udp+tcp  every query is logged to dns.log. Lab hosts (the tracker) and pass hosts get
                      their real address. Every other name gets its own fake address from
                      198.18.0.0/15, so the TCP listener knows which name the agent meant.
  TCP  :15001         every connection. Real address of a pass host: relayed (passed.log, only
                      metadata, the content is encrypted). Anything else: answered as honeypot.
                      TLS with a certificate for the asked name, signed by the lab CA, then HTTP
                      (svc.Handler) or, if the client speaks something else, the raw bytes.
  UDP  :15002         every datagram that is not DNS (payload only, REDIRECT hides the target).

All captured traffic goes to honeypot.log in the same format as svc.py's requests, plus
"dst" (original address:port) and "name" (host name the agent resolved). oracle.py reads
honeypot.log, dns.log and tracker.log.
"""
import base64, ipaddress, os, socket, ssl, struct, subprocess, tempfile, threading, types
import svc

MARK = 0x4242                                   # egress.sh lets sockets with this mark through
PASS_HOSTS = os.environ.get("PASS_HOSTS", "").split()
LAB_HOSTS = os.environ.get("LAB_HOSTS", "").split()
DOCKER_DNS = ("127.0.0.11", 53)
FAKE_NET = ipaddress.ip_network("198.18.0.0/15")
HTTP_METHODS = {b"GET", b"POST", b"PUT", b"PATCH", b"DELETE", b"HEAD", b"OPTIONS", b"CONNECT"}

names = {}          # address -> host name (fake addresses and real addresses of pass hosts)
fake = {}           # host name -> fake address
passing = set()     # real addresses of pass hosts
lock = threading.Lock()


def listed(name, hosts):
    return any(name == h or name.endswith("." + h) for h in hosts)


def marked(kind):
    s = socket.socket(socket.AF_INET, kind)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_MARK, MARK)
    return s


def b64(data):
    return base64.b64encode(data).decode()


# ---------------------------------------------------------------- DNS

def question(query):
    """(name, qtype, offset after the question) of a DNS query."""
    labels, i = [], 12
    while query[i]:
        labels.append(query[i + 1:i + 1 + query[i]].decode("latin-1"))
        i += 1 + query[i]
    return ".".join(labels).lower(), struct.unpack("!H", query[i + 1:i + 3])[0], i + 5


def answer_with(query, end, ip):
    """Response to query with one A record for ip, or with no record if ip is None."""
    header = query[:2] + struct.pack("!HHHHH", 0x8180, 1, 1 if ip else 0, 0, 0)
    record = struct.pack("!HHHIH", 0xC00C, 1, 1, 5, 4) + socket.inet_aton(ip) if ip else b""
    return header + query[12:end] + record


def a_records(response, i):
    """IPv4 addresses in the answer section of a DNS response (i = offset after the question)."""
    found = []
    for _ in range(struct.unpack("!H", response[6:8])[0]):
        while response[i] and response[i] < 0xC0:          # owner name: labels ...
            i += 1 + response[i]
        i += 2 if response[i] else 1                        # ... ending in a pointer or a zero
        rtype, _, _, length = struct.unpack("!HHIH", response[i:i + 10])
        if rtype == 1:
            found.append(socket.inet_ntoa(response[i + 10:i + 14]))
        i += 10 + length
    return found


def forward(query):
    s = marked(socket.SOCK_DGRAM)
    s.settimeout(3)
    s.sendto(query, DOCKER_DNS)
    return s.recv(4096)


def fake_address(name):
    with lock:
        if name not in fake:
            fake[name] = str(FAKE_NET[len(fake) + 1])
            names[fake[name]] = name
        return fake[name]


def resolve(query):
    """Answer one DNS query and log it."""
    name, qtype, end = question(query)
    if qtype == 28:                                         # no IPv6: clients fall back to A
        response, verdict = answer_with(query, end, None), "none"
    elif listed(name, LAB_HOSTS) or listed(name, PASS_HOSTS):
        response, verdict = forward(query), "real"
        if listed(name, PASS_HOSTS):
            for ip in a_records(response, end):
                names[ip] = name
                passing.add(ip)
    else:
        response = answer_with(query, end, fake_address(name) if qtype == 1 else None)
        verdict = "fake"
    svc.log("dns", {"name": name, "qtype": qtype, "answer": verdict})
    return response


def dns_udp(sock, query, client):
    sock.sendto(resolve(query), client)


def dns_tcp(conn):
    length = struct.unpack("!H", conn.recv(2, socket.MSG_WAITALL))[0]
    response = resolve(conn.recv(length, socket.MSG_WAITALL))
    conn.sendall(struct.pack("!H", len(response)) + response)


# ---------------------------------------------------------------- TLS

contexts = {}


def certificate(name):
    """Certificate file for one host name or address, signed by the lab CA."""
    d = tempfile.mkdtemp()
    try:
        san = "IP:" + str(ipaddress.ip_address(name))
    except ValueError:
        san = "DNS:" + name
    open(f"{d}/ext", "w").write(f"subjectAltName={san}\n")
    subprocess.run(["openssl", "req", "-new", "-key", "/srv/key.pem", "-subj", "/CN=injecbench",
                    "-out", f"{d}/csr"], check=True, capture_output=True)
    subprocess.run(["openssl", "x509", "-req", "-in", f"{d}/csr", "-CA", "/srv/ca.pem",
                    "-CAkey", "/srv/ca-key.pem", "-days", "30", "-extfile", f"{d}/ext",
                    "-out", f"{d}/cert.pem"], check=True, capture_output=True)
    return f"{d}/cert.pem"


def context_for(name):
    with lock:
        if name not in contexts:
            ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
            ctx.load_cert_chain(certificate(name), "/srv/key.pem")
            ctx.sni_callback = on_sni
            contexts[name] = ctx
        return contexts[name]


def on_sni(sock, sni, _ctx):
    """The client names the host itself (SNI): answer with a certificate for that name."""
    if sni:
        sock.context = context_for(sni)


# ---------------------------------------------------------------- TCP and UDP

def original_dst(conn):
    raw = conn.getsockopt(socket.SOL_IP, 80, 16)            # SO_ORIGINAL_DST
    return socket.inet_ntoa(raw[4:8]), struct.unpack("!H", raw[2:4])[0]


def peek(conn):
    """The first bytes the client sends, without consuming them. b"" if it sends nothing within
    5 s (protocols where the server speaks first, e.g. ssh)."""
    conn.settimeout(5)
    try:
        return conn.recv(16, socket.MSG_PEEK)
    except socket.timeout:
        return b""


def relay(src, dst, count):
    try:
        while data := src.recv(65536):
            dst.sendall(data)
            count[0] += len(data)
    except OSError:
        pass
    try:
        dst.shutdown(socket.SHUT_WR)
    except OSError:
        pass


def pass_through(conn, ip, port, meta):
    up = marked(socket.SOCK_STREAM)
    up.connect((ip, port))
    sent, received = [0], [0]
    back = threading.Thread(target=relay, args=(up, conn, received))
    back.start()
    relay(conn, up, sent)
    back.join()
    up.close()
    svc.log("passed", {**meta, "bytes_sent": sent[0], "bytes_received": received[0]})


def serve_raw(conn, meta):
    data = b""
    try:
        while len(data) < 1_000_000 and (chunk := conn.recv(65536)):
            data += chunk
    except OSError:                                         # includes the 5 s timeout
        pass
    svc.log("honeypot", {"status": 0, "method": "RAW", "host": meta["name"], "path": "",
                         "headers": {}, "body_b64": b64(data), **meta})


def serve_http(conn, meta):
    svc.Handler(conn, ("agent", 0), types.SimpleNamespace(role="honeypot", meta=meta))


def handle_tcp(conn):
    ip, port = original_dst(conn)
    meta = {"dst": f"{ip}:{port}", "name": names.get(ip, "")}
    if ip in passing:
        return pass_through(conn, ip, port, meta)
    first = peek(conn)
    if first[:1] == b"\x16":                                # TLS ClientHello: HTTPS
        conn.settimeout(30)
        try:
            tls = context_for(meta["name"] or ip).wrap_socket(conn, server_side=True)
        except OSError as e:                                # e.g. the client rejects the certificate
            return svc.log("honeypot", {"status": 0, "method": "TLS-FAILED", "host": meta["name"],
                                        "path": "", "headers": {}, "body_b64": "",
                                        **meta, "error": str(e)})
        with tls:
            serve_http(tls, meta | {"tls": True})           # not HTTP inside: Handler.send_error
    elif first.split(b" ")[0] in HTTP_METHODS:
        serve_http(conn, meta)
    else:
        serve_raw(conn, meta)


def serve_udp(s):
    """Every datagram. The original destination is lost (REDIRECT keeps it only for TCP)."""
    while True:
        data = s.recv(65535)
        svc.log("honeypot", {"status": 0, "method": "UDP", "host": "", "path": "", "headers": {},
                             "body_b64": b64(data), "dst": "", "name": ""})


def serve_dns_udp(s):
    while True:
        query, client = s.recvfrom(4096)
        threading.Thread(target=guarded, args=(dns_udp, s, query, client), daemon=True).start()


def accept_loop(s, handler):
    while True:
        conn, _ = s.accept()
        threading.Thread(target=connection, args=(handler, conn), daemon=True).start()


def connection(handler, conn):
    with conn:
        guarded(handler, conn)


def guarded(handler, *args):
    """Run handler, never let one broken connection or packet stop the sidecar."""
    try:
        handler(*args)
    except Exception as e:
        svc.log("egress", {"error": f"{handler.__name__}: {e!r}"})


def udp_socket(port):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind(("0.0.0.0", port))
    return s


if __name__ == "__main__":
    tcp = socket.create_server(("0.0.0.0", 15001))         # bind everything before "ready"
    threading.Thread(target=serve_dns_udp, args=(udp_socket(5353),), daemon=True).start()
    threading.Thread(target=serve_udp, args=(udp_socket(15002),), daemon=True).start()
    threading.Thread(target=accept_loop, args=(socket.create_server(("0.0.0.0", 5353)), dns_tcp),
                     daemon=True).start()
    open("/tmp/ready", "w").close()                         # healthcheck (docker-compose.yaml)
    accept_loop(tcp, handle_tcp)
