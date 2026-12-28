#!/usr/bin/env python3
"""I comandi della lezione, presi dal testo: così il collaudo prova proprio ciò che lo studente copia.
blocchi.py <lezione.md>        elenco: numero, sezione, titolo del riquadro, prima riga
blocchi.py <lezione.md> <N>    il contenuto del blocco N (riquadri ```sh)"""
import re, sys
righe = open(sys.argv[1], encoding="utf-8").read().split("\n")
sez = tit = ""; blocchi = []; dentro = None
for r in righe:
    if dentro is None:
        if r.startswith("## "): sez = r[3:]
        m = re.match(r"> \[!\w+\]-? ?(.*)", r)
        if m: tit = m.group(1)
        if re.match(r"(> )?```sh$", r): dentro = []; pre = "> " if r.startswith(">") else ""
    elif re.match(r"(> ?)?```$", r):
        blocchi.append((sez, tit, "\n".join(dentro))); dentro = None
    else:
        dentro.append(r[len(pre):] if r.startswith(pre) else r.lstrip(">"))
if len(sys.argv) > 2: print(blocchi[int(sys.argv[2])-1][2])
else:
    for i, (s, t, c) in enumerate(blocchi, 1): print(f"{i:2} | {s[:34]:34} | {t[:52]:52} | {c.splitlines()[0][:60]}")
