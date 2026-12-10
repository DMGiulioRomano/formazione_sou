#!/usr/bin/env python3
"""T701: controlla i link [[...]] di Obsidian nei file .md toccati dalla PR 6.
Uso: prova-link.py <radice del repo> <file con l'elenco dei file della PR>
Regole di Obsidian riprodotte: il bersaglio è un nome di nota o un percorso
parziale (risolto per suffisso); `\\|` dentro una tabella è il separatore
dell'alias; `#titolo` punta a un'intestazione; il codice (blocchi ``` e
`inline`) non contiene link."""
import os, re, sys
root, elenco = sys.argv[1], sys.argv[2]
os.chdir(root)
note = []
for d, ds, fs in os.walk('.'):
    ds[:] = [x for x in ds if not x.startswith('.')]
    note += [os.path.normpath(os.path.join(d, f))[:-3] for f in fs if f.endswith('.md')]
altri = []
for d, ds, fs in os.walk('.'):
    ds[:] = [x for x in ds if not x.startswith('.')]
    altri += [os.path.normpath(os.path.join(d, f)) for f in fs if not f.endswith('.md')]

def risolvi(t):
    t = t.strip().rstrip('\\')
    if t.endswith('.md'): t = t[:-3]
    c = [n for n in note if n == t or n.endswith('/' + t)]
    if not c:
        c = [n for n in altri if n == t or n.endswith('/' + t)]
    return c

def titoli(p):
    out = []
    for r in open(p + '.md', encoding='utf-8'):
        m = re.match(r'#{1,6}\s+(.*)', r)
        if m: out.append(m.group(1).strip())
    return out

def senza_codice(txt):
    txt = re.sub(r'```.*?```', lambda m: '\n' * m.group(0).count('\n'), txt, flags=re.S)
    return re.sub(r'`[^`\n]*`', '', txt)

errori = n = 0
for f in [l.strip() for l in open(elenco) if l.strip().endswith('.md')]:
    if not os.path.exists(f): continue
    txt = senza_codice(open(f, encoding='utf-8').read())
    for m in re.finditer(r'(!?)\[\[([^\]]+)\]\]', txt):
        n += 1
        corpo = m.group(2)
        bers = re.split(r"\\?\|", corpo, maxsplit=1)[0]
        nota, _, anc = bers.partition('#')
        riga = txt[:m.start()].count('\n') + 1
        if not nota.strip():
            c = [f[:-3]]
        else:
            c = risolvi(nota)
        if not c:
            print(f'MANCA   {f}:{riga} {m.group(0)}'); errori += 1; continue
        if len(c) > 1:
            print(f'AMBIGUO {f}:{riga} {m.group(0)} -> {c}'); errori += 1; continue
        if anc and os.path.exists(c[0] + '.md') and anc.strip() not in titoli(c[0]):
            print(f'TITOLO  {f}:{riga} {m.group(0)} (in {c[0]}.md non c\'è «{anc}»)'); errori += 1
print(f'link controllati: {n}, problemi: {errori}')
