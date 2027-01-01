#!/usr/bin/env python3
"""I riquadri ```nft della lezione: le righe che lo studente scrive a mano con l'editor.
nft-blocco.py <lezione.md> <N>                          stampa il riquadro N
nft-blocco.py <lezione.md> <N> sotto|sopra <regex> [catena...] < file   il file con il riquadro inserito in ogni catena detta
nft-blocco.py <lezione.md> <N> catena <nome> < file     il file con quella catena sostituita dal riquadro"""
import re, sys
b = re.findall(r"^```nft\n(.*?)^```$", open(sys.argv[1], encoding="utf-8").read(), re.S | re.M)[int(sys.argv[2]) - 1].splitlines()
if len(sys.argv) == 3: print("\n".join(b)); sys.exit()
modo, chi, dove = sys.argv[3], sys.argv[4], sys.argv[5:]
out = []; c = None; fatto = 0; salta = False
for r in sys.stdin.read().splitlines():
    m = re.match(r"\tchain (\w+) ", r)
    if m:
        c = m.group(1)
        if modo == "catena" and c == chi: out += b; salta = True; fatto += 1
    if salta:
        if r == "\t}": salta = False
        continue
    q = modo != "catena" and c in dove and re.search(chi, r)
    if q and modo == "sopra": out += b; fatto += 1
    out.append(r)
    if q and modo == "sotto": out += b; fatto += 1
if fatto != (1 if modo == "catena" else len(dove)): sys.exit(f"nft-blocco: {fatto} inserimenti")
print("\n".join(out))
