---
tags:
  - git
  - nota
aliases:
  - Remoti in Git
---
# Remoti in Git

Un **remoto** è un altro repository con cui il mio scambia commit. Nel mio è solo un nome con un indirizzo, scritto in `.git/config`. Il percorso completo è in [[lezione-git-remoti|Lezione git, i remoti]].

| Comando | Cosa fa |
|---|---|
| `git remote add <nome> <indirizzo>` | scrive nome e indirizzo in `config`, senza contattare nessuno |
| `git remote -v` | elenca i remoti con gli indirizzi |
| `git fetch <nome>` | scarica ciò che manca e aggiorna `<nome>/<branch>`; branch e file miei non cambiano |
| `git pull <nome> <branch>` | fetch, poi merge (`--rebase`: fetch, poi rebase) |
| `git push <nome> <branch>` | copia gli oggetti che mancano là e sposta il branch remoto |
| `git push -u <nome> <branch>` | come sopra, e imposta l'upstream |
| `git ls-remote <nome>` | elenca i riferimenti che ci sono nel remoto |

## Quando il push viene rifiutato

Un push passa solo se per il branch remoto è un fast-forward: il mio commit deve avere fra gli antenati quello su cui sta il remoto. Altrimenti `[rejected] (fetch first)`: ricevo, unisco in locale, poi invio.

## Due remoti

Ogni remoto ha la sua memoria (`ufficio/master`, `riserva/master`) e ogni push ne aggiorna una sola. Niente tiene allineati i due remoti fra loro: bisogna pubblicare su entrambi.

## Mirroring

```bash
git clone --mirror <A> specchio.git
git -C specchio.git push --mirror <B>
```

> [!warning] Lo specchio cancella
> B diventa uguale ad A: i branch che in A non ci sono vengono eliminati, e i commit in più di B escono dal branch (`forced update`), senza rifiuto né conferma. Controllare sempre qual è B.

Non farlo dal repository di lavoro: `--mirror` copia tutto ciò che sta sotto `refs/`, compresi i `refs/remotes`.
