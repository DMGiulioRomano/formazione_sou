---
tags:
  - comandi
  - nota
aliases:
  - Espressioni regolari
---
# Espressioni regolari (BRE ed ERE)

Una **regex** (*regular expression*, espressione regolare; dalla teoria dei linguaggi formali di Kleene, anni Cinquanta, portata in `ed` e `grep` da Ken Thompson) descrive un insieme di stringhe. `grep` stampa le righe che contengono **almeno un pezzo** che corrisponde: la regex non deve coprire tutta la riga, a meno di ancorarla.

## Glob e regex: stessi simboli, significati diversi

| | Glob (la shell, nomi di file) | Regex (`grep`, `sed`, `awk`, `[[ =~ ]]`) |
|---|---|---|
| `*` | qualunque sequenza di caratteri | **zero o più volte il pezzo prima** |
| `?` | un carattere qualsiasi | in ERE: il pezzo prima, zero o una volta |
| `.` | un punto vero | **un carattere qualsiasi** |
| copre | tutto il nome | un pezzo della riga, se non ancorata |

Il glob `*.txt` in regex si scrive `\.txt$`.

## I mattoni

| Pezzo | Significato | Esempio |
|---|---|---|
| `abc` | i caratteri così come sono | `ssh` |
| `.` | un carattere qualsiasi | `m.rio` → `mario`, `m4rio` |
| `[abc]` | **classe**: uno solo fra quelli elencati | `gr[ae]y` |
| `[a-z]`, `[0-9]` | un intervallo | `[0-9]` una cifra |
| `[^abc]` | uno qualsiasi **tranne** quelli | `[^ ]` non spazio |
| `[[:alpha:]]`, `[[:digit:]]`, `[[:space:]]` | classi POSIX, indipendenti dal locale | |
| `^` | inizio riga (fuori dalle quadre) | `^root` |
| `$` | fine riga | `bash$` |
| `\.` | il carattere speciale preso alla lettera | `\.conf$` |

## Quantificatori: quante volte il pezzo **prima**

| ERE | Significato |
|---|---|
| `*` | 0 o più |
| `+` | 1 o più |
| `?` | 0 o 1 |
| `{3}` | esattamente 3 |
| `{2,5}` | da 2 a 5 |
| `{2,}` | almeno 2 |

Il quantificatore vale per un carattere, una classe o un gruppo: `ab+` è `a` seguita da una o più `b`; `(ab)+` ripete `ab`.

## Alternativa e gruppi (ERE)

- `|` vuol dire «oppure»: `gatto|cane`.
- `( … )` raggruppa: `(gatto|cane)s`, `^(#|;)`.
- Dentro le quadre `|`, `$`, `.`, `*` sono caratteri qualsiasi: `[^!|$]` è **un** carattere diverso da `!`, `|` e `$`, non un'alternativa. Per «un carattere diverso da `!`, oppure fine riga» serve il gruppo: `([^!]|$)`.
- Spazio e tab sono caratteri diversi: `^ *#` non prende un rientro fatto con il tab, `^[[:space:]]*#` prende entrambi. `\t` in `grep -E` non è un tab (lo è in `printf`).

## BRE ed ERE

- **BRE** (*Basic Regular Expressions*): `grep` senza opzioni, `sed`. `?`, `+`, `{}`, `|`, `()` sono caratteri normali; per usarli come operatori serve la barra (`\{2,5\}`, `\|`).
- **ERE** (*Extended Regular Expressions*): `grep -E`, `awk`, `[[ =~ ]]`. Gli operatori si scrivono senza barre.
- `egrep` è il vecchio nome di `grep -E`. Da GNU grep 3.8 stampa un avviso (*obsolescent*): funziona, ma si scrive `grep -E`.

## Opzioni di `grep` che servono sempre

| Opzione | Effetto |
|---|---|
| `-E` | ERE |
| `-v` | inverte: le righe che **non** corrispondono |
| `-i` | ignora maiuscole e minuscole |
| `-o` | stampa solo i pezzi che corrispondono, uno per riga |
| `-w` | solo parole intere |
| `-c` | conta le righe |
| `--color` | evidenzia il pezzo trovato |

Per `-w` una parola è fatta di lettere, cifre e `_`: prima e dopo il pezzo trovato non ce ne deve essere uno. `grep -wE 'pear'` prende `(pear)` e `pear,`, non `pears` né `red_pear`.

## Escludere le sequenze più lunghe

`a{3,6}` prende anche una riga con sette `a`: ne trova sei dentro, e a `grep` basta un pezzo. Per limitare la sequenza intera si fissano i due bordi: `([^a]|^)a{3,6}([^a]|$)`.

La regex va **fra apici singoli**: senza, la shell espande `*`, `?`, `[ ]` come glob e `$` come variabile prima che `grep` la veda.

---

**Area:** [[mappa-comandi|Comandi]]  
**Fonte:** esercizio 7 della track extra, 2026-12-21  
**Vedi anche:** [[comandi-ricerca|Comandi di ricerca]] · [[lezione-awk|Lezione — awk]]
