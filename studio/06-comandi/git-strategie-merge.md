---
tags:
  - git
  - nota
aliases:
  - Strategie di merge
---
# Strategie di merge: `ours`, `theirs` e la sovrascrittura

Una **strategia** è l'algoritmo con cui Git calcola il risultato di un merge. Si sceglie con `-s` (*strategy*); quella predefinita è `ort`. Le basi sono in [[lezione-git-branch-merge|Git, branch e merge]].

*Ours* è il lato del branch corrente, indicato da `HEAD`; *theirs* quello del branch che si unisce. Dipendono da dove sono quando lancio il merge, non dal nome dei branch.

| Comando | Cosa tiene |
|---|---|
| `git merge -s ours altro` | tutto il contenuto del branch corrente; quello di `altro` non viene nemmeno guardato |
| `git merge -X ours altro` | merge normale con `ort`; il branch corrente vince solo nei blocchi (*hunk*) in conflitto |
| `git merge -X theirs altro` | come sopra, ma nei blocchi in conflitto vince `altro` |
| `git merge -s theirs altro` | non esiste: `Could not find merge strategy 'theirs'` |

`-X` (*strategy option*) passa un'opzione alla strategia.

## Sovrascrivere `main` con `testing`

```bash
git switch testing
git merge -s ours main   # commit di merge con il tree di testing
git switch main
git merge testing        # fast-forward
```

## La conseguenza: il lavoro scartato risulta già unito

Il commit scartato è un genitore del commit di merge, quindi `main` lo raggiunge. Rifare il merge di quel commit non riporta niente: l'antenato comune è il commit stesso, e Git risponde `Already up to date.`

Il contenuto non è perso, perché il commit è ancora nella storia. Si riprende a parte, con un commit nuovo:

```bash
git restore --source=<hash> limiti.conf
git add limiti.conf
git commit
```

## Quando due modifiche sono in conflitto: gli hunk

Git fa due diff a partire dall'antenato comune, uno per lato, e confronta le posizioni degli hunk **nell'antenato**:

- **almeno una riga invariata in mezzo:** hunk indipendenti, li applica entrambi;
- **si sovrappongono o sono adiacenti:** conflitto, a meno che i due lati abbiano fatto la stessa identica modifica.

Quindi riga 2 da un lato e riga 3 dall'altro bastano per un conflitto. Il contesto di 3 righe che stampa `git diff` non conta; con `git diff -U0` si vedono gli hunk senza.

## Ignorare gli spazi

| Opzione | Come in `git diff` | Cosa ignora |
|---|---|---|
| `-X ignore-space-change` | `-b` | la variazione nella quantità di spazi, dove ce n'erano già |
| `-X ignore-all-space` | `-w` | tutti gli spazi, anche dove prima non ce n'erano (`nomefile` = `nome file`) |
| `-X ignore-space-at-eol` | `--ignore-space-at-eol` | gli spazi a fine riga |
| `-X ignore-cr-at-eol` | `--ignore-cr-at-eol` | il `\r` a fine riga |

Quale versione resta, secondo `man git-merge` e le prove:

- *theirs* cambia solo spazi e *ours* anche la sostanza: resta *ours*;
- *ours* cambia solo spazi e *theirs* la sostanza: resta *theirs*;
- **tutti e due cambiano solo spazi: resta *theirs***, anche se il manuale fa pensare a *ours*. Provato con Git 2.52.0 e 2.39.2.

> [!warning] YAML, Python, Makefile
> Dove l'indentazione ha un significato, il merge riesce senza avvisi ma il file può cambiare struttura o non essere più valido. Meglio prevenire: regola comune (`.editorconfig`), formatter o linter, hook `pre-commit` e lo stesso controllo nella CI.
