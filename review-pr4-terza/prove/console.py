#!/usr/bin/env python3
"""console.py VM PASSI...: guida la console seriale della VM come farebbe chi sta davanti allo schermo.
Un passo è  aspetta:TESTO[:SECONDI]  invia:TESTO (\\r \\e[B ^E ^X ammessi)  dormi:SECONDI"""
import socket, sys, time, re
s = socket.socket(socket.AF_UNIX); s.connect(f"/home/user/banco/run/{sys.argv[1]}.ser"); s.setblocking(False)
buf = ""
def leggi():
    global buf
    try:
        d = s.recv(65536).decode("utf-8", "replace"); buf += d
    except BlockingIOError:
        time.sleep(0.2)
for p in sys.argv[2:]:
    v, _, a = p.partition(":")
    if v == "aspetta":
        m = re.match(r"(.*?)(?::(\d+))?$", a); t, n = m.group(1), int(m.group(2) or 300); fine = time.time() + n
        while not re.search(t, buf):
            leggi()
            if time.time() > fine:
                print(f"SCADUTO dopo {n} s: {t!r}\n--- ultime righe\n{buf[-1500:]}"); sys.exit(1)
        buf = buf[re.search(t, buf).end():]; print(f"visto {t!r}")
    elif v == "invia":
        a = a.replace("\\r", "\r").replace("\\e", "\x1b"); a = re.sub(r"\^([A-Z])", lambda m: chr(ord(m.group(1)) - 64), a)
        for c in ([a] if a.startswith("\x1b") else a): s.send(c.encode()); time.sleep(0.05)
        print(f"inviato {p[6:]!r}")
    elif v == "dormi": time.sleep(float(a))
