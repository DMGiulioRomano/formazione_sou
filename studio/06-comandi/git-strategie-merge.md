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
