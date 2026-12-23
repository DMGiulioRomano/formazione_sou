---
tags:
  - lezione
  - git
aliases:
  - Lezione — Git, branch e merge
---
# Lezione — Git, branch e merge

Prepara l'esercizio 1 di [Git track extra](../../esercizi/track-extra/git/README.md): provocare un conflitto di merge e risolverlo. Si lavora in un repository di prova, fuori da `formazione_sou`. Alla fine rifaccio tutto da solo, in un repository nuovo, per l'esercizio.

Libro: *Pro Git* (Chacon, Straub, versione 2.1.449), pagine 14-16 e 63-79.

## La mappa

| # | Passo | Lacuna da chiudere | Stato |
|---|---|---|---|
| 0 | Test sui prerequisiti | — | ✅ |
| 1 | Com'è fatta `.git` e cosa contiene un commit | struttura di `.git` non immaginata; commit creduto un insieme di differenze | ⏳ |
| 2 | Cosa contiene un branch, e `HEAD` | creduto una copia o un elenco di commit | — |
| 3 | Far divergere due branch e vederlo nel grafo | trovare l'antenato comune | — |
| 4 | Due merge senza conflitto: *fast-forward* e a tre vie | quando nasce un commit nuovo | — |
| 5 | Un conflitto: leggerlo, risolverlo, chiudere il merge | file finale e passi di chiusura, non saputi | — |

## 0. Test sui prerequisiti

Sapevo già: `git add` fissa il contenuto in quel momento; avanza solo il branch su cui sono; `HEAD` indica il branch corrente; cambiando branch cambiano i file nella working tree.

> **D1.** Che cosa registra Git in un commit?
> **R.** Avevo detto le righe cambiate: no. Un'istantanea (*snapshot*) di tutti i file tracciati, più autore, messaggio e riferimento al commit genitore. Le differenze Git le calcola confrontando due commit. ✅ al secondo tentativo

> **D2.** Che cos'è un branch?
> **R.** Avevo detto una copia dei commit, poi un elenco. È un puntatore mobile a un solo commit, l'ultimo; la storia si ricostruisce risalendo di genitore in genitore. Il punto da cui diverge non è scritto nel branch. ✅ con indizi

> **D3.** Quali commit confronta un merge fra due branch che sono andati avanti entrambi?
> **R.** Avevo indicato solo i due ultimi. Serve anche il commit da cui parte la divergenza, l'antenato comune: senza, non si sa chi ha modificato la riga. ✅ con un caso più piccolo

> **D4.** Con antenato `porta=80`, cosa dà il merge se cambia un lato, l'altro, tutti e due in modo diverso, tutti e due allo stesso modo?
> **R.** Vince il lato cambiato nei primi due casi; conflitto nel terzo; nessun conflitto nel quarto. ✅

> **D5.** Se su `master` non ci sono commit nuovi dopo la divergenza, dove finisce `master` e può nascere un conflitto?
> **R.** Sull'ultimo commit di `testing`, senza conflitto, perché su `master` non c'è niente di nuovo rispetto all'antenato. Da aggiungere: nessun commit nuovo, si sposta solo il puntatore (*fast-forward*). ✅

> **D6.** Che cosa indicano le due parti separate da `=======` in un file in conflitto?
> **R.** Le due versioni della stessa riga: sopra quella del branch corrente (`HEAD`), sotto quella del branch che si unisce. Da correggere: non si è obbligati a sceglierne una, il contenuto finale lo decido io. ✅

**Aperta, per il passo 5:** cosa deve contenere il file quando lo salvo, e come si dice a Git che il merge si può chiudere.

## 1. Com'è fatta `.git` e cosa contiene un commit

Il repository è la cartella `.git`, fatta di file normali; i file su cui lavoro stanno fuori, nella working tree.

| In `.git` | Cosa contiene |
|---|---|
| `objects/` | i contenuti salvati, compresi i commit; ogni oggetto ha per nome un hash calcolato dal contenuto |
| `refs/heads/` | un file per ogni branch |
| `HEAD` | dove sono adesso: `ref: refs/heads/main` |
| `index` | la staging area; nasce con il primo `git add` |

```bash
mkdir ~/prova-git && cd ~/prova-git
git init
ls -F .git
cat .git/HEAD
find .git/objects .git/refs -type f
```

Appena creato, il repository non ha nessun file in `objects` e `refs`: `git init` prepara solo la struttura. `HEAD` rimanda a `refs/heads/main`, che ancora non esiste.

**Sospesa il 2026-12-22. Si riprende da qui:**

- perché il file `refs/heads/main` non può ancora esistere, e quale operazione lo fa nascere;
- due file, `a.txt` e `b.txt`, nel primo commit; nel secondo cambia solo `a.txt`: quali file elenca il secondo commit, e perché.
