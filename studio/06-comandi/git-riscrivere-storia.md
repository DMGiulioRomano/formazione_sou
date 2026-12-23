---
tags:
  - git
  - nota
aliases:
  - Riscrivere la storia di Git
---
# Riscrivere la storia: togliere un file da tutti i commit

Le basi (blob, tree, commit, `parent`) sono in [[lezione-git-branch-merge|Git, branch e merge]].

`git rm` toglie un file dalla working tree e dall'`index`: il commit successivo non lo elenca più, ma quelli precedenti restano com'erano e il file si legge ancora con `git show <commit>:<percorso>`.

## Perché cambiano gli hash

Gli oggetti di Git sono immutabili e hanno per nome l'hash del contenuto. Togliere un file da un commit vuol dire creare un tree nuovo, quindi un commit nuovo. Il commit successivo contiene l'hash del vecchio nella riga `parent`, quindi va ricreato anche lui, e così tutti i **discendenti**. Gli **antenati** restano identici.

## `git filter-branch`

```bash
git filter-branch --tree-filter 'rm -f segreti.env' main
```

- Passa ogni commit di `main` attraverso un filtro e lo ricrea con il risultato.
- `--tree-filter` estrae i file del commit in una cartella temporanea, lancia lì il comando e costruisce il tree con i file rimasti.
- Serve `rm -f`: nei commit senza quel file `rm` terminerebbe con 1, e `filter-branch` si ferma se il filtro fallisce.
- Un commit che resta senza modifiche diventa vuoto; `--prune-empty` lo elimina.
- `-- --all` al posto di `main` riscrive tutti i riferimenti, non un branch solo.

Il manuale lo sconsiglia: è lento e facile da usare male. L'alternativa suggerita è `git filter-repo`, da installare a parte.

## Eliminare i vecchi oggetti

Dopo la riscrittura i vecchi commit esistono ancora. Git elimina un oggetto solo se nessuno lo raggiunge, e qui restano due strade: il riferimento di riserva in `refs/original/` e il **reflog**. L'ordine conta:

```bash
git update-ref -d refs/original/refs/heads/main   # toglie la copia di riserva
git reflog expire --expire=now --all              # svuota il registro degli spostamenti
git gc --prune=now                                # elimina gli oggetti irraggiungibili
```

Non si annulla. L'alternativa più sicura è clonare con `git clone file:///percorso`: il clone riceve solo gli oggetti raggiungibili.

`git gc` sposta anche i riferimenti nel file `.git/packed-refs`: per questo dopo `refs/heads/` è vuota.

## Se il repository è già stato condiviso

La riscrittura vale solo per la copia locale. Il repository remoto va sovrascritto con un push forzato, e chi ha già clonato conserva i vecchi commit. Una password pubblicata va quindi considerata nota e cambiata.
