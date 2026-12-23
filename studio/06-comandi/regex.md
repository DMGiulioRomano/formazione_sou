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

Un quantificatore è **avido** (*greedy*): fra le lunghezze ammesse prende la maggiore. `grep` cerca da sinistra, prende la corrispondenza più lunga e riparte dal carattere dopo: su sette `a`, `grep -Eo 'a{3,6}'` stampa sei `a`, e la settima resta fuori perché da sola non arriva a tre.

## Alternativa e gruppi (ERE)

- `|` vuol dire «oppure»: `gatto|cane`.
- `( … )` raggruppa: `(gatto|cane)s`, `^(#|;)`.
- `|` ha la **precedenza** più bassa: divide tutto ciò che ha a sinistra da tutto ciò che ha a destra. Le tonde servono se prima o dopo c'è qualcosa che vale per tutte le alternative, ancore comprese: `^gatto|cane$` è (`^gatto`) oppure (`cane$`), `^(gatto|cane)$` è la riga intera.
- Il quantificatore ripete solo il pezzo subito prima: `ab{3}` è `abbb`, `(ab){3}` è `ababab`.
- Dentro le quadre `|`, `$`, `.`, `*` sono caratteri qualsiasi: `[^!|$]` è **un** carattere diverso da `!`, `|` e `$`, non un'alternativa. Per «un carattere diverso da `!`, oppure fine riga» serve il gruppo: `([^!]|$)`.
- L'intervallo è fra due **caratteri**, non fra due numeri: `[0-255]` è un solo carattere fra `0`, `1`, `2` e `5` (il secondo `5` è un doppione).
- Spazio e tab sono caratteri diversi: `^ *#` non prende un rientro fatto con il tab, `^[[:space:]]*#` prende entrambi. `\t` in `grep -E` non è un tab (lo è in `printf`).

## AND, OR, NOT

| Scrittura | Logica | Si legge |
|---|---|---|
| `[abc]` | OR fra caratteri | `a` oppure `b` oppure `c` |
| `gatto\|cane` | OR fra pezzi (**alternativa**) | `gatto` oppure `cane` |
| `ab`, `[ab][xy]` | AND in ordine (**concatenazione**) | il primo e poi il secondo |
| `[^abc]` | NOT | un carattere diverso da `a`, `b`, `c` |

## Intervalli di numeri

Una regex vede caratteri, non numeri: «minore di 60» non si può scrivere. Si guardano le cifre e, quando il limite di una dipende da quella prima, si fa un caso per ciascuna situazione e si uniscono in OR. In una concatenazione ogni classe sceglie senza sapere cosa hanno scelto le altre. Per controllare: `seq 0 3000 | grep -cE '^(…)$'`, che prova ogni valore.

Un pezzo che si ripete si può mettere in una variabile: assegnazione fra apici singoli, regex di `grep` fra virgolette doppie (`"^${pezzo}$"`).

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
**Fonte:** esercizi 7 e 8 della track extra, 2026-12-21 e 2026-12-22  
**Vedi anche:** [[comandi-ricerca|Comandi di ricerca]] · [[lezione-awk|Lezione — awk]]
