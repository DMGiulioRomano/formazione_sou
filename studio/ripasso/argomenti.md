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
| Assegnazione davanti al comando (`x=… cmd`) letta come assegnazione normale | 5 | 01 D4; 02 P2 (due volte); mensile 2026-12-04; settimanale 2026-12-07 |
| Confronto lessicografico usato al posto di quello numerico | 2 | 02 P0; 02 P2 |
| Caratteri speciali delle regex dimenticati (il punto, le ancore) | 4 | 02 P1 `m.rio`; 02 P2 `^` e `/va.`; 02 P3 `$` |
| Due shell leggono la stessa riga (virgolette consumate da `ssh`) | 2 | 01 P2; 01 P3 |
| Variabili o `$( )` senza virgolette che si spezzano o spariscono | 7 | 01 P2, P3; 02 P0, P1, P3; settimanale 2026-12-03; mensile 2026-12-04 |
| Redirezione: chi la esegue e quando (la shell, prima del comando) | 3 | 02 P3; quotidiano 2026-12-07; `estrai.sh` 2026-12-07 |
| Zero iniziale letto come ottale | 3 | 02 P0; 02 P2; quotidiano 2026-12-09 |
| Subshell: `exit`, variabili e cartella corrente che si perdono | 5 | 13 P2; 02 P2 (due volte); settimanale 2026-12-03; settimanale 2026-12-07 |
| Lavoro fermato (Ctrl+Z) creduto terminato | 3 | 25 P0; quotidiano 2026-12-04; `verifica.sh` del port scanner 2026-12-10 |

## Scripting

### Assegnazione davanti a un comando (`x=5 cmd`)
- **Fonte:** [[01-primo-script]] D4; [[02-decisioni]] P2
- **Livello:** 0 · **Prossima:** 2026-12-14
- **Esiti:** 2026-11-12 ❌ lezione · 2026-11-30 ❌ lezione · 2026-11-30 ❌ lezione · 2026-12-04 ❌ mensile · 2026-12-07 ❌ settimanale (risposto `1` e `1`: non visto che `bash -c` riceve `x=2` nell'ambiente)
- **Forme usate:** crocette, `x=5; x=9 echo "$x"; echo "$x"` (2026-12-04); crocette, `x=2 bash -c 'echo $x'` poi `echo $x` (2026-12-07)

### Dove finisce il nome di una variabile (`$nomeX`, `${nome}`)
- **Fonte:** [[01-primo-script]] P0
- **Livello:** 0 · **Prossima:** 2026-12-16
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-01 ◐ quotidiano · 2026-12-09 ◐ quotidiano (graffe messe prima su `anno`)
- **Forme usate:** previsione, `"$file_$ext"`, `"$file.$ext"`, `"${file}_$ext"`, `"$file-2024"` (2026-12-01); trovare l'errore, `"$prefisso_$anno.tar"` (2026-12-09)

### Lo shebang lo legge il kernel (`#!`, `execve`, `env`)
- **Fonte:** [[01-primo-script]] D17
- **Livello:** 1 · **Prossima:** 2026-12-15
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-01 ✅ quotidiano
- **Forme usate:** aperta, `#!/bin/bsh`: perché `./s.sh` fallisce e `bash s.sh` no (2026-12-01)

### Cosa stampa `bash -x` e dove
- **Fonte:** [[01-primo-script]] D26
- **Livello:** 0 · **Prossima:** 2026-12-14
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-07 ◐ quotidiano
- **Forme usate:** previsione, `bash -x s.sh > out.txt` con `n=3; echo "ciao $n"`: terminale e file (2026-12-07)

### I permessi sono metadati dell'inode
- **Fonte:** [[01-primo-script]] D27
- **Livello:** 0 · **Prossima:** 2026-12-18
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-04 ◐ quotidiano · 2026-12-11 ◐ quotidiano (prima «resta `f`, manca la ricorsione», poi «contano i permessi di `f`»; con «il nome sta nella cartella» arrivato a `d` scrivibile, `0`, `ls` vuoto)
- **Forme usate:** previsione, `ln a b`, `chmod 600 a`, `mv a c`: permessi di `b` e `c` (2026-12-04); previsione, `rm -f d/f` con `f` a 444 e `d` scrivibile (2026-12-11)

### `"$@"` e `"$*"`: i confini fra argomenti
- **Fonte:** [[01-primo-script]] P2, D21
- **Livello:** 1 · **Prossima:** 2026-12-17
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-03 ✅ settimanale
- **Forme usate:** aperta, involucro che lancia `"$*"`, poi `$@`, con un percorso che contiene uno spazio (2026-12-03)

### Virgolette attraverso due shell (`ssh '…'`)
- **Fonte:** [[01-primo-script]] P2, P3
- **Livello:** 1 · **Prossima:** 2026-12-23
- **Esiti:** 2026-11-12 ❌ lezione · 2026-11-12 ❌ lezione · 2026-12-01 ◐ quotidiano · 2026-12-09 ✅ quotidiano
- **Forme usate:** previsione, `ssh … "printf '<%s>\n' "a b" 'c d'"`: parole sul Mac, riga nella VM (2026-12-01); confronto, `ssh … "echo $HOME"` e `ssh … 'echo $HOME'` (2026-12-09)

### `df -h` e `df -H`: potenze di 1024 e di 1000
- **Fonte:** [[01-primo-script]] P1
- **Livello:** 1 · **Prossima:** 2026-12-25
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-04 ◐ quotidiano · 2026-12-11 ✅ quotidiano
- **Forme usate:** aperta, il disco da 500 GB che `df -h` mostra da 466G (2026-12-04); confronto, quale fra `df -h` e `df -H` mostra il numero più grande (2026-12-11)

### Variabili senza virgolette dentro `[ ]` (argomenti nulli, numero di argomenti di `test`)
- **Fonte:** [[02-decisioni]] P0, D1-D4
- **Livello:** 2 · **Prossima:** 2027-01-09
- **Esiti:** 2026-11-24 ❌ lezione · 2026-11-24 ❌ lezione · 2026-12-03 ❌ settimanale · 2026-12-07 ✅ settimanale · 2026-12-10 ✅ quotidiano
- **Forme usate:** crocette, `f=; [ -f $f ]` (2026-12-03); crocette, `v=; [ -n $v ]` (2026-12-07); previsione e trova l'errore, `leggi.sh` con `[ -r $conf ]` senza argomenti (2026-12-10)

### Confronto lessicografico: `<` in `[ ]` e `[[ ]]`, `-lt`
- **Fonte:** [[02-decisioni]] P0 D5; P2
- **Livello:** 1 · **Prossima:** 2026-12-24
- **Esiti:** 2026-11-24 ❌ lezione · 2026-11-27 ❌ lezione · 2026-12-03 ◐ settimanale · 2026-12-10 ✅ quotidiano
- **Forme usate:** previsione, 80 e 100 con `<` in `[[ ]]`, `-lt` in `[ ]` e `<` in `[ ]` (2026-12-03); trova l'errore, avviso disco con `[[ $uso > 90 ]]` su 8, 95, 100 (2026-12-10)

### Ottale e decimale: `-eq` in `[ ]`, `(( ))`, `-lt` in `[[ ]]`, `10#`
- **Fonte:** [[02-decisioni]] P0 D6; P2
- **Livello:** 1 · **Prossima:** 2026-12-16
- **Esiti:** 2026-11-24 ❌ lezione · 2026-11-30 ❌ lezione · 2026-12-01 ✅ quotidiano · 2026-12-09 ◐ quotidiano (decimali `08` nella virgola fissa, visto con il caso `19.08`)
- **Forme usate:** crocette, `[[ 08 -lt 90 ]]` (2026-12-01); trovare l'errore, `19.08` spezzato e passato a `$(( ))` (2026-12-09)

### Modello o stringa letterale a destra di `==` in `[[ ]]`
- **Fonte:** [[02-decisioni]] P0 D7
- **Livello:** 1 · **Prossima:** 2026-12-15
- **Esiti:** 2026-11-24 ❌ lezione · 2026-12-01 ✅ quotidiano
- **Forme usate:** previsione, `p='a*'` con `$p` e `"$p"` a destra e `$p` a sinistra (2026-12-01)

### `if` esegue un comando: `if [ grep … ]`
- **Fonte:** [[02-decisioni]] P0 D8
- **Livello:** 1 · **Prossima:** 2026-12-17
- **Esiti:** 2026-11-24 ❌ lezione · 2026-12-03 ✅ settimanale
- **Forme usate:** aperta, `if false` contro `if [ false ]` (2026-12-03)

### Espansioni con valore predefinito e errore (`:-`, `:=`, `:?`) sui posizionali
- **Fonte:** [[02-decisioni]] P1
- **Livello:** 2 · **Prossima:** 2027-01-03
- **Esiti:** 2026-11-26 ❌ lezione · 2026-11-26 ❌ lezione · 2026-12-03 ✅ settimanale · 2026-12-04 ✅ mensile
- **Forme usate:** crocette, quale riga dà un valore predefinito a `$2` (2026-12-03); crocette, `${x-A}` e `${x:-B}` con `x` vuota (2026-12-04)

### Redirezioni: `2>&1` sposta il canale 2, non scrive su stderr
- **Fonte:** [[02-decisioni]] P1; [[laboratorio-port-scanner]] P3
- **Livello:** 0 · **Prossima:** 2026-12-11
- **Esiti:** 2026-11-26 ❌ lezione · 2026-12-03 ✅ settimanale · 2026-12-07 ❌ lezione (`echo … 2>&1` per scrivere su stderr in `estrai.sh`; non ricordava come mandare stdout su stderr) · 2026-12-10 ◐ lezione (`nc … 22 2>/dev/null` mostra ancora il banner: concluso «è stderr»; rileggendo quale canale aveva buttato, arrivato a stdout)
- **Forme usate:** crocette, `echo … 2>&1` in uno script lanciato con `> out.txt 2> err.txt` (2026-12-03)

### Il codice di uscita di un `while`
- **Fonte:** [[02-decisioni]] P1
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-11-26 ❌ lezione · 2026-12-03 ❌ settimanale · 2026-12-07 ✅ settimanale
- **Forme usate:** crocette, ciclo con `[[ $riga == mario ]]` su tre righe (2026-12-03); crocette, `printf 'a\nb\n' | while read -r r; do [ "$r" = a ]; done; echo $?` (2026-12-07)

### `-z`, `-f`, `-r`: il nome o il file
- **Fonte:** [[02-decisioni]] P1 D11
- **Livello:** 0 · **Prossima:** 2026-12-14
- **Esiti:** 2026-11-26 ❌ lezione · 2026-12-04 ◐ quotidiano · 2026-12-07 ❌ lezione (`[ -f uscita ]` in `estrai.sh`: una cartella con quel nome passava)
- **Forme usate:** previsione, i tre test su `""`, `/etc`, `/etc/shadow` e `nonesiste` (2026-12-04)

### Le fonti degli utenti: `nsswitch.conf`, SSSD, `getent`
- **Fonte:** [[02-decisioni]] P1 D13
- **Livello:** 1 · **Prossima:** 2026-12-17
- **Esiti:** 2026-11-26 ❌ lezione · 2026-12-03 ✅ settimanale
- **Forme usate:** crocette, `id` trova l'utente e `grep` su `/etc/passwd` no (2026-12-03)

### `grep`: cosa conta come corrispondenza (punto, `-w`, `-F`, ancore di riga)
- **Fonte:** [[02-decisioni]] P1; P2
- **Livello:** 1 · **Prossima:** 2026-12-15
- **Esiti:** 2026-11-26 ❌ lezione · 2026-11-27 ❌ lezione · 2026-11-30 ❌ lezione · 2026-12-01 ✅ quotidiano
- **Forme usate:** crocette, `grep " ${m}$"` con `m=/v.r` (2026-12-01)

### Pipe e `$( )` girano in subshell: `exit` e variabili si perdono
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 0 · **Prossima:** 2026-12-14
- **Esiti:** 2026-11-27 ❌ lezione · 2026-11-27 ❌ lezione · 2026-12-03 ◐ settimanale · 2026-12-04 ◐ quotidiano · 2026-12-07 ◐ settimanale
- **Forme usate:** previsione, `printf | while` con un contatore e `exit 3` nel corpo, poi `echo` di contatore e `$?` (2026-12-03); previsione, `(cd /etc && false) || ( echo "errore $?"; pwd; exit 5 )` (2026-12-04); previsione, `echo /etc | while read -r d; do cd "$d"; done; pwd` (2026-12-07)

### `<` vuole un file, `<<<` un testo
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 1 · **Prossima:** 2026-12-18
- **Esiti:** 2026-11-27 ❌ lezione · 2026-12-04 ✅ quotidiano
- **Forme usate:** previsione, `wc -c` con `< /etc/hostname`, `<<< /etc/hostname` e `< "lab-rocky"` (2026-12-04)

### Il risultato su stdout, gli errori su stderr
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 0 · **Prossima:** 2026-12-17
- **Esiti:** 2026-11-27 ❌ lezione · 2026-12-03 ◐ settimanale · 2026-12-10 ◐ quotidiano
- **Forme usate:** aperta, `stato-backup.sh` con `VECCHIO`, `CRITICO` e «non riesco a leggere», catturato con `$( )` e `2> /dev/null` (2026-12-03); trova l'errore, `conta.sh` su `/etc/shadow` catturato con `n=$( )` (2026-12-10)

### Parametro, variabile, valore
- **Fonte:** [[02-decisioni]] P2 D14
- **Livello:** 1 · **Prossima:** 2026-12-25
- **Esiti:** 2026-11-27 ◐ lezione · 2026-12-04 ◐ mensile · 2026-12-11 ✅ quotidiano
- **Forme usate:** aperta, «`$1` è una variabile, gli do un valore con `1=ciao`», e cos'è `$?` (2026-12-04); trova l'errore fra `nome=ciao`, `1=ciao`, `set --`, `${1:-vuoto}` (2026-12-11)

### `read`: l'ultimo nome prende il resto, `-r` e le barre rovesciate
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 2 · **Prossima:** 2027-01-06
- **Esiti:** 2026-11-30 ❌ lezione · 2026-12-01 ✅ quotidiano · 2026-12-07 ✅ quotidiano
- **Forme usate:** crocette, `read -r a b <<< "uno due tre"` (2026-12-01); previsione, una riga di `df -P` con `/mnt/mio disco` letta con sei e con sette nomi (2026-12-07)

### Le parentesi quadre nella sinossi del manuale
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-11-30 ❌ lezione · 2026-12-04 ◐ mensile · 2026-12-07 ✅ settimanale
- **Forme usate:** aperta, `mkdir [OPTION]... DIRECTORY...` e `mkdir [a]` in una cartella vuota (2026-12-04); aperta, `ls [OPTION]... [FILE]...` contro `mkdir [OPTION]... DIRECTORY...` e i due comandi senza argomenti (2026-12-07)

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
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-01 ◐ quotidiano · 2026-12-01 ❌ lezione (`${ARCHIVIO%%\.*}` su `dati/pacchetto.tar.gz` letto come «basename senza suffisso»: la cartella resta, `%%` taglia dal primo punto) · 2026-12-01 ❌ lezione (di nuovo: `${BASE_AR%%\.*}` su un percorso con un punto in una cartella dava `/tmp/tmp.tar`) · 2026-12-07 ✅ settimanale
- **Forme usate:** previsione, `foto.2024.jpg` con i quattro operatori (2026-12-01); crocette, `${p##*.}` e `${p%%.*}` su `/srv/backup.2026.tar.gz` (2026-12-07)

### `gzip`: sostituisce il file, l'intestazione tiene nome e mtime
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-01 ◐ quotidiano · 2026-12-07 ✅ quotidiano
- **Forme usate:** aperta, cosa fanno `gzip` e `gzip -d` ai file e cosa legge `file` (2026-12-01); esperimento, `gzip -d` e `gzip -dN` su un `.gz` rinominato, scoperte `-n` e `-N` (2026-12-01); crocette, cosa resta dopo `gzip -dc dati.gz > dati` (2026-12-07)

### Cosa stampa la shell dopo `&`: numero del lavoro e PID
- **Fonte:** [[25-processi-dal-vivo]] P0 D1
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-03 ❌ lezione · 2026-12-04 ◐ quotidiano · 2026-12-07 ✅ settimanale
- **Forme usate:** crocette, terminare `[2] 48213` da un altro terminale (2026-12-04); aperta, `kill %1` da un altro terminale: perché fallisce e cosa scrivere (2026-12-07)

### Ctrl+Z ferma, non termina (`T`, `SIGTSTP`, `SIGCONT`)
- **Fonte:** [[25-processi-dal-vivo]] P0 D4
- **Livello:** 0 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-03 ❌ lezione · 2026-12-04 ❌ quotidiano · 2026-12-07 ✅ settimanale · 2026-12-10 ❌ lezione (`Ctrl+Z` durante `verifica.sh` del port scanner, poi `Ctrl+C` al prompt) · 2026-12-11 ◐ quotidiano (prima «in background», come se girasse; con la lettera di `STAT` arrivato a fermato)
- **Forme usate:** crocette, `gzip grande.log` fermato e ritrovato dopo dieci minuti (2026-12-04); crocette, lettera di `STAT` in `ps` per un `sleep` fermato (2026-12-07); aperta, perché `Ctrl+C` al prompt non raggiunge la prova fermata di `verifica.sh` (2026-12-11)

### Testo e codice di uscita: `$( )`, `$?`, il comando a sinistra di `||`
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-03 ❌ lezione (`[ "$(gzip -d …)" == 0 ]`) · 2026-12-03 ❌ lezione (`$? || { … }`) · 2026-12-04 ✅ quotidiano · 2026-12-07 ◐ settimanale · 2026-12-11 ◐ quotidiano (prima «exit status di errore», senza numero né perché; poi `1`, «`$( )` passa il codice di `nc`»)
- **Forme usate:** crocette, quale riga stampa `fallito` solo se `gzip` fallisce (2026-12-04); previsione, `r=$(./s.sh 2> /dev/null); echo "[$r] $?"` con uno script che scrive su stdout e stderr ed esce con 2 (2026-12-07); previsione, `r=$(nc 192.168.77.4 23 2>&1); echo "[$r] $?"` sulla porta chiusa (2026-12-11)

### Il codice di uscita di uno script: l'ultimo comando, `if` falso senza `else`
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-04 ✅ quotidiano
- **Forme usate:** crocette, script con il solo `if [[ $f == *.tar ]]` lanciato su `note.txt` (2026-12-04)

### *Pattern substitution* ancorata alla fine (`${n/%.gz/}`)
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-04 ✅ quotidiano
- **Forme usate:** crocette, `log.gz.bak.gz` con `/%.gz/` (2026-12-04)

### Parentesi tonde e graffe: `( … exit 4 )` e `{ … exit 4; }`
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-04 ✅ quotidiano
- **Forme usate:** aperta, `estrai.sh` con le tonde al posto delle graffe, lanciato su `rotto.gz` (2026-12-04)

### Un comando senza controllo: l'errore emerge più avanti, con il messaggio sbagliato
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 0 · **Prossima:** 2026-12-11
- **Esiti:** 2026-12-04 ◐ quotidiano
- **Forme usate:** aperta, `cp` di `estrai.sh` con il disco che si riempie a metà (2026-12-04)

### Solo cifre: glob su tutta la stringa, regex con le ancore
- **Fonte:** [[02-decisioni]] P2, P3; track extra 5
- **Livello:** 0 · **Prossima:** 2026-12-16
- **Esiti:** 2026-12-04 ✅ mensile · 2026-12-04 ❌ lezione (regex sull'estensione senza `$`: passavano `nota.gz.bak` e `log.gz.tar`) · 2026-12-09 ◐ quotidiano (`a.tar.gz` preso per `a@(.tar|.tgz)`; arrivato al `.gz` scoperto confrontando a pezzi)
- **Forme usate:** crocette, quale test riesce solo con sole cifre (2026-12-04); previsione, `a?(.tar|.tgz)` e `a@(.tar|.tgz)` su quattro nomi (2026-12-09)

### Glob estesi: `?( )` zero o una, `@( )` esattamente una
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-23
- **Esiti:** 2026-12-09 ✅ quotidiano (a distanza)
- **Forme usate:** previsione, `a?(.tar|.tgz)` e `a@(.tar|.tgz)` su `a.tar`, `a.tgz`, `a.tar.gz`, `a` (2026-12-09)

### `set -e` e i contesti in cui non interviene
- **Fonte:** [[13-espansioni]] P2
- **Livello:** 2 · **Prossima:** 2027-01-08
- **Esiti:** 2026-12-04 ✅ mensile · 2026-12-09 ✅ quotidiano (corpo di un ciclo: nessuna esenzione)
- **Forme usate:** crocette, `grep -q … && echo` con `set -e` (2026-12-04); previsione, `((c++))` nel corpo di un `for` (2026-12-09)

### `find -mtime`: i giorni interi e `+N`
- **Fonte:** track extra 4
- **Livello:** 1 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-04 ✅ mensile
- **Forme usate:** crocette, file di 29 giorni e 20 ore con `-mtime +29` (2026-12-04)

### `a && b || c` non è un `if`
- **Fonte:** [[02-decisioni]] P0, D12
- **Livello:** 1 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-04 ✅ mensile
- **Forme usate:** crocette, `[ -d /tmp ] && ls /nonesiste || echo` (2026-12-04)

### Chiavi ssh: `authorized_keys`, `known_hosts`, `ssh-copy-id`
- **Fonte:** [[laboratorio-chiave-ssh-github]]; resoconto W45
- **Livello:** 0 · **Prossima:** 2026-12-11
- **Esiti:** 2026-12-04 ◐ mensile
- **Forme usate:** crocette, cosa fa `ssh-copy-id utente@server` (2026-12-04)

### `read` e l'ultima riga senza a capo
- **Fonte:** [[13-espansioni]] P2
- **Livello:** 1 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-04 ✅ mensile
- **Forme usate:** previsione, `printf 'anna;10\nluca;20' | while IFS=';' read` (2026-12-04)

### L'ordine delle espansioni: graffe prima dei parametri, tilde fra virgolette
- **Fonte:** [[13-espansioni]] P0, P1, P3
- **Livello:** 1 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-04 ✅ mensile
- **Forme usate:** previsione, `{1..3} {1..$n} "{1..3}"` e `~ "~"` (2026-12-04)

### Divisione in parole: un nome con lo spazio passato a un comando
- **Fonte:** [[01-primo-script]] P0, P3; [[02-decisioni]] P1
- **Livello:** 0 · **Prossima:** 2026-12-11
- **Esiti:** 2026-12-04 ◐ mensile
- **Forme usate:** previsione, `touch $f` con `f="mio file.txt"`, poi `[ -f "$f" ]` e `ls | wc -l` (2026-12-04)

### La pipe: un buffer fisso nel kernel, chi è veloce aspetta, `SIGPIPE` se nessuno legge
- **Fonte:** resoconto W45; [[12-processi-pipe-subshell]]
- **Livello:** 0 · **Prossima:** 2026-12-14
- **Esiti:** 2026-12-04 ◐ mensile · 2026-12-07 ◐ quotidiano
- **Forme usate:** aperta, `produci | consuma` con 10 GB di dati e 2 GB di RAM (2026-12-04); aperta, `gzip -dc grande.tar.gz | tar -xf vecchio.tar`: cosa succede a `gzip` (2026-12-07)

### Page cache: scritto in RAM non vuol dire scritto su disco
- **Fonte:** resoconto W48 (repo git nella VM riparato)
- **Livello:** 0 · **Prossima:** 2026-12-14
- **Esiti:** 2026-12-04 ◐ mensile · 2026-12-07 ◐ settimanale
- **Forme usate:** aperta, i file di `.git` vuoti dopo lo spegnimento forzato, e cosa fa `poweroff` (2026-12-04); aperta, `cp` di 4 GB su una chiavetta finito in due secondi, staccarla subito, cosa fa «espelli» (2026-12-07)

### `printf %q`: scrivere argomenti che la shell rilegge uguali
- **Fonte:** [[13-espansioni]] P3
- **Livello:** 0 · **Prossima:** 2026-12-11
- **Esiti:** 2026-12-04 ◐ mensile
- **Forme usate:** aperta, `rm -r "/srv/dati vecchi"` annotato con `echo "$*"` e rilanciato dal registro (2026-12-04)

### Opzioni corte e lunghe con un valore (`-f archivio`, `--file=archivio`)
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-04 ❌ lezione (`tar -xvfC`, poi il dubbio su `-C=`) · 2026-12-07 ✅ quotidiano
- **Forme usate:** crocette, `tar -xvfC dest archivio.tar` (2026-12-07)

### `[[ x == *.tar ]]` confronta testo, non guarda il disco
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 0 · **Prossima:** 2026-12-11
- **Esiti:** 2026-12-04 ❌ lezione (condizione cambiata al posto del percorso dato a `tar`)
- **Forme usate:** —

### Unire stringhe in bash: pezzi attaccati, non `+`
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-04 ❌ lezione (`"${ARCHIVIO%%/*}"+'/'+"$BASE_AR"`) · 2026-12-07 ✅ quotidiano
- **Forme usate:** crocette, `p="$d"+'/'+"$n"; ls "$p"` (2026-12-07)

### In una pipe il comando di destra deve leggere da stdin (`-f -`)
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 0 · **Prossima:** 2026-12-11
- **Esiti:** 2026-12-04 ❌ lezione (`gzip -dc … | tar … -f "$BASE_AR"`)
- **Forme usate:** —

### `case`: vince il primo modello che corrisponde (`*.gz` prima di `*.tar.gz`)
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-04 ❌ lezione (`*.gz` al posto di `*.tar.gz`: il `.gz` singolo finiva a `tar`) · 2026-12-07 ✅ quotidiano
- **Forme usate:** crocette, `case` con `*.gz` prima di `*.tar.gz` su `foto.tar.gz` (2026-12-07)

### Il codice di una pipeline e `pipefail`
- **Fonte:** [[02-decisioni]] P3 D20
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-07 ✅ quotidiano
- **Forme usate:** crocette, `gzip -dc rotto.tar.gz | tar -xf - -C out; echo $?` senza `pipefail` (2026-12-07)

### La redirezione `>` svuota il file prima che il comando parta (`cmd X > X`)
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 0 · **Prossima:** 2026-12-14
- **Esiti:** 2026-12-04 ❌ lezione (regex senza `$`: `gzip -dc X > X` nella cartella di destinazione) · 2026-12-07 ◐ quotidiano · 2026-12-07 ❌ lezione (`estrai.sh dati/log.tgz dati` con un `.gz` singolo: previsto che scrivesse in `dati/log` e che l'originale restasse)
- **Forme usate:** previsione, `gzip -dc n.gz > n.gz`, poi `echo "codice $?"` e `wc -c < n.gz` (2026-12-07)

### Il nome non garantisce il contenuto: `file`, `file -z`, `gzip -dc | file -`
- **Fonte:** [[02-decisioni]] P3 D21-D22
- **Livello:** 0 · **Prossima:** 2026-12-14
- **Esiti:** 2026-12-07 ◐ quotidiano
- **Forme usate:** aperta, un `.gz` singolo rinominato `backup.tar.gz` passato a `estrai.sh`; esperimento con `file -b --mime-type` sul vero e sul falso (2026-12-07)

### La divisione intera tronca verso lo zero; segno del resto
- **Fonte:** [[14-aritmetica]] P0 D1
- **Livello:** 0 · **Prossima:** 2026-12-16
- **Esiti:** 2026-12-07 ❌ lezione (regola «fino a .5 per difetto»: previsto `9/5` = 2) · 2026-12-09 ❌ quotidiano (`-17 % 5` = 2: quoziente giusto, segno del resto no)
- **Forme usate:** crocette, `$((-17 / 5)) $((-17 % 5))` (2026-12-09)

### Valore posizionale nelle basi (`2#1010`, `16#ff`)
- **Fonte:** [[14-aritmetica]] P0 D3
- **Livello:** 1 · **Prossima:** 2026-12-23
- **Esiti:** 2026-12-07 ❌ lezione (`2#1010` = 9, `16#ff` = 240) · 2026-12-09 ✅ quotidiano
- **Forme usate:** crocette, `$((8#17)) $((2#110))` (2026-12-09)

### Operatori sui bit (`&`, `|`, `^`, `<<`)
- **Fonte:** [[14-aritmetica]] P0 D5
- **Livello:** 1 · **Prossima:** 2026-12-23
- **Esiti:** 2026-12-07 ❌ lezione («non so come si usano», arrivato riducendo) · 2026-12-09 ✅ quotidiano
- **Forme usate:** crocette, `$((5 & 4)) $((5 | 2)) $((1 << 3))` (2026-12-09)

### Complemento a due: `~0` = −1
- **Fonte:** [[14-aritmetica]] P0 D5
- **Livello:** 0 · **Prossima:** 2026-12-16
- **Esiti:** 2026-12-07 ❌ lezione (previsto 1, poi `2^64`) · 2026-12-09 ◐ quotidiano (detto solo «bit del segno acceso»; arrivato con `1111 + 0001` a 4 bit)
- **Forme usate:** aperta, perché `$((~0))` è −1 e non un numero enorme (2026-12-09)

### La shell non legge i decimali (`$((1.5 + 1))` è un errore)
- **Fonte:** [[14-aritmetica]] P0 D8
- **Livello:** 0 · **Prossima:** 2026-12-16
- **Esiti:** 2026-12-07 ❌ lezione (previsto 2) · 2026-12-09 ◐ quotidiano (virgola fissa a due pezzi, trappola `08` vista solo con il caso)
- **Forme usate:** aperta, `prezzo=19.90; $((prezzo * 3))`: perché e come ottenere `59.70` (2026-12-09)

### `(( 0 ))` esce con 1: aritmetica e codici di uscita invertiti
- **Fonte:** [[14-aritmetica]] P0 D9
- **Livello:** 0 · **Prossima:** 2026-12-16
- **Esiti:** 2026-12-07 ❌ lezione (previsto 0) · 2026-12-09 ❌ quotidiano (`(( n ))` con `n=0`: `no` giusto, poi `$?` = 0, letto come codice dell'`if` e non del secondo `(( n ))`)
- **Forme usate:** crocette, `if (( n ))` e `(( n )); echo $?` con `n=0` (2026-12-09)

### `let` divide gli argomenti ed espande il glob: servono le virgolette
- **Fonte:** [[14-aritmetica]] P0 D12
- **Livello:** 0 · **Prossima:** 2026-12-14
- **Esiti:** 2026-12-07 ❌ lezione («non so»)
- **Forme usate:** —

### Incremento sicuro con `set -e` (`((++i))` fallisce a −1, `i=$((i+1))` no)
- **Fonte:** [[14-aritmetica]] P0 D15
- **Livello:** 1 · **Prossima:** 2026-12-23
- **Esiti:** 2026-12-07 ❌ lezione (proposto `((++i))`) · 2026-12-09 ✅ quotidiano
- **Forme usate:** previsione, `set -e`, `c=0`, `((c++))` in un `for`: output e codice (2026-12-09)

### `$(( ))` dà testo, `(( ))` e `let` danno un codice di uscita
- **Fonte:** [[14-aritmetica]] P0 D16
- **Livello:** 1 · **Prossima:** 2026-12-23
- **Esiti:** 2026-12-07 ❌ lezione (`let` creduto un produttore di testo) · 2026-12-09 ✅ quotidiano
- **Forme usate:** crocette, `r=$(let 'x = 3 + 4'); echo "[$r] $x"` (2026-12-09)

## Installazione e sistema

### Fidarsi della chiave pubblica che verifica una firma
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D2
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione
- **Forme usate:** —

### Cosa va preso da un canale fidato: la chiave, non la firma
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D3
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione
- **Forme usate:** —

### Verificare una firma con `gpg` (WKD, `--verify`)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D3
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione
- **Forme usate:** —

### A cosa serve la scadenza di una chiave (se perdo chiave e certificato di revoca)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D9
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione («non so», poi arrivato a metà)
- **Forme usate:** —

### Certificare una chiave: si firma quella dell'altro (autofirma, `--sign-key`, `--lsign-key`)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D10
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione (firmata la propria chiave)
- **Forme usate:** —

### Scrivere un'immagine su un dispositivo dal Mac (`diskutil`, `unmountDisk`, `sudo dd`, `rdisk`, `bs`)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D12
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione (formattare prima, `lsblk` sul Mac, `unmount`, `dd` senza `sudo`)
- **Forme usate:** —

### Cosa controllare nel firmware prima di installare (ordine di avvio, Secure Boot, UEFI o CSM)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D14
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione (modalità di avvio chiesta)
- **Forme usate:** —

### Portare la rete a un server senza Wi-Fi (cavo, powerline, tethering)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D21
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione
- **Forme usate:** —

### Raggiungere una macchina dietro NAT senza rete in comune (VPN tipo Tailscale)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D25
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione
- **Forme usate:** —

### Perché l'orologio va sincronizzato prima di installare (firme, scadenze, certificati)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D26
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione
- **Forme usate:** —

### Filesystem della partizione EFI (FAT, letto dal firmware)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D30
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione («non so», poi arrivato)
- **Forme usate:** —

### Pacchetti per un'installazione su hardware vero (firmware, microcode, fsck, bootloader UEFI)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D33
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione
- **Forme usate:** —

### Perché configurare dentro il chroot e non dalla live (`chroot`, `arch-chroot`)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D35; [[laboratorio-installazione-arch]] D37
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione (già trovato nella VM, non ricordato)
- **Forme usate:** —

### Cosa configurare nel chroot e in che ordine
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D36
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione
- **Forme usate:** —

### Root senza password su una macchina senza schermo (`sudo` rotto, `su -`, modalità di emergenza)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D41
- **Livello:** 0 · **Prossima:** 2026-12-13
- **Esiti:** 2026-12-06 ❌ lezione
- **Forme usate:** —

### `ss -tln`: i socket TCP in ascolto, visti dal kernel della macchina stessa
- **Fonte:** [[laboratorio-port-scanner]] P0 D1
- **Livello:** 0 · **Prossima:** 2026-12-17
- **Esiti:** 2026-12-09 ❌ lezione («non so cosa faccia `ss -tln`») · 2026-12-10 ❌ quotidiano (`l` letto come *local*)
- **Forme usate:** crocette, il significato di `-t`, `-l`, `-n` (2026-12-10)

### Port scanner e superficie d'attacco: perché un target con pochi servizi
- **Fonte:** [[laboratorio-port-scanner]] P0 D1
- **Livello:** 0 · **Prossima:** 2026-12-16
- **Esiti:** 2026-12-09 ❌ lezione («non so cosa sia uno scanner»; arrivato con indizi al confronto con `ss`)
- **Forme usate:** —

### Indirizzo di ascolto: `0.0.0.0` tutti, `127.0.0.1` solo locale, `[::]` IPv6
- **Fonte:** [[laboratorio-port-scanner]] P2 D7, D8; [[laboratorio-port-scanner-basi-rete]] D5
- **Livello:** 0 · **Prossima:** 2026-12-11
- **Esiti:** 2026-12-09 ❌ lezione (previsto `sshd` solo su `192.168.77.4`; poi «nessuna riga visibile dalla Rocky», anche `0.0.0.0:22`) · 2026-12-10 ❌ quotidiano («non so leggere `ss`») · 2026-12-10 ◐ lezione (perché `sshd` ha due socket sulla 22: prima «deve poter ricevere input»; con `inet`/`inet6` di `lo` arrivato a uno per IPv4 e uno per IPv6) · 2026-12-10 ✅ lezione (D9: da fuori solo la 22, non `127.0.0.1:5432`)
- **Forme usate:** crocette, cosa vuol dire `0.0.0.0:22` (2026-12-10)

### L'indirizzo IP appartiene all'interfaccia, non alla macchina; il loopback è un'interfaccia virtuale
- **Fonte:** [[laboratorio-port-scanner-basi-rete]] D1
- **Livello:** 0 · **Prossima:** 2026-12-11
- **Esiti:** 2026-12-10 ◐ lezione (IP «della macchina», loopback come cosa «che fa la scheda»; con l'esempio Wi-Fi più cavo arrivato a un indirizzo per scheda)
- **Forme usate:** —

### Socket in ascolto: il programma chiede la porta al kernel (`socket`, `bind`, `listen`, `accept`)
- **Fonte:** [[laboratorio-port-scanner-basi-rete]] D4
- **Livello:** 0 · **Prossima:** 2026-12-11
- **Esiti:** 2026-12-10 ◐ lezione (prima: il kernel «deve sapere a che porta corrisponde ogni numero», confuso con `/etc/services`)
- **Forme usate:** —

### Sottorete: prefisso, maschera, rete (AND) e broadcast (bit host a 1)
- **Fonte:** [[14-aritmetica]] P1 D19
- **Livello:** 0 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-11 ❌ lezione (perché la rete di `192.168.10.37/22` è `192.168.8.0`: «non ho ancora studiato reti», lezione al volo)
- **Forme usate:** —

### Socket e descrittore: l'oggetto nel kernel e il numero del processo (`socket:[ino]`)
- **Fonte:** [[laboratorio-port-scanner-basi-rete]] passo 3
- **Livello:** 0 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-11 ◐ quotidiano (prima «il socket è IP più porta»; poi «il numero li unisce», confondendo il descrittore 3 con l'inode 5630; con `ino:` arrivato a tabella del processo e inode)
- **Forme usate:** aperta, `/proc/PID/fd` con `socket:[5630]` e `ss -tlne` con `ino:5630` (2026-12-11)

### Due `nc`: *traditional* vuole `-l -p PORTA`, senza porta il kernel ne sceglie una effimera
- **Fonte:** [[laboratorio-port-scanner-basi-rete]] D6
- **Livello:** 1 · **Prossima:** 2026-12-25
- **Esiti:** 2026-12-10 ❌ lezione («non so» perché `nc -l 5300` ascoltava sulla 43147) · 2026-12-11 ✅ quotidiano
- **Forme usate:** crocette, perché `nc -l 5300` ascolta sulla 43147 (2026-12-11)

### La «feature apposita» di `nc`: `-z` con un intervallo di porte (OpenBSD); `ncat` non fa scansioni
- **Fonte:** [[laboratorio-port-scanner]] P3
- **Livello:** 0 · **Prossima:** 2026-12-11
- **Esiti:** 2026-12-10 ❌ lezione (risposta chiesta)
- **Forme usate:** —

### Uno script con `nc` che torna sempre: stdin da `/dev/null`, `timeout` (124), `-w` per la connessione
- **Fonte:** [[laboratorio-port-scanner]] P4
- **Livello:** 0 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-10 ❌ lezione (soluzione chiesta) · 2026-12-11 ❌ quotidiano (124 letto come «host inesistente») · 2026-12-11 ◐ quotidiano (aperta: detto cosa sono i tre pezzi, non cosa riparano; «all'infinito» per il `SYN` senza risposta, poi con il conto 127 s; «non so» sul servizio muto, arrivato con le due parti che non chiudono)
- **Forme usate:** crocette, cosa vuol dire il codice 124 di `timeout 3 nc -w 2` (2026-12-11); aperta, quale caso ripara ciascuno di `< /dev/null`, `-w 2`, `timeout 3` (2026-12-11)

### Porta chiusa: risponde il kernel del target con `RST` («Connection refused»)
- **Fonte:** [[laboratorio-port-scanner-basi-rete]] D7
- **Livello:** 1 · **Prossima:** 2026-12-25
- **Esiti:** 2026-12-11 ✅ quotidiano
- **Forme usate:** crocette, chi risponde a `nc` sulla 23 chiusa (2026-12-11)

### `getent hosts` con un indirizzo cerca il nome; `getent ahosts` accetta l'indirizzo
- **Fonte:** [[laboratorio-port-scanner]] P5
- **Livello:** 0 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-11 ❌ quotidiano («non so»)
- **Forme usate:** crocette, `hosts` fallisce e `ahosts` riesce su `192.168.77.4` (2026-12-11)

### Firewall che rifiuta: ICMP *host prohibited*, mostrato come «No route to host»
- **Fonte:** [[laboratorio-port-scanner]] extra firewall
- **Livello:** 0 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-11 ❌ quotidiano («non so»)
- **Forme usate:** crocette, 8080 in ascolto sulla Rocky e «No route to host» dalla Debian (2026-12-11)

### `ping` usa ICMP: dice che il kernel risponde, non quali porte sono aperte
- **Fonte:** [[laboratorio-port-scanner]] P1 D6
- **Livello:** 0 · **Prossima:** 2026-12-17
- **Esiti:** 2026-12-10 ❌ quotidiano («non so niente di reti») · 2026-12-10 ✅ lezione ([[laboratorio-port-scanner-basi-rete]] D8: ping riuscito, la 23 resta da provare)
- **Forme usate:** crocette, cosa sai dopo un ping riuscito (2026-12-10)

### Somma di controllo: integrità sì, autenticità solo con la firma
- **Fonte:** [[laboratorio-port-scanner]] P0
- **Livello:** 1 · **Prossima:** 2026-12-24
- **Esiti:** 2026-12-10 ✅ quotidiano
- **Forme usate:** crocette, `SHA512SUMS` dallo stesso server (2026-12-10)

### Cosa eredita un clone di VirtualBox (disco, chiavi, nome host) e cosa no (il MAC)
- **Fonte:** [[laboratorio-port-scanner]] P0
- **Livello:** 1 · **Prossima:** 2026-12-24
- **Esiti:** 2026-12-10 ✅ quotidiano
- **Forme usate:** crocette, cosa è diverso dopo `clonevm` (2026-12-10)
