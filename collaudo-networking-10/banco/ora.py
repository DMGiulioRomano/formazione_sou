#!/usr/bin/env python3
"""L'ora esatta del banco: server NTP (stratum 1, l'ora dell'host) sugli indirizzi dati. Il banco dell'autore non ne aveva:
senza, gli orologi delle VM non generano il traffico di fondo che su un banco vero attraversa il router."""
import selectors, socket, struct, sys, time
s = selectors.DefaultSelector()
for a in sys.argv[1:]:
    k = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); k.bind((a, 123)); s.register(k, 1)
def ts(t): i = int(t); return struct.pack("!II", (i + 2208988800) & 0xffffffff, int((t - i) * 2**32))
while True:
    for k, _ in s.select():
        d, da = k.fileobj.recvfrom(512); t = time.time()
        if len(d) < 48: continue
        v = (d[0] >> 3) & 7
        k.fileobj.sendto(bytes([(v << 3) | 4, 1, d[2], 0xEC]) + struct.pack("!II4s", 16, 16, b"GPS\0") + ts(t) + d[40:48] + ts(t) + ts(time.time()), da)
