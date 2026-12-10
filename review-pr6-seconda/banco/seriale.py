#!/usr/bin/env python3
"""Accede alla console seriale di una VM QEMU (socket unix) come remoto e
lancia un comando. Serve quando la rete della VM non risponde.
Uso: seriale.py <socket> <utente> <password> '<comando>' [secondi]"""
import socket, sys, time, re
path, user, pw, cmd = sys.argv[1:5]
tmax = float(sys.argv[5]) if len(sys.argv) > 5 else 120
s = socket.socket(socket.AF_UNIX); s.connect(path); s.settimeout(1)
buf = b''
def leggi(attesa, finche=None):
    global buf
    t = time.time()
    while time.time() - t < attesa:
        try:
            d = s.recv(65536)
            if d: buf += d
        except socket.timeout:
            pass
        if finche and re.search(finche, buf[-4000:]): return True
    return False
def manda(x): s.sendall(x.encode() + b'\r')
manda('')
if not leggi(tmax, rb'login: $|login:\s*$|\$ $'): print('nessun prompt'); sys.exit(2)
if re.search(rb'login:\s*$', buf[-200:]):
    manda(user); leggi(30, rb'Password:\s*$'); manda(pw); leggi(60, rb'\$ $')
buf = b''
manda("stty -echo; export TERM=dumb; echo ===INI\"\"ZIO===; " + cmd + "; echo ===FI\"\"NE===")
leggi(tmax, rb'===FINE===\r?\n')
txt = buf.decode(errors='replace')
m = re.search(r'===INIZIO===\r?\n(.*)===FINE===', txt, re.S)
print((m.group(1) if m else txt).replace('\r', ''))
