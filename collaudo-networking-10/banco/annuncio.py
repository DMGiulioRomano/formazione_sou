#!/usr/bin/env python3
"""Un annuncio «estraneo» su un cavo del banco, mandato dall'host (che non ha IPv6) come trama grezza.
annuncio.py <bridge> <prefisso/64 senza /64> [durata prefisso] [durata router]   predefinite 60 60"""
import socket, struct, sys
br, pre = sys.argv[1], socket.inet_pton(socket.AF_INET6, sys.argv[2])
vp = int(sys.argv[3]) if len(sys.argv) > 3 else 60; vr = int(sys.argv[4]) if len(sys.argv) > 4 else 60
mac = bytes.fromhex("0200000000ee"); src = socket.inet_pton(socket.AF_INET6, "fe80::ff:fe00:ee"); dst = socket.inet_pton(socket.AF_INET6, "ff02::1")
opz = struct.pack("!BBBBIII", 3, 4, 64, 0xc0, vp, vp // 2, 0) + pre + b"\x01\x01" + mac
def icmp(c): return struct.pack("!BBHBBHII", 134, 0, c, 64, 0, vr, 0, 0) + opz
c = icmp(0); d = src + dst + struct.pack("!II", len(c), 58) + c
s = sum(struct.unpack(f"!{len(d)//2}H", d))
while s >> 16: s = (s & 0xffff) + (s >> 16)
c = icmp(~s & 0xffff)
t = bytes.fromhex("333300000001") + mac + b"\x86\xdd" + struct.pack("!IHBB", 6 << 28, len(c), 58, 255) + src + dst + c
k = socket.socket(socket.AF_PACKET, socket.SOCK_RAW); k.bind((br, 0)); k.send(t); print(f"annuncio {sys.argv[2]}/64 su {br}: {len(t)} byte")
