---
tags:
  - ripasso
aliases:
  - Registro del ripasso
---
# Registro degli argomenti

Il metodo è in [[README|Ripasso]]. Esiti: ✅ al primo colpo, ◐ giusta dopo uno o più indizi, ❌ risposta chiesta o lasciata. La fonte `lezione` indica un errore registrato durante una lezione o un problema.

Popolato il 2026-12-01 dagli errori nei diari di scripting 01 e 02. Gli altri argomenti entrano man mano.

## Schemi ricorrenti

| Schema | Volte | Dove |
|---|---|---|
| Assegnazione davanti al comando (`x=… cmd`) letta come assegnazione normale | 3 | 01 D4; 02 P2 (due volte) |
| Confronto lessicografico usato al posto di quello numerico | 2 | 02 P0; 02 P2 |
| Caratteri speciali delle regex dimenticati (il punto, le ancore) | 3 | 02 P1 `m.rio`; 02 P2 `^` e `/va.` |
| Due shell leggono la stessa riga (virgolette consumate da `ssh`) | 2 | 01 P2; 01 P3 |
| Variabili senza virgolette che si spezzano o spariscono | 4 | 01 P2, P3; 02 P0, P1 |
| Zero iniziale letto come ottale | 2 | 02 P0; 02 P2 |

## Scripting

### Assegnazione davanti a un comando (`x=5 cmd`)
- **Fonte:** [[01-primo-script]] D4; [[02-decisioni]] P2
- **Livello:** 0 · **Prossima:** 2026-12-07
- **Esiti:** 2026-11-12 ❌ lezione · 2026-11-30 ❌ lezione · 2026-11-30 ❌ lezione
- **Forme usate:** —

### Dove finisce il nome di una variabile (`$nomeX`, `${nome}`)
- **Fonte:** [[01-primo-script]] P0
- **Livello:** 0 · **Prossima:** 2026-12-08
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-01 ◐ quotidiano
- **Forme usate:** previsione, `"$file_$ext"`, `"$file.$ext"`, `"${file}_$ext"`, `"$file-2024"` (2026-12-01)

### Lo shebang lo legge il kernel (`#!`, `execve`, `env`)
- **Fonte:** [[01-primo-script]] D17
- **Livello:** 1 · **Prossima:** 2026-12-15
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-01 ✅ quotidiano
- **Forme usate:** aperta, `#!/bin/bsh`: perché `./s.sh` fallisce e `bash s.sh` no (2026-12-01)

### Cosa stampa `bash -x` e dove
- **Fonte:** [[01-primo-script]] D26
- **Livello:** 0 · **Prossima:** 2026-11-19
- **Esiti:** 2026-11-12 ❌ lezione
- **Forme usate:** —

### I permessi sono metadati dell'inode
- **Fonte:** [[01-primo-script]] D27
- **Livello:** 0 · **Prossima:** 2026-11-19
- **Esiti:** 2026-11-12 ❌ lezione
- **Forme usate:** —

### `"$@"` e `"$*"`: i confini fra argomenti
- **Fonte:** [[01-primo-script]] P2, D21
- **Livello:** 0 · **Prossima:** 2026-11-19
- **Esiti:** 2026-11-12 ❌ lezione
- **Forme usate:** —

### Virgolette attraverso due shell (`ssh '…'`)
- **Fonte:** [[01-primo-script]] P2, P3
- **Livello:** 0 · **Prossima:** 2026-12-08
- **Esiti:** 2026-11-12 ❌ lezione · 2026-11-12 ❌ lezione · 2026-12-01 ◐ quotidiano
- **Forme usate:** previsione, `ssh … "printf '<%s>\n' "a b" 'c d'"`: parole sul Mac, riga nella VM (2026-12-01)

### `df -h` e `df -H`: potenze di 1024 e di 1000
- **Fonte:** [[01-primo-script]] P1
- **Livello:** 0 · **Prossima:** 2026-11-19
- **Esiti:** 2026-11-12 ❌ lezione
- **Forme usate:** —

### Variabili senza virgolette dentro `[ ]` (argomenti nulli, numero di argomenti di `test`)
- **Fonte:** [[02-decisioni]] P0, D1-D4
- **Livello:** 0 · **Prossima:** 2026-12-01
- **Esiti:** 2026-11-24 ❌ lezione · 2026-11-24 ❌ lezione
- **Forme usate:** —

### Confronto lessicografico: `<` in `[ ]` e `[[ ]]`, `-lt`
- **Fonte:** [[02-decisioni]] P0 D5; P2
- **Livello:** 0 · **Prossima:** 2026-12-04
- **Esiti:** 2026-11-24 ❌ lezione · 2026-11-27 ❌ lezione
- **Forme usate:** —

### Ottale e decimale: `-eq` in `[ ]`, `(( ))`, `-lt` in `[[ ]]`, `10#`
- **Fonte:** [[02-decisioni]] P0 D6; P2
- **Livello:** 1 · **Prossima:** 2026-12-15
- **Esiti:** 2026-11-24 ❌ lezione · 2026-11-30 ❌ lezione · 2026-12-01 ✅ quotidiano
- **Forme usate:** crocette, `[[ 08 -lt 90 ]]` (2026-12-01)

### Modello o stringa letterale a destra di `==` in `[[ ]]`
- **Fonte:** [[02-decisioni]] P0 D7
- **Livello:** 1 · **Prossima:** 2026-12-15
- **Esiti:** 2026-11-24 ❌ lezione · 2026-12-01 ✅ quotidiano
- **Forme usate:** previsione, `p='a*'` con `$p` e `"$p"` a destra e `$p` a sinistra (2026-12-01)

### `if` esegue un comando: `if [ grep … ]`
- **Fonte:** [[02-decisioni]] P0 D8
- **Livello:** 0 · **Prossima:** 2026-12-01
- **Esiti:** 2026-11-24 ❌ lezione
- **Forme usate:** —

### Espansioni con valore predefinito e errore (`:-`, `:=`, `:?`) sui posizionali
- **Fonte:** [[02-decisioni]] P1
- **Livello:** 0 · **Prossima:** 2026-12-03
- **Esiti:** 2026-11-26 ❌ lezione · 2026-11-26 ❌ lezione
- **Forme usate:** —

### Redirezioni: `2>&1` sposta il canale 2, non scrive su stderr
- **Fonte:** [[02-decisioni]] P1
- **Livello:** 0 · **Prossima:** 2026-12-03
- **Esiti:** 2026-11-26 ❌ lezione
- **Forme usate:** —

### Il codice di uscita di un `while`
- **Fonte:** [[02-decisioni]] P1
- **Livello:** 0 · **Prossima:** 2026-12-03
- **Esiti:** 2026-11-26 ❌ lezione
- **Forme usate:** —

### `-z`, `-f`, `-r`: il nome o il file
- **Fonte:** [[02-decisioni]] P1 D11
- **Livello:** 0 · **Prossima:** 2026-12-03
- **Esiti:** 2026-11-26 ❌ lezione
- **Forme usate:** —

### Le fonti degli utenti: `nsswitch.conf`, SSSD, `getent`
- **Fonte:** [[02-decisioni]] P1 D13
- **Livello:** 0 · **Prossima:** 2026-12-03
- **Esiti:** 2026-11-26 ❌ lezione
- **Forme usate:** —

### `grep`: cosa conta come corrispondenza (punto, `-w`, `-F`, ancore di riga)
- **Fonte:** [[02-decisioni]] P1; P2
- **Livello:** 1 · **Prossima:** 2026-12-15
- **Esiti:** 2026-11-26 ❌ lezione · 2026-11-27 ❌ lezione · 2026-11-30 ❌ lezione · 2026-12-01 ✅ quotidiano
- **Forme usate:** crocette, `grep " ${m}$"` con `m=/v.r` (2026-12-01)

### Pipe e `$( )` girano in subshell: `exit` e variabili si perdono
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 0 · **Prossima:** 2026-12-04
- **Esiti:** 2026-11-27 ❌ lezione · 2026-11-27 ❌ lezione
- **Forme usate:** —

### `<` vuole un file, `<<<` un testo
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 0 · **Prossima:** 2026-12-04
- **Esiti:** 2026-11-27 ❌ lezione
- **Forme usate:** —

### Il risultato su stdout, gli errori su stderr
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 0 · **Prossima:** 2026-12-04
- **Esiti:** 2026-11-27 ❌ lezione
- **Forme usate:** —

### Parametro, variabile, valore
- **Fonte:** [[02-decisioni]] P2 D14
- **Livello:** 0 · **Prossima:** 2026-12-04
- **Esiti:** 2026-11-27 ◐ lezione
- **Forme usate:** —

### `read`: l'ultimo nome prende il resto, `-r` e le barre rovesciate
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 1 · **Prossima:** 2026-12-15
- **Esiti:** 2026-11-30 ❌ lezione · 2026-12-01 ✅ quotidiano
- **Forme usate:** crocette, `read -r a b <<< "uno due tre"` (2026-12-01)

### Le parentesi quadre nella sinossi del manuale
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 0 · **Prossima:** 2026-12-07
- **Esiti:** 2026-11-30 ❌ lezione
- **Forme usate:** —

### `df -P`: un formato per i programmi
- **Fonte:** [[02-decisioni]] P2 D17
- **Livello:** 1 · **Prossima:** 2026-12-15
- **Esiti:** 2026-12-01 ✅ quotidiano
- **Forme usate:** crocette, perché `-P` e non `-h` (2026-12-01)

### Formati di archivio: tar, gzip, `.tar.gz`, `.tgz`
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-15
- **Esiti:** 2026-12-01 ✅ quotidiano · 2026-12-01 ✅ quotidiano (stesso giorno, livello invariato)
- **Forme usate:** crocette, quale descrizione di `.tar.gz` è giusta (2026-12-01); aperta, perché `od -c` legge un tar e non un gz, e perché `.tgz` (2026-12-01)

### Togliere prefisso e suffisso: `#`, `##`, `%`, `%%` (più corto e più lungo)
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 0 · **Prossima:** 2026-12-08
- **Esiti:** 2026-12-01 ◐ quotidiano · 2026-12-01 ❌ lezione (`${ARCHIVIO%%\.*}` su `dati/pacchetto.tar.gz` letto come «basename senza suffisso»: la cartella resta, `%%` taglia dal primo punto) · 2026-12-01 ❌ lezione (di nuovo: `${BASE_AR%%\.*}` su un percorso con un punto in una cartella dava `/tmp/tmp.tar`)
- **Forme usate:** previsione, `foto.2024.jpg` con i quattro operatori (2026-12-01)

### `gzip`: sostituisce il file, l'intestazione tiene nome e mtime
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 0 · **Prossima:** 2026-12-08
- **Esiti:** 2026-12-01 ◐ quotidiano
- **Forme usate:** aperta, cosa fanno `gzip` e `gzip -d` ai file e cosa legge `file` (2026-12-01); esperimento, `gzip -d` e `gzip -dN` su un `.gz` rinominato, scoperte `-n` e `-N` (2026-12-01)
