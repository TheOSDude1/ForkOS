#!/usr/bin/python3
"""ForkOS (GPL-3.0-or-later): mouse e tastiera finti per le prove (solo nel container).
Parla direttamente con KWin (protocollo org_kde_kwin_fake_input).
  tocco.py muovi X Y | clic X Y | destro X Y | tasti CODICE+CODICE ... | pausa SECONDI"""
import os, socket, struct, sys, time

s = socket.socket(socket.AF_UNIX); s.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"]))


def send(obj, op, body=b""):
    s.sendall(struct.pack("=II", obj, (8 + len(body)) << 16 | op) + body)


def string(t):
    b = t.encode() + b"\0"
    return struct.pack("=I", len(b)) + b + b"\0" * (-len(b) % 4)


def fixed(v):
    return struct.pack("=i", int(float(v) * 256))


send(1, 1, struct.pack("=I", 2)); send(1, 0, struct.pack("=I", 3))      # registro, sincronizza
buf, found = b"", None
while True:
    buf += s.recv(65536); done = False
    while len(buf) >= 8:
        obj, x = struct.unpack("=II", buf[:8]); n = x >> 16
        if len(buf) < n:
            break
        body, buf = buf[8:n], buf[n:]
        if obj == 2 and x & 0xffff == 0:
            name, ln = struct.unpack("=II", body[:8])
            if body[8:8 + ln - 1] == b"org_kde_kwin_fake_input":
                found = name, struct.unpack("=I", body[-4:])[0]
        if obj == 3:
            done = True
    if done:
        break
if not found:
    sys.exit("fake_input non disponibile")
v = min(found[1], 4)
send(2, 0, struct.pack("=I", found[0]) + string("org_kde_kwin_fake_input") + struct.pack("=II", v, 4))
send(4, 0, string("prova") + string("prova"))
a = sys.argv[1:]
while a:
    c = a.pop(0)
    if c in ("muovi", "clic", "destro"):
        x, y = float(a.pop(0)), float(a.pop(0))
        for d in (12, 6, 0):                                             # qualche passo, come una mano
            send(4, 9, fixed(x - d) + fixed(y)); time.sleep(0.03)
        if c != "muovi":
            b = 0x110 if c == "clic" else 0x111
            send(4, 2, struct.pack("=II", b, 1)); time.sleep(0.05); send(4, 2, struct.pack("=II", b, 0))
    elif c == "tasti":
        keys = [int(k) for k in a.pop(0).split("+")]
        for k in keys:
            send(4, 10, struct.pack("=II", k, 1)); time.sleep(0.02)
        for k in reversed(keys):
            send(4, 10, struct.pack("=II", k, 0)); time.sleep(0.02)
    elif c == "pausa":
        time.sleep(float(a.pop(0)))
time.sleep(0.1)
