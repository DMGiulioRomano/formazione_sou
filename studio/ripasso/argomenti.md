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
| Assegnazione davanti al comando (`x=… cmd`) letta come assegnazione normale | 6 | 01 D4; 02 P2 (due volte); mensile 2026-12-04; settimanale 2026-12-07; domande sul port scanner 2026-12-14 |
| Confronto lessicografico usato al posto di quello numerico | 2 | 02 P0; 02 P2 |
| Caratteri speciali delle regex dimenticati (il punto, le ancore) | 4 | 02 P1 `m.rio`; 02 P2 `^` e `/va.`; 02 P3 `$` |
| Due shell leggono la stessa riga (virgolette consumate da `ssh`) | 2 | 01 P2; 01 P3 |
| Variabili o `$( )` senza virgolette che si spezzano o spariscono | 7 | 01 P2, P3; 02 P0, P1, P3; settimanale 2026-12-03; mensile 2026-12-04 |
| Redirezione: chi la esegue e quando (la shell, prima del comando) | 5 | 02 P3; quotidiano 2026-12-07; `estrai.sh` 2026-12-07; settimanale 2026-12-14; `cleanup` 2026-12-17 |
| Zero iniziale letto come ottale | 4 | 02 P0; 02 P2; quotidiano 2026-12-09; quotidiano 2026-12-15 |
| Subshell: `exit`, variabili e cartella corrente che si perdono | 5 | 13 P2; 02 P2 (due volte); settimanale 2026-12-03; settimanale 2026-12-07 |
| Dentro le quadre di una regex: `\|` letta come OR, o l'insieme letto come più di un carattere | 3 | esercizio 7 track extra 2026-12-22; quotidiano 2026-12-23; settimanale 2026-12-28 |
| Lavoro fermato (Ctrl+Z) creduto terminato | 3 | 25 P0; quotidiano 2026-12-04; `verifica.sh` del port scanner 2026-12-10 |

## Scripting

### Assegnazione davanti a un comando (`x=5 cmd`)
- **Fonte:** [[01-primo-script]] D4; [[02-decisioni]] P2
- **Livello:** 0 · **Prossima:** 2026-12-21
- **Esiti:** 2026-11-12 ❌ lezione · 2026-11-30 ❌ lezione · 2026-11-30 ❌ lezione · 2026-12-04 ❌ mensile · 2026-12-07 ❌ settimanale (risposto `1` e `1`: non visto che `bash -c` riceve `x=2` nell'ambiente) · 2026-12-14 ✅ quotidiano · 2026-12-14 ❌ domande sul port scanner (`LC_ALL=C timeout … nc`: creduto che valga solo per `timeout` e non passi a `nc`; l'ambiente si eredita)
- **Forme usate:** crocette, `x=5; x=9 echo "$x"; echo "$x"` (2026-12-04); crocette, `x=2 bash -c 'echo $x'` poi `echo $x` (2026-12-07); aperta, `LANG=C sort` e `LANG=C; sort` (2026-12-14); crocette, `LC_ALL=C timeout 3 nc …`: per chi vale (2026-12-14)

### Dove finisce il nome di una variabile (`$nomeX`, `${nome}`)
- **Fonte:** [[01-primo-script]] P0
- **Livello:** 0 · **Prossima:** 2026-12-16
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-01 ◐ quotidiano · 2026-12-09 ◐ quotidiano (graffe messe prima su `anno`)
- **Forme usate:** previsione, `"$file_$ext"`, `"$file.$ext"`, `"${file}_$ext"`, `"$file-2024"` (2026-12-01); trovare l'errore, `"$prefisso_$anno.tar"` (2026-12-09)

### Lo shebang lo legge il kernel (`#!`, `execve`, `env`)
- **Fonte:** [[01-primo-script]] D17
- **Livello:** 2 · **Prossima:** 2027-01-21
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-01 ✅ quotidiano · 2026-12-22 ✅ quotidiano
- **Forme usate:** aperta, `#!/bin/bsh`: perché `./s.sh` fallisce e `bash s.sh` no (2026-12-01); aperta, `bash fetch_address` funziona e `./fetch_address` dà `/bin/bash4: bad interpreter` (2026-12-22)

### Cosa stampa `bash -x` e dove
- **Fonte:** [[01-primo-script]] D26
- **Livello:** 1 · **Prossima:** 2027-01-11
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-07 ◐ quotidiano · 2026-12-28 ✅ quotidiano
- **Forme usate:** previsione, `bash -x s.sh > out.txt` con `n=3; echo "ciao $n"`: terminale e file (2026-12-07); leggere una traccia, `+ rm mio file.txt` e `2> traccia.txt` (2026-12-28)

### I permessi sono metadati dell'inode
- **Fonte:** [[01-primo-script]] D27
- **Livello:** 1 · **Prossima:** 2026-12-28
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-04 ◐ quotidiano · 2026-12-11 ◐ quotidiano (prima «resta `f`, manca la ricorsione», poi «contano i permessi di `f`»; con «il nome sta nella cartella» arrivato a `d` scrivibile, `0`, `ls` vuoto) · 2026-12-14 ✅ quotidiano
- **Forme usate:** previsione, `ln a b`, `chmod 600 a`, `mv a c`: permessi di `b` e `c` (2026-12-04); previsione, `rm -f d/f` con `f` a 444 e `d` scrivibile (2026-12-11); crocette, `rm -f d/f` con `d` a 555 e `f` a 644 (2026-12-14)

### `"$@"` e `"$*"`: i confini fra argomenti
- **Fonte:** [[01-primo-script]] P2, D21
- **Livello:** 2 · **Prossima:** 2027-01-17
- **Esiti:** 2026-11-12 ❌ lezione · 2026-12-03 ✅ settimanale · 2026-12-18 ✅ quotidiano
- **Forme usate:** aperta, involucro che lancia `"$*"`, poi `$@`, con un percorso che contiene uno spazio (2026-12-03); previsione, `set -- 'a   b' c` con `"["$*"]"` e `"[$*]"` (2026-12-18)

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
- **Livello:** 2 · **Prossima:** 2027-01-13
- **Esiti:** 2026-11-24 ❌ lezione · 2026-11-27 ❌ lezione · 2026-12-03 ◐ settimanale · 2026-12-10 ✅ quotidiano · 2026-12-14 ✅ settimanale
- **Forme usate:** previsione, 80 e 100 con `<` in `[[ ]]`, `-lt` in `[ ]` e `<` in `[ ]` (2026-12-03); trova l'errore, avviso disco con `[[ $uso > 90 ]]` su 8, 95, 100 (2026-12-10); previsione, `[[ $uso > 90 ]]` con `uso=100` (2026-12-14)

### Ottale e decimale: `-eq` in `[ ]`, `(( ))`, `-lt` in `[[ ]]`, `10#`
- **Fonte:** [[02-decisioni]] P0 D6; P2
- **Livello:** 0 · **Prossima:** 2026-12-22
- **Esiti:** 2026-11-24 ❌ lezione · 2026-11-30 ❌ lezione · 2026-12-01 ✅ quotidiano · 2026-12-09 ◐ quotidiano (decimali `08` nella virgola fissa, visto con il caso `19.08`) · 2026-12-14 ✅ settimanale · 2026-12-15 ❌ quotidiano (`00000022` letto come 22 dentro `(( ))`; vale 18)
- **Forme usate:** crocette, `[[ 08 -lt 90 ]]` (2026-12-01); trovare l'errore, `19.08` spezzato e passato a `$(( ))` (2026-12-09); crocette, `n=08; (( n > 5 ))` (2026-12-14); di passaggio, `00000022` proposto come porta nell'aperta sull'overflow (2026-12-15)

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
- **Livello:** 1 · **Prossima:** 2026-12-28
- **Esiti:** 2026-11-26 ❌ lezione · 2026-12-03 ✅ settimanale · 2026-12-07 ❌ lezione (`echo … 2>&1` per scrivere su stderr in `estrai.sh`; non ricordava come mandare stdout su stderr) · 2026-12-10 ◐ lezione (`nc … 22 2>/dev/null` mostra ancora il banner: concluso «è stderr»; rileggendo quale canale aveva buttato, arrivato a stdout) · 2026-12-14 ✅ quotidiano
- **Forme usate:** crocette, `echo … 2>&1` in uno script lanciato con `> out.txt 2> err.txt` (2026-12-03); trovare l'errore, `errore() { echo … 2>&1; }` con `2>/dev/null` (2026-12-14)

### Il codice di uscita di un `while`
- **Fonte:** [[02-decisioni]] P1
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-11-26 ❌ lezione · 2026-12-03 ❌ settimanale · 2026-12-07 ✅ settimanale
- **Forme usate:** crocette, ciclo con `[[ $riga == mario ]]` su tre righe (2026-12-03); crocette, `printf 'a\nb\n' | while read -r r; do [ "$r" = a ]; done; echo $?` (2026-12-07)

### `-z`, `-f`, `-r`: il nome o il file
- **Fonte:** [[02-decisioni]] P1 D11
- **Livello:** 1 · **Prossima:** 2027-01-11
- **Esiti:** 2026-11-26 ❌ lezione · 2026-12-04 ◐ quotidiano · 2026-12-07 ❌ lezione (`[ -f uscita ]` in `estrai.sh`: una cartella con quel nome passava) · 2026-12-28 ✅ quotidiano
- **Forme usate:** previsione, i tre test su `""`, `/etc`, `/etc/shadow` e `nonesiste` (2026-12-04); trovare l'errore, `[[ -z $file ]]` per riconoscere un log di 0 byte (2026-12-28)

### Le fonti degli utenti: `nsswitch.conf`, SSSD, `getent`
- **Fonte:** [[02-decisioni]] P1 D13
- **Livello:** 0 · **Prossima:** 2027-01-05
- **Esiti:** 2026-11-26 ❌ lezione · 2026-12-03 ✅ settimanale · 2026-12-29 ❌ quotidiano (giusto che gli utenti stiano in un database centrale; non ricordati il ruolo di `nsswitch.conf` e `getent`, ripasso chiesto)
- **Forme usate:** crocette, `id` trova l'utente e `grep` su `/etc/passwd` no (2026-12-03); aperta, `mario` entra via ssh ma `grep` su `/etc/passwd` non lo trova, riga `passwd: files sss` (2026-12-29)

### `grep`: cosa conta come corrispondenza (punto, `-w`, `-F`, ancore di riga)
- **Fonte:** [[02-decisioni]] P1; P2
- **Livello:** 1 · **Prossima:** 2027-01-06
- **Esiti:** 2026-11-26 ❌ lezione · 2026-11-27 ❌ lezione · 2026-11-30 ❌ lezione · 2026-12-01 ✅ quotidiano · 2026-12-30 ◐ quotidiano (punto letto come «qualsiasi alfanumerico», dimenticata la riga con testo prima; `-w` lasciava `10x0y2z15`; con un indizio arrivato a `^10\.0\.2\.15$`)
- **Forme usate:** crocette, `grep " ${m}$"` con `m=/v.r` (2026-12-01); previsione, `grep '10.0.2.15'` su quattro righe simili, e come tenerne una (2026-12-30)

### Pipe e `$( )` girano in subshell: `exit` e variabili si perdono
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 1 · **Prossima:** 2027-01-11
- **Esiti:** 2026-11-27 ❌ lezione · 2026-11-27 ❌ lezione · 2026-12-03 ◐ settimanale · 2026-12-04 ◐ quotidiano · 2026-12-07 ◐ settimanale · 2026-12-28 ✅ quotidiano (dubbio su cosa cattura `$( )`: solo lo stdout)
- **Forme usate:** previsione, `printf | while` con un contatore e `exit 3` nel corpo, poi `echo` di contatore e `$?` (2026-12-03); previsione, `(cd /etc && false) || ( echo "errore $?"; pwd; exit 5 )` (2026-12-04); previsione, `echo /etc | while read -r d; do cd "$d"; done; pwd` (2026-12-07); previsione, `exit 2` in una funzione chiamata con `stato=$(verifica …)` (2026-12-28)

### `<` vuole un file, `<<<` un testo
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 2 · **Prossima:** 2027-01-20
- **Esiti:** 2026-11-27 ❌ lezione · 2026-12-04 ✅ quotidiano · 2026-12-21 ✅ settimanale (canale stderr non detto)
- **Forme usate:** previsione, `wc -c` con `< /etc/hostname`, `<<< /etc/hostname` e `< "lab-rocky"` (2026-12-04); previsione, `head -1 "$a"` contro `head -1 <<< "$a"` con `a` su due righe (2026-12-21)

### Il risultato su stdout, gli errori su stderr
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 0 · **Prossima:** 2026-12-24
- **Esiti:** 2026-11-27 ❌ lezione · 2026-12-03 ◐ settimanale · 2026-12-10 ◐ quotidiano · 2026-12-17 ◐ quotidiano (codici 0 e 1 giusti; «non ricordo» sul banner; con `cat` e il descrittore 1 arrivato a banner su stdout, `Connection refused` sparito)
- **Forme usate:** aperta, `stato-backup.sh` con `VECCHIO`, `CRITICO` e «non riesco a leggere», catturato con `$( )` e `2> /dev/null` (2026-12-03); trova l'errore, `conta.sh` su `/etc/shadow` catturato con `n=$( )` (2026-12-10); previsione, `nc -w 2` sulla 22 e sulla 23 con `</dev/null 2>/dev/null` (2026-12-17)

### Parametro, variabile, valore
- **Fonte:** [[02-decisioni]] P2 D14
- **Livello:** 1 · **Prossima:** 2026-12-25
- **Esiti:** 2026-11-27 ◐ lezione · 2026-12-04 ◐ mensile · 2026-12-11 ✅ quotidiano
- **Forme usate:** aperta, «`$1` è una variabile, gli do un valore con `1=ciao`», e cos'è `$?` (2026-12-04); trova l'errore fra `nome=ciao`, `1=ciao`, `set --`, `${1:-vuoto}` (2026-12-11)

### `read`: l'ultimo nome prende il resto, `-r` e le barre rovesciate
- **Fonte:** [[02-decisioni]] P2
- **Livello:** 3 · **Prossima:** a campione nel mensile
- **Esiti:** 2026-11-30 ❌ lezione · 2026-12-01 ✅ quotidiano · 2026-12-07 ✅ quotidiano · 2026-12-18 ✅ quotidiano
- **Forme usate:** crocette, `read -r a b <<< "uno due tre"` (2026-12-01); previsione, una riga di `df -P` con `/mnt/mio disco` letta con sei e con sette nomi (2026-12-07); crocette, `echo "uno due tre quattro" | { read a b; echo "$b"; }` (2026-12-18)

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
- **Livello:** 2 · **Prossima:** 2027-01-13
- **Esiti:** 2026-12-01 ◐ quotidiano · 2026-12-01 ❌ lezione (`${ARCHIVIO%%\.*}` su `dati/pacchetto.tar.gz` letto come «basename senza suffisso»: la cartella resta, `%%` taglia dal primo punto) · 2026-12-01 ❌ lezione (di nuovo: `${BASE_AR%%\.*}` su un percorso con un punto in una cartella dava `/tmp/tmp.tar`) · 2026-12-07 ✅ settimanale · 2026-12-14 ✅ domande sul port scanner
- **Forme usate:** previsione, `foto.2024.jpg` con i quattro operatori (2026-12-01); crocette, `${p##*.}` e `${p%%.*}` su `/srv/backup.2026.tar.gz` (2026-12-07); crocette, `${0##*/}` su `/home/remoto/bin/port-scanner.sh` (2026-12-14)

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
- **Livello:** 2 · **Prossima:** 2027-01-27
- **Esiti:** 2026-12-04 ✅ quotidiano · 2026-12-28 ✅ settimanale
- **Forme usate:** crocette, script con il solo `if [[ $f == *.tar ]]` lanciato su `note.txt` (2026-12-04); previsione, comando inesistente a metà script e `echo` finale (2026-12-28)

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
- **Livello:** 1 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-04 ◐ quotidiano · 2026-12-16 ✅ quotidiano
- **Forme usate:** aperta, `cp` di `estrai.sh` con il disco che si riempie a metà (2026-12-04); previsione, `cd` fallito prima di `rm -rf ./*` (2026-12-16)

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
- **Livello:** 1 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-04 ◐ mensile · 2026-12-15 ✅ quotidiano
- **Forme usate:** crocette, cosa fa `ssh-copy-id utente@server` (2026-12-04); aperta, «REMOTE HOST IDENTIFICATION HAS CHANGED» dopo la reinstallazione della Debian (2026-12-15)

### `read` e l'ultima riga senza a capo
- **Fonte:** [[13-espansioni]] P2
- **Livello:** 1 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-04 ✅ mensile
- **Forme usate:** previsione, `printf 'anna;10\nluca;20' | while IFS=';' read` (2026-12-04)

### L'ordine delle espansioni: graffe prima dei parametri, tilde fra virgolette
- **Fonte:** [[13-espansioni]] P0, P1, P3
- **Livello:** 1 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-04 ✅ mensile · 2026-12-14 ❌ domande sul port scanner (`for p in {$inizio..$fine}`: creduto che il ciclo non giri; gira una volta con la parola `{20..22}`) · 2026-12-15 ✅ quotidiano
- **Forme usate:** previsione, `{1..3} {1..$n} "{1..3}"` e `~ "~"` (2026-12-04); crocette, `for porta in {$inizio..$fine}` con 20 e 22 (2026-12-14); previsione, `echo file{1..$n}.txt` e `$?` (2026-12-15)

### Divisione in parole: un nome con lo spazio passato a un comando
- **Fonte:** [[01-primo-script]] P0, P3; [[02-decisioni]] P1
- **Livello:** 1 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-04 ◐ mensile · 2026-12-15 ✅ quotidiano
- **Forme usate:** previsione, `touch $f` con `f="mio file.txt"`, poi `[ -f "$f" ]` e `ls | wc -l` (2026-12-04); trovare l'errore, `du -sh $backup` con `/srv/dati vecchi` (2026-12-15)

### La pipe: un buffer fisso nel kernel, chi è veloce aspetta, `SIGPIPE` se nessuno legge
- **Fonte:** resoconto W45; [[12-processi-pipe-subshell]]
- **Livello:** 0 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-04 ◐ mensile · 2026-12-07 ◐ quotidiano · 2026-12-30 ◐ quotidiano (creduto che a fermare `yes` fosse il buffer pieno; con due indizi arrivato a `head` che termina e a un segnale, detto «un kill», non il nome `SIGPIPE`)
- **Forme usate:** aperta, `produci | consuma` con 10 GB di dati e 2 GB di RAM (2026-12-04); aperta, `gzip -dc grande.tar.gz | tar -xf vecchio.tar`: cosa succede a `gzip` (2026-12-07); aperta, `yes | head -n 2`: che cosa ferma `yes` (2026-12-30)

### Page cache: scritto in RAM non vuol dire scritto su disco
- **Fonte:** resoconto W48 (repo git nella VM riparato)
- **Livello:** 1 · **Prossima:** 2027-01-12
- **Esiti:** 2026-12-04 ◐ mensile · 2026-12-07 ◐ settimanale · 2026-12-29 ✅ quotidiano («versione virtualizzata» per page cache, «dispositivo raw» per dispositivo a blocchi)
- **Forme usate:** aperta, i file di `.git` vuoti dopo lo spegnimento forzato, e cosa fa `poweroff` (2026-12-04); aperta, `cp` di 4 GB su una chiavetta finito in due secondi, staccarla subito, cosa fa «espelli» (2026-12-07); previsione, `dd` su una chiavetta in 1,6 s e poi `sync` per 1m12s (2026-12-29)

### `printf %q`: scrivere argomenti che la shell rilegge uguali
- **Fonte:** [[13-espansioni]] P3
- **Livello:** 0 · **Prossima:** 2026-12-23
- **Esiti:** 2026-12-04 ◐ mensile · 2026-12-16 ◐ quotidiano (due argomenti giusto; forma prevista `"dati vecchi" "l'anno"`, con l'indizio del carattere singolo arrivato a `dati\ vecchi l\'anno`)
- **Forme usate:** aperta, `rm -r "/srv/dati vecchi"` annotato con `echo "$*"` e rilanciato dal registro (2026-12-04); previsione, `printf '%q %q\n'` su `dati vecchi` e `l'anno` (2026-12-16)

### Opzioni corte e lunghe con un valore (`-f archivio`, `--file=archivio`)
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-04 ❌ lezione (`tar -xvfC`, poi il dubbio su `-C=`) · 2026-12-07 ✅ quotidiano
- **Forme usate:** crocette, `tar -xvfC dest archivio.tar` (2026-12-07)

### `[[ x == *.tar ]]` confronta testo, non guarda il disco
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-04 ❌ lezione (condizione cambiata al posto del percorso dato a `tar`) · 2026-12-16 ✅ quotidiano
- **Forme usate:** previsione, `[[ $f == *.tar ]]` su `archivio.tar` e `archivio.tar.gz` senza file sul disco (2026-12-16)

### Unire stringhe in bash: pezzi attaccati, non `+`
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-04 ❌ lezione (`"${ARCHIVIO%%/*}"+'/'+"$BASE_AR"`) · 2026-12-07 ✅ quotidiano
- **Forme usate:** crocette, `p="$d"+'/'+"$n"; ls "$p"` (2026-12-07)

### In una pipe il comando di destra deve leggere da stdin (`-f -`)
- **Fonte:** [[02-decisioni]] P3
- **Livello:** 1 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-04 ❌ lezione (`gzip -dc … | tar … -f "$BASE_AR"`) · 2026-12-14 ✅ quotidiano
- **Forme usate:** trovare l'errore, `gzip -dc backup.tar.gz | tar -xf backup.tar` (2026-12-14)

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
- **Livello:** 0 · **Prossima:** 2026-12-25
- **Esiti:** 2026-12-04 ❌ lezione (regex senza `$`: `gzip -dc X > X` nella cartella di destinazione) · 2026-12-07 ◐ quotidiano · 2026-12-07 ❌ lezione (`estrai.sh dati/log.tgz dati` con un `.gz` singolo: previsto che scrivesse in `dati/log` e che l'originale restasse) · 2026-12-14 ◐ settimanale (detto «saranno sempre 3 righe»; con l'indizio su chi esegue `sort` e `>` arrivato a 0) · 2026-12-17 ◐ esercizio track 1 step 8 (`cleanup` da utente: detto «la shell verifica se può leggere»; con la domanda su cosa chiede `>` arrivato a scrittura, troncamento e `cat` mai lanciato) · 2026-12-18 ◐ quotidiano (firma della shell spiegata subito; «si blocca» vago: con l'indizio su `Log cleaned up.` detto che `cat` non parte e lo script prosegue; `$?` = 1 non detto)
- **Forme usate:** previsione, `gzip -dc n.gz > n.gz`, poi `echo "codice $?"` e `wc -c < n.gz` (2026-12-07); previsione, `sort elenco.txt > elenco.txt; wc -l < elenco.txt` (2026-12-14); aperta, firma dell'errore `cleanup.sh: riga 5: messages: Permesso negato` e sorte di `cat` (2026-12-18)

### Il nome non garantisce il contenuto: `file`, `file -z`, `gzip -dc | file -`
- **Fonte:** [[02-decisioni]] P3 D21-D22
- **Livello:** 0 · **Prossima:** 2026-12-22
- **Esiti:** 2026-12-07 ◐ quotidiano · 2026-12-15 ❌ quotidiano (scelto `file -b --mime-type`, che dice `application/gzip` per tutti e due)
- **Forme usate:** aperta, un `.gz` singolo rinominato `backup.tar.gz` passato a `estrai.sh`; esperimento con `file -b --mime-type` sul vero e sul falso (2026-12-07); crocette, quale comando rivela che `log.tar.gz` non contiene un tar (2026-12-15)

### La divisione intera tronca verso lo zero; segno del resto
- **Fonte:** [[14-aritmetica]] P0 D1
- **Livello:** 0 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-07 ❌ lezione (regola «fino a .5 per difetto»: previsto `9/5` = 2) · 2026-12-09 ❌ quotidiano (`-17 % 5` = 2: quoziente giusto, segno del resto no) · 2026-12-14 ❌ settimanale (`-17 % 5`: detto 2, è -2; quoziente -3 giusto)
- **Forme usate:** crocette, `$((-17 / 5)) $((-17 % 5))` (2026-12-09); crocette, `$(( -17 \/ 5 )) $(( -17 % 5 ))` (2026-12-14)

### Valore posizionale nelle basi (`2#1010`, `16#ff`)
- **Fonte:** [[14-aritmetica]] P0 D3
- **Livello:** 1 · **Prossima:** 2026-12-23
- **Esiti:** 2026-12-07 ❌ lezione (`2#1010` = 9, `16#ff` = 240) · 2026-12-09 ✅ quotidiano
- **Forme usate:** crocette, `$((8#17)) $((2#110))` (2026-12-09)

### Overflow a 64 bit: un numero enorme in `$(( ))` gira e può rientrare nell'intervallo
- **Fonte:** [[port-scanner]] (`controlla_porta`, `${#1} <= 5`)
- **Livello:** 0 · **Prossima:** 2026-12-22
- **Esiti:** 2026-12-14 ❌ domande sul port scanner (creduto che il limite di 5 cifre serva a non passare a `nc` una stringa lunga; `18446744073709551617` vale 1) · 2026-12-15 ◐ quotidiano (prima `00000022`, poi «32 bit, dà errore», poi «un IP»; arrivato a 2⁶⁴ + 22 = 22 con la domanda ridotta)
- **Forme usate:** crocette, perché `${#1} <= 5` prima del controllo 1-65535 (2026-12-14); aperta, trovare un argomento che supera `(( $1 >= 1 && $1 <= 65535 ))` (2026-12-15)

### Operatori sui bit (`&`, `|`, `^`, `<<`)
- **Fonte:** [[14-aritmetica]] P0 D5
- **Livello:** 2 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-07 ❌ lezione («non so come si usano», arrivato riducendo) · 2026-12-09 ✅ quotidiano · 2026-12-14 ✅ quotidiano (precedenza: `1 << 2 + 1` = 8) · 2026-12-14 ◐ quotidiano (previsione: numeri giusti, perché «bitwise prima di and»; con l'indizio che anche `&` è sui bit, arrivato a shift prima, 1020, poi `& 255`)
- **Forme usate:** crocette, `$((5 & 4)) $((5 | 2)) $((1 << 3))` (2026-12-09); crocette, `$(( 1 << 2 + 1 ))` (2026-12-14); previsione, `m=$(( 255 << 2 & 255 ))` e `10 & m` (2026-12-14)

### Complemento a due: `~0` = −1
- **Fonte:** [[14-aritmetica]] P0 D5
- **Livello:** 1 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-07 ❌ lezione (previsto 1, poi `2^64`) · 2026-12-09 ◐ quotidiano (detto solo «bit del segno acceso»; arrivato con `1111 + 0001` a 4 bit) · 2026-12-14 ✅ settimanale (a 4 bit: `1010` = −8 + 2)
- **Forme usate:** aperta, perché `$((~0))` è −1 e non un numero enorme (2026-12-09); aperta, perché `$(( ~5 ))` vale −6 (2026-12-14)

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
- **Livello:** 0 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-07 ❌ lezione («non so») · 2026-12-30 ◐ quotidiano (creduto un argomento solo e l'assegnazione non permessa; con `printf '<%s>\n'` arrivato ai tre argomenti e alla correzione `let n="5 + 3"`)
- **Forme usate:** trovare l'errore, `let n=5 + 3; echo "$n"` (2026-12-30)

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

### awk: il programma gira una volta per ogni record
- **Fonte:** [[lezione-awk]] D2
- **Livello:** 1 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-18 ❌ lezione (`{ print; print "---" }`: previsto un solo `---` alla fine del file, poi «alla fine della riga»; arrivato a «alla riga sotto», dopo ogni riga) · 2026-12-21 ✅ quotidiano
- **Forme usate:** previsione, `BEGIN`, `{ print NR ": " $0 }`, `END { print NR }` su due righe (2026-12-21)

### awk: il separatore di campo predefinito è lo spazio, non la virgola
- **Fonte:** [[lezione-awk]] D3
- **Livello:** 0 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-18 ❌ lezione (`awk '{ print $1 }'` su un CSV: detto «la prima colonna»; con l'indizio delle colonne di `ps` arrivato a «tutta la riga, serve `-F ','`»; chiamati «argomenti» i campi) · 2026-12-21 ❌ quotidiano (`print $2` su un CSV senza spazi: scelto «errore, il secondo campo non esiste»; un campo oltre `NF` vale stringa vuota, nessun errore)
- **Forme usate:** crocette, `awk '{ print $2 }'` su `mela,3,rossa` (2026-12-21)

### awk: `NF` è il numero di campi del record corrente, non un totale
- **Fonte:** [[lezione-awk]] D4
- **Livello:** 1 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-18 ◐ lezione (detto «numero totale di campi»; previsione prima solo descritta, poi coi valori giusti) · 2026-12-21 ✅ quotidiano
- **Forme usate:** crocette, `printf 'a b c\nd e\n' | awk '{ print NF }'` (2026-12-21)

### awk: condizione di confronto (`$2 > 3`), numerica se i due lati sembrano numeri
- **Fonte:** quotidiano 2026-12-21
- **Livello:** 0 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-21 ❌ quotidiano («non conosco la sintassi `$2 > 3`»; spiegata)
- **Forme usate:** —

### Shebang di un programma awk: `#!/usr/bin/awk -f`
- **Fonte:** [[lezione-awk]] D10
- **Livello:** 1 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-18 ❌ lezione (proposto lo shebang di bash, poi `#!/usr/bin/awk` senza `-f`; non visto che il kernel lancia `interprete script argomenti` e che per awk il primo argomento è il testo del programma; risposta chiesta) · 2026-12-21 ✅ quotidiano
- **Forme usate:** crocette, quale prima riga per `./conta.awk dati.csv` (2026-12-21)

### awk: un programma è solo regole, fuori dalle graffe c'è solo la condizione
- **Fonte:** [[lezione-awk]] D9
- **Livello:** 1 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-18 ◐ lezione (per stampare una volta sola proposto di «scrivere fuori dalle graffe»; con l'indizio della condizione speciale arrivato a `BEGIN`) · 2026-12-21 ✅ quotidiano (detto «una cosa da porre all'inizio»: `BEGIN` dice quando gira, prima del primo record)
- **Forme usate:** previsione, `BEGIN` ed `END` con `NR` (2026-12-21)

### awk: le opzioni (`-F`) e gli apici sono della riga di comando, non del programma
- **Fonte:** [[lezione-awk]] passo 8, esercizio AWK track extra
- **Livello:** 1 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-18 ❌ esercizio (apici singoli nel file `.awk`: arrivato con l'indizio su chi li toglie; `-F ,` scritto nel file, accettato da awk come codice senza errori; `BEGIN { FS = "," }` chiesto) · 2026-12-21 ✅ quotidiano (apici: «servono alla shell contro espansione e word splitting»; non detto in chiaro che awk li riceve come codice) · 2026-12-21 ◐ quotidiano (`-F ,` nel file: prima «serve `BEGIN`», poi `BEGIN FS=,`, poi `BEGIN {FS=","}`; con il caso ridotto «`-F` è vuota, quindi falsa»; spiegata la condizione di intervallo)
- **Forme usate:** aperta, `'$2 > 3 { print $1 }'` con gli apici dentro `conta.awk` (2026-12-21); aperta, `-F ,` su una riga del file: perché niente errore e niente output, come impostare il separatore (2026-12-21)

### Regex: il quantificatore va dopo il pezzo che ripete (`[a-z]+`, non `+[a-z]`)
- **Fonte:** esercizio 7 track extra (`esercizi/track-extra/bash/7`)
- **Livello:** 0 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-21 ❌ esercizio (scritto `+[a-z]`; maiuscole dimenticate, arrivato a `[a-zA-Z]+` con l'esempio `[0-9a-f]`)
- **Forme usate:** —

### Regex: `[^…]` vuol dire «tranne», `$` è la fine riga, `?` è un quantificatore
- **Fonte:** esercizio 7 track extra (`esercizi/track-extra/bash/7`)
- **Livello:** 0 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-21 ❌ esercizio (`[^…]` non trovato; arrivato a `^#[^!]` per salvare lo shebang; per la riga `#` da sola scritto `^#([^!]|?)`, con `?` al posto di `$`; lasciato aperto)
- **Forme usate:** —

### awk: una regex con `^` e `$` è ancorata a tutto il record, non al campo
- **Fonte:** esercizio AWK track extra
- **Livello:** 1 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-18 ◐ esercizio (`/^banana$/` non stampava nulla; corretta in `/(^|,)banana(,|$)/`) · 2026-12-21 ✅ quotidiano
- **Forme usate:** crocette, `/^banana$/` su `banana,2`, `bananas,4`, `kiwi,banana` (2026-12-21)

### Test sull'output vuoto: un comando che fallisce stampa niente, e `-z` è vero
- **Fonte:** dotfiles sulla VM `lab-rocky`, 2026-12-18
- **Livello:** 1 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-21 ✅ quotidiano
- **Forme usate:** crocette, `[ -z "$(tmux list-clients 2>/dev/null)" ]` senza tmux (2026-12-21)

## Installazione e sistema

### Fidarsi della chiave pubblica che verifica una firma
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D2
- **Livello:** 0 · **Prossima:** 2026-12-24
- **Esiti:** 2026-12-06 ❌ lezione · 2026-12-17 ❌ quotidiano (prima «hai verificato con gnupg»; poi capito che l'attaccante sostituisce anche la chiave; spiegazione chiesta)
- **Forme usate:** aperta, ISO, `.sig` e `archlinux.asc` dallo stesso mirror e `Good signature` (2026-12-17)

### Cosa va preso da un canale fidato: la chiave, non la firma
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D3
- **Livello:** 1 · **Prossima:** 2027-01-11
- **Esiti:** 2026-12-06 ❌ lezione · 2026-12-17 ❌ quotidiano (detto due volte che va presa la firma, una volta «una chiave basata sulla mia e sulla sua»; spiegazione chiesta) · 2026-12-28 ✅ settimanale
- **Forme usate:** aperta, quale dei tre file prendere da un altro canale (2026-12-17); crocette, chiave per firmare e chiave per verificare, e da dove prenderla (2026-12-28)

### Verificare una firma con `gpg` (WKD, `--verify`)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D3
- **Livello:** 1 · **Prossima:** 2027-01-11
- **Esiti:** 2026-12-06 ❌ lezione · 2026-12-22 ◐ quotidiano (prima «firmata con la chiave pubblica»; con «pubblica vuol dire che ce l'hanno tutti» arrivato a privata per firmare e pubblica per verificare, poi alla chiave da non prendere dal mirror) · 2026-12-28 ✅ settimanale
- **Forme usate:** aperta, mirror ostile che sostituisce ISO e `.sig` (2026-12-22); crocette, chiave per firmare e chiave per verificare, e da dove prenderla (2026-12-28)

### A cosa serve la scadenza di una chiave (se perdo chiave e certificato di revoca)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D9
- **Livello:** 0 · **Prossima:** 2026-12-24
- **Esiti:** 2026-12-06 ❌ lezione («non so», poi arrivato a metà) · 2026-12-17 ◐ quotidiano (prima «è un problema»; con il caso peggiore: «valida per sempre», poi «tra due anni non potranno più spacciarsi per me»; non sapeva che la scadenza si sposta)
- **Forme usate:** aperta, perché la scadenza se tengo la chiave 10 anni (2026-12-17)

### Certificare una chiave: si firma quella dell'altro (autofirma, `--sign-key`, `--lsign-key`)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D10
- **Livello:** 0 · **Prossima:** 2026-12-25
- **Esiti:** 2026-12-06 ❌ lezione (firmata la propria chiave) · 2026-12-18 ❌ quotidiano («non ricordo», spiegazione chiesta)
- **Forme usate:** aperta, quale chiave firmare per certificare quella di Marco e `--sign-key` contro `--lsign-key` (2026-12-18)

### Scrivere un'immagine su un dispositivo dal Mac (`diskutil`, `unmountDisk`, `sudo dd`, `rdisk`, `bs`)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D12
- **Livello:** 0 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-06 ❌ lezione (formattare prima, `lsblk` sul Mac, `unmount`, `dd` senza `sudo`) · 2026-12-21 ◐ quotidiano (proposto di smontare dopo `dd`; trovati `rdisk` da solo, poi `unmountDisk` e `sudo` con gli indizi; proposto il percorso assoluto, non necessario)
- **Forme usate:** trovare l'errore, `diskutil unmount` + `dd` senza `sudo` su `/dev/disk4` (2026-12-21)

### Cosa controllare nel firmware prima di installare (ordine di avvio, Secure Boot, UEFI o CSM)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D14
- **Livello:** 0 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-06 ❌ lezione (modalità di avvio chiesta) · 2026-12-23 ◐ quotidiano (ordine di avvio e Secure Boot giusti; cosa verifica Secure Boot con due indizi sulla firma)
- **Forme usate:** aperta, chiavetta ignorata e poi errore di Secure Boot (2026-12-23)

### Portare la rete a un server senza Wi-Fi (cavo, powerline, tethering)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D21
- **Livello:** 0 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-06 ❌ lezione · 2026-12-23 ❌ quotidiano (cavo e limiti del tethering giusti; powerline non ricordato, risposta chiesta)
- **Forme usate:** aperta, server in uno stanzino a due stanze dal router (2026-12-23)

### Raggiungere una macchina dietro NAT senza rete in comune (VPN tipo Tailscale)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D25
- **Livello:** 1 · **Prossima:** 2027-01-05
- **Esiti:** 2026-12-06 ❌ lezione · 2026-12-22 ✅ quotidiano
- **Forme usate:** aperta, `ssh` verso `192.168.1.50` dall'ufficio e cosa risolve Tailscale (2026-12-22)

### Perché l'orologio va sincronizzato prima di installare (firme, scadenze, certificati)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D26
- **Livello:** 0 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-06 ❌ lezione · 2026-12-21 ❌ quotidiano («serve l'orario quando si richiede il pacchetto, non ricordo perché»; con l'indizio di certificati e chiavi, spiegazione chiesta) · 2026-12-28 ❌ settimanale (causa giusta al primo colpo, l'orologio indietro; creduto un confronto con l'orario del server, spiegazione chiesta: è con *Not Before* nel certificato)
- **Forme usate:** aperta, data ferma al 2019: cosa si rompe nell'installazione (2026-12-21); aperta, `certificate is not yet valid` da `curl` dopo uno snapshot di sei mesi fa (2026-12-28)

### Filesystem della partizione EFI (FAT, letto dal firmware)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D30
- **Livello:** 0 · **Prossima:** 2026-12-25
- **Esiti:** 2026-12-06 ❌ lezione («non so», poi arrivato) · 2026-12-18 ◐ quotidiano (prima «uno standard di Windows», poi «la legge GRUB»; con l'indizio su chi lancia `grubx64.efi` → «UEFI»)
- **Forme usate:** aperta, perché FAT32 e non ext4 per la ESP (2026-12-18)

### Pacchetti per un'installazione su hardware vero (firmware, microcode, fsck, bootloader UEFI)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D33
- **Livello:** 1 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-06 ❌ lezione · 2026-12-23 ✅ quotidiano (solo il firmware; microcode, `fsck` e bootloader non chiesti)
- **Forme usate:** aperta, `failed to load firmware` sul PC vero e non nella VM (2026-12-23)

### Perché configurare dentro il chroot e non dalla live (`chroot`, `arch-chroot`)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D35; [[laboratorio-installazione-arch]] D37
- **Livello:** 0 · **Prossima:** 2026-12-25
- **Esiti:** 2026-12-06 ❌ lezione (già trovato nella VM, non ricordato) · 2026-12-18 ◐ quotidiano («la radice deve essere `/mnt`»; con l'indizio su `passwd` → «modifica lo `shadow` della live, serve `/mnt/etc/shadow`»; non detto che la live è in RAM e si perde al riavvio)
- **Forme usate:** aperta, cosa va storto con `passwd` e `ln -sf … /etc/localtime` dalla live senza chroot (2026-12-18)

### Cosa configurare nel chroot e in che ordine
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D36
- **Livello:** 0 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-06 ❌ lezione · 2026-12-22 ◐ quotidiano (giusti il bootloader e gli utenti creati fuori dal chroot; la rete «non so», con l'indizio di Apache arrivato a `enable`)
- **Forme usate:** aperta, tre sintomi dopo il riavvio e cosa manca nel chroot (2026-12-22)

### Root senza password su una macchina senza schermo (`sudo` rotto, `su -`, modalità di emergenza)
- **Fonte:** [[laboratorio-installazione-arch-fisico]] D41
- **Livello:** 0 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-06 ❌ lezione · 2026-12-21 ❌ quotidiano («non ne ho idea»)
- **Forme usate:** aperta, `sudoers` rotto via SSH con root senza password (2026-12-21)

### `ss -tln`: i socket TCP in ascolto, visti dal kernel della macchina stessa
- **Fonte:** [[laboratorio-port-scanner]] P0 D1
- **Livello:** 0 · **Prossima:** 2026-12-22
- **Esiti:** 2026-12-09 ❌ lezione («non so cosa faccia `ss -tln`») · 2026-12-10 ❌ quotidiano (`l` letto come *local*) · 2026-12-15 ❌ esercizio track 1 step 5 («non so come si legge»: Recv-Q e Send-Q in `LISTEN`, `*:80` dual-stack)
- **Forme usate:** crocette, il significato di `-t`, `-l`, `-n` (2026-12-10)

### Port scanner e superficie d'attacco: perché un target con pochi servizi
- **Fonte:** [[laboratorio-port-scanner]] P0 D1
- **Livello:** 0 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-09 ❌ lezione («non so cosa sia uno scanner»; arrivato con indizi al confronto con `ss`) · 2026-12-16 ◐ quotidiano («bo»; con domande ridotte: `ss -tln`, una sola riga da confrontare, più programmi e più bug) · 2026-12-23 ◐ quotidiano (a distanza; proposta una zona del firewall per servizio; con CUPS da solo arrivato a fermare ciò che non serve)
- **Forme usate:** aperta, VM con solo `sshd` contro il Mac come bersaglio, porte aperte e superficie d'attacco (2026-12-16); aperta, quattro servizi su `0.0.0.0` (`sshd`, Apache, MariaDB, CUPS): cosa fare con ciascuno (2026-12-23)

### Indirizzo di ascolto: `0.0.0.0` tutti, `127.0.0.1` solo locale, `[::]` IPv6
- **Fonte:** [[laboratorio-port-scanner]] P2 D7, D8; [[laboratorio-port-scanner-basi-rete]] D5
- **Livello:** 0 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-09 ❌ lezione (previsto `sshd` solo su `192.168.77.4`; poi «nessuna riga visibile dalla Rocky», anche `0.0.0.0:22`) · 2026-12-10 ❌ quotidiano («non so leggere `ss`») · 2026-12-10 ◐ lezione (perché `sshd` ha due socket sulla 22: prima «deve poter ricevere input»; con `inet`/`inet6` di `lo` arrivato a uno per IPv4 e uno per IPv6) · 2026-12-10 ✅ lezione (D9: da fuori solo la 22, non `127.0.0.1:5432`) · 2026-12-14 ◐ quotidiano (detto «ascolta solo sul loopback»; `0.0.0.0` come «provare a stabilire la connessione con 0.0.0.0»; con `sshd` in `ss` arrivato a «da tutte») · 2026-12-23 ◐ quotidiano (proposto `0.0.0.1` per MariaDB; con `ip addr` arrivato a `127.0.0.1`)
- **Forme usate:** crocette, cosa vuol dire `0.0.0.0:22` (2026-12-10); aperta, `http.server --bind 127.0.0.1` raggiunto dalla Rocky, e con `0.0.0.0` (2026-12-14); aperta, quattro servizi su `0.0.0.0` (`sshd`, Apache, MariaDB, CUPS): cosa fare con ciascuno (2026-12-23)

### L'indirizzo IP appartiene all'interfaccia, non alla macchina; il loopback è un'interfaccia virtuale
- **Fonte:** [[laboratorio-port-scanner-basi-rete]] D1
- **Livello:** 1 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-10 ◐ lezione (IP «della macchina», loopback come cosa «che fa la scheda»; con l'esempio Wi-Fi più cavo arrivato a un indirizzo per scheda) · 2026-12-15 ✅ quotidiano
- **Forme usate:** crocette, Mac con Wi-Fi e cavo: quanti indirizzi e dove sta `127.0.0.1` (2026-12-15)

### Socket in ascolto: il programma chiede la porta al kernel (`socket`, `bind`, `listen`, `accept`)
- **Fonte:** [[laboratorio-port-scanner-basi-rete]] D4
- **Livello:** 1 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-10 ◐ lezione (prima: il kernel «deve sapere a che porta corrisponde ogni numero», confuso con `/etc/services`) · 2026-12-14 ✅ settimanale
- **Forme usate:** crocette, come il kernel sa a chi consegnare un `SYN` sulla 22 (2026-12-14)

### Sottorete: prefisso, maschera, rete (AND) e broadcast (bit host a 1)
- **Fonte:** [[14-aritmetica]] P1 D19
- **Livello:** 1 · **Prossima:** 2027-01-01
- **Esiti:** 2026-12-11 ❌ lezione (perché la rete di `192.168.10.37/22` è `192.168.8.0`: «non ho ancora studiato reti», lezione al volo) · 2026-12-14 ❌ quotidiano (rete di `172.16.5.200/23`: scelto `172.16.0.0`, giusta `172.16.4.0`) · 2026-12-14 ✅ quotidiano (maschera di `/20`) · 2026-12-14 ❌ quotidiano (broadcast con gli operatori sui bit: «non lo so, spiegami») · 2026-12-14 ◐ quotidiano (perché 254 host in un `/24`: «per natura»; arrivato al broadcast che raggiunge tutti, poi «il gateway» per l'indirizzo di rete, con la riga `via` arrivato al nome della rete) · 2026-12-18 ✅ quotidiano (maschera, rete, broadcast e host di `10.20.30.200/27`, tutti giusti)
- **Forme usate:** crocette, rete di `172.16.5.200/23` (2026-12-14); crocette, maschera di `/20` (2026-12-14); aperta, broadcast da rete e maschera con gli operatori sui bit (2026-12-14); aperta, i due indirizzi esclusi in un `/24` (2026-12-14); calcolo completo di `10.20.30.200/27` (2026-12-18)

### Socket e descrittore: l'oggetto nel kernel e il numero del processo (`socket:[ino]`)
- **Fonte:** [[laboratorio-port-scanner-basi-rete]] passo 3
- **Livello:** 0 · **Prossima:** 2026-12-18
- **Esiti:** 2026-12-11 ◐ quotidiano (prima «il socket è IP più porta»; poi «il numero li unisce», confondendo il descrittore 3 con l'inode 5630; con `ino:` arrivato a tabella del processo e inode)
- **Forme usate:** aperta, `/proc/PID/fd` con `socket:[5630]` e `ss -tlne` con `ino:5630` (2026-12-11)

### Due `nc`: *traditional* vuole `-l -p PORTA`, senza porta il kernel ne sceglie una effimera
- **Fonte:** [[laboratorio-port-scanner-basi-rete]] D6
- **Livello:** 1 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-10 ❌ lezione («non so» perché `nc -l 5300` ascoltava sulla 43147) · 2026-12-11 ✅ quotidiano · 2026-12-15 ❌ esercizio track 1 step 5 (`nc -p 80 127.0.0.1` per raggiungere la 80: `-p` è la porta sorgente, il `bind` fallisce; la destinazione va dopo l'host) · 2026-12-16 ✅ quotidiano
- **Forme usate:** crocette, perché `nc -l 5300` ascolta sulla 43147 (2026-12-11); crocette, errore di `bind` con `nc -p 80 127.0.0.1` (2026-12-16)

### La «feature apposita» di `nc`: `-z` con un intervallo di porte (netcat OpenBSD e tradizionale, su Debian); `ncat` 7.92 ha `-z` ma una porta sola
- **Fonte:** [[laboratorio-port-scanner]] P3
- **Livello:** 0 · **Prossima:** 2026-12-24
- **Esiti:** 2026-12-10 ❌ lezione (risposta chiesta) · 2026-12-17 ◐ quotidiano (prima `-k`; con «zero I/O» arrivato a `-z`; trovato `-z` anche in `ncat`; `nc -z -v debian 20-25` → `Invalid port number`, esce 2; «funziona su una Debian»)
- **Forme usate:** aperta con esperimento, quale opzione e su quale `nc` (2026-12-17)

### Uno script con `nc` che torna sempre: stdin da `/dev/null`, `timeout` (124), `-w` per la connessione
- **Fonte:** [[laboratorio-port-scanner]] P4
- **Livello:** 0 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-10 ❌ lezione (soluzione chiesta) · 2026-12-11 ❌ quotidiano (124 letto come «host inesistente») · 2026-12-11 ◐ quotidiano (aperta: detto cosa sono i tre pezzi, non cosa riparano; «all'infinito» per il `SYN` senza risposta, poi con il conto 127 s; «non so» sul servizio muto, arrivato con le due parti che non chiudono) · 2026-12-14 ❌ quotidiano (124 letto come «firewall che scarta il `SYN`»: lì scade prima `-w 2`, codice 1)
- **Forme usate:** crocette, cosa vuol dire il codice 124 di `timeout 3 nc -w 2` (2026-12-11); aperta, quale caso ripara ciascuno di `< /dev/null`, `-w 2`, `timeout 3` (2026-12-11); crocette, 124 con l'opzione «firewall che scarta» (2026-12-14)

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
- **Livello:** 0 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-11 ❌ quotidiano («non so») · 2026-12-14 ❌ domande sul port scanner (Debian con firewall DROP: risposto codice 2, «uso sbagliato»; è 3, nessuna porta ha risposto) · 2026-12-14 ◐ settimanale (detto «risponde il kernel»; arrivato a `RST` per la 23, firewall e ICMP per la 8080; «non so» sulla 9000, con l’indizio delle due scelte del firewall arrivato a «lo scarta in silenzio») · 2026-12-15 ◐ esercizio track 1 step 5 («Connessione rifiutata» e «Nessun instradamento» creduti errori di `curl` e di HTTP; con l'indizio «nessuna riga `>`» arrivato a `RST` del kernel e ICMP del firewall) · 2026-12-21 ❌ settimanale (`curl` verso Apache dietro firewalld senza `http`: scelto `Connection refused`, che è il `RST` del kernel quando nessuno ascolta) · 2026-12-28 ❌ settimanale (`Connection refused` attribuito al firewall senza il servizio `http`; è il `RST` del kernel quando nessuno ascolta)
- **Forme usate:** crocette, 8080 in ascolto sulla Rocky e «No route to host» dalla Debian (2026-12-11); aperta, chi risponde a 23 (`RST`), 8080 (*REJECT*, ICMP) e 9000 (*DROP*) (2026-12-14); crocette, codice del port scanner con la Debian dietro DROP (2026-12-14); crocette, `curl` verso Apache con firewalld senza `http` (2026-12-21); crocette, dalla risposta `Connection refused` alla causa (2026-12-28)

### `ping` usa ICMP: dice che il kernel risponde, non quali porte sono aperte
- **Fonte:** [[laboratorio-port-scanner]] P1 D6
- **Livello:** 1 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-10 ❌ quotidiano («non so niente di reti») · 2026-12-10 ✅ lezione ([[laboratorio-port-scanner-basi-rete]] D8: ping riuscito, la 23 resta da provare) · 2026-12-14 ✅ settimanale
- **Forme usate:** crocette, cosa sai dopo un ping riuscito (2026-12-10); crocette, cosa si sa di sicuro se `ping` risponde (2026-12-14)

### Somma di controllo: integrità sì, autenticità solo con la firma
- **Fonte:** [[laboratorio-port-scanner]] P0
- **Livello:** 2 · **Prossima:** 2027-01-13
- **Esiti:** 2026-12-10 ✅ quotidiano · 2026-12-14 ✅ settimanale
- **Forme usate:** crocette, `SHA512SUMS` dallo stesso server (2026-12-10); crocette, ISO e `SHA512SUMS` dallo stesso server (2026-12-14)

### Cosa eredita un clone di VirtualBox (disco, chiavi, nome host) e cosa no (il MAC)
- **Fonte:** [[laboratorio-port-scanner]] P0
- **Livello:** 1 · **Prossima:** 2026-12-24
- **Esiti:** 2026-12-10 ✅ quotidiano
- **Forme usate:** crocette, cosa è diverso dopo `clonevm` (2026-12-10)

### VirtualBox in NAT: una rete privata per ogni VM, per questo `10.0.2.15` su tutte
- **Fonte:** [[laboratorio-port-scanner]] P2
- **Livello:** 0 · **Prossima:** 2027-01-05
- **Esiti:** 2026-12-14 ❌ settimanale («reti compartimentate», poi «due schede diverse»; risposta chiesta) · 2026-12-29 ◐ quotidiano (giusto l'isolamento e la rete NAT; previsti pacchetti persi per il ping al proprio indirizzo, corretto con il confronto con `127.0.0.1`)
- **Forme usate:** aperta, come Rocky e Debian in NAT hanno lo stesso `10.0.2.15` senza conflitto (2026-12-14); previsione, `ping 10.0.2.15` da Rocky con Debian allo stesso indirizzo (2026-12-29)

### LVM e XFS: lo spazio libero nel VG serve a far crescere, perché XFS non si riduce
- **Fonte:** track 1 step 5 (`esercizi/track-1/5`)
- **Livello:** 0 · **Prossima:** 2026-12-22
- **Esiti:** 2026-12-15 ❌ quotidiano (non ricordato)
- **Forme usate:** crocette, perché 1,4 GiB liberi nel VG della Rocky (2026-12-15)

### `wipefs` cancella le firme, non i dati: una partizione allo stesso punto ritrova il vecchio filesystem
- **Fonte:** track 1 step 5 (`esercizi/track-1/5`)
- **Livello:** 1 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-15 ✅ quotidiano
- **Forme usate:** crocette, vecchio `xfs` su `sda1` dopo `wipefs` (2026-12-15)

### UEFI: le voci di avvio nella NVRAM vengono prima dell'ordine di VirtualBox
- **Fonte:** track 1 step 5 (`esercizi/track-1/5`)
- **Livello:** 1 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-15 ✅ quotidiano
- **Forme usate:** crocette, il DVD primo nell'ordine ma parte il vecchio sistema (2026-12-15)

### Prenotazione DHCP legata al MAC (`dhcpserver modify --fixed-address`)
- **Fonte:** track 1 step 5 (`esercizi/track-1/5`)
- **Livello:** 1 · **Prossima:** 2027-01-11
- **Esiti:** 2026-12-15 ❌ quotidiano (scelto il nome host) · 2026-12-21 ❌ quotidiano (detto «settato su statico»; a cosa è legata: «non so», spiegazione chiesta) · 2026-12-28 ✅ quotidiano
- **Forme usate:** crocette, a cosa è legata la prenotazione di `.4` (2026-12-15); aperta, perché `.7` dopo la reinstallazione e come tornare a `.4` (2026-12-21); confronto, reinstallazione con la stessa scheda e scheda sostituita (2026-12-28)

### DHCP: il server riconosce il client dal client identifier (DUID), che sta sul disco
- **Fonte:** quotidiano 2026-12-21, track 1 step 5
- **Livello:** 0 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-21 ❌ quotidiano (detto «indirizzo diverso a ogni riavvio», poi «è cambiato il MAC», poi «lo genera il kernel?»; spiegazione chiesta)
- **Forme usate:** aperta, `.4` diventato `.7` con la stessa scheda (2026-12-21)

### `Destination Host Unreachable`: lo dice il kernel di chi manda, quando nessuno risponde all'ARP
- **Fonte:** track 1 step 5 (`esercizi/track-1/5`)
- **Livello:** 0 · **Prossima:** 2026-12-22
- **Esiti:** 2026-12-15 ❌ quotidiano (scelto il router `10.0.2.2`)
- **Forme usate:** crocette, `ping` dalla Rocky verso la Debian spenta (2026-12-15)

### MBR: quattro voci, la partizione estesa contiene le logiche, numerate da 5
- **Fonte:** track 1 step 5 (`esercizi/track-1/5`)
- **Livello:** 0 · **Prossima:** 2026-12-22
- **Esiti:** 2026-12-15 ◐ quotidiano (prima «l'estesa serve per partizioni più grandi» e «numeri assegnati a caso dal kernel»; arrivato con i 64 byte della tabella)
- **Forme usate:** aperta, perché la swap della Debian è `sda5` e a cosa serve l'estesa (2026-12-15)

### systemd: `start` agisce adesso (`Active:`), `enable` all'avvio (`Loaded:`)
- **Fonte:** track 1 step 5 (`esercizi/track-1/5`)
- **Livello:** 2 · **Prossima:** 2027-01-20
- **Esiti:** 2026-12-15 ❌ esercizio track 1 step 5 (solo `start`; poi `loaded` letto come «parte all'avvio»: vuol dire unit file letto, l'avvio è `enabled`/`disabled`); 2026-12-15 ◐ Docker con Colima (dopo `port install` rilanciato `docker version` senza `colima start`: installato non vuol dire avviato; poi da solo «va fatto partire all'avvio», scelto a mano per le risorse) · 2026-12-16 ✅ quotidiano · 2026-12-21 ✅ settimanale
- **Forme usate:** crocette, `start` senza `enable`: Apache dopo il riavvio (2026-12-16); crocette, leggere `Loaded: … disabled` e `Active: active` (2026-12-21)

### Vagrant: box, Vagrantfile, `.vagrant/` fuori da git, inoltro ssh con `id: "ssh"`
- **Fonte:** track 1 step 5 (`esercizi/track-1/5`)
- **Livello:** 1 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-15 ◐ esercizio track 1 step 5 (`vagrant init --minimal` senza il nome della box: sarebbe uscito `config.vm.box = "base"`; giusti `.vagrant/` nel `.gitignore` per la `private_key`, `halt` contro `destroy`, `reload` per applicare la rete) · 2026-12-22 ❌ quotidiano («non ricordo»; dopo un indizio rimandato su mia richiesta, da rivedere in settimana) · 2026-12-28 ❌ settimanale (rimandato di nuovo su mia richiesta, senza risposta) · 2026-12-29 ❌ lezione (giusti il collega che clona e `.vagrant/` cancellata; previsto che `vagrant up` funzionasse senza `Vagrantfile`) · 2026-12-30 ✅ quotidiano · 2026-12-30 ◐ quotidiano (giusto l'`id` inutile altrove; la chiave privata solo con un indizio; detto *provisioner* per *provider*)
- **Forme usate:** aperta, `vagrant up` di un collega dal repo clonato, senza `.vagrant/` (2026-12-22); aperta, repo con `.vagrant/` e senza `Vagrantfile`, non risposta (2026-12-28); previsione, i due casi e dove sta il disco della VM (2026-12-29); crocette, cartella del progetto cancellata con la VM accesa (2026-12-30); aperta, `.vagrant/` pubblicata nel repo: perché è inutile e perché è un rischio (2026-12-30)

### `MemTotal` è meno della RAM installata: il kernel riserva una parte per sé
- **Fonte:** [[lezione-vagrant|Lezione Vagrant]] passo 2
- **Livello:** 0 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-30 ◐ lezione (957 su 1024 creduto una differenza fra unità decimali e binarie; con un indizio arrivato al kernel in RAM)
- **Forme usate:** aperta, perché `free -m` dà 957 con `vb.memory = 1024` (2026-12-30)

### Vagrant: una modifica al `Vagrantfile` si applica con `reload` (`halt` più `up`), non con un riavvio da dentro
- **Fonte:** [[lezione-vagrant|Lezione Vagrant]] passo 2
- **Livello:** 0 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-30 ◐ lezione («non saprei», proposto `VBoxManage modifyvm`; con l'indizio di *pre-boot* arrivato al riavvio, poi a `reload`; giusti `sudo reboot` che non basta e il file che resta)
- **Forme usate:** aperta, `vb.memory` a 1536 con la macchina accesa (2026-12-30); aperta, `sudo reboot` dentro la VM (2026-12-30)

### Vagrant: il provisioning (chi lo esegue, in quale cartella, quando riparte)
- **Fonte:** [[lezione-vagrant|Lezione Vagrant]] passo 3
- **Livello:** 0 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-30 ◐ lezione (giusti VM e `root`; creduto che lo script nuovo dipendesse dalla macchina accesa o da `reload`; con il messaggio *already provisioned* arrivato al passo saltato, chiamato però idempotenza) · 2026-12-30 ◐ lezione (cartella prevista `/` o `/vagrant`, e con `sudo` un utente diverso da root; con la home di ssh arrivato a `/home/vagrant`)
- **Forme usate:** aperta, dove gira `provision.sh` e con quale utente (2026-12-30); aperta, `vagrant up` con uno script nuovo su una macchina già creata (2026-12-30); previsione, `whoami` e `$PWD` nello script (2026-12-30)

### Script idempotente: controllare lo stato prima di scrivere (`>>`, `>`, `grep` in una condizione)
- **Fonte:** [[lezione-vagrant|Lezione Vagrant]] passo 4
- **Livello:** 0 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-30 ✅ lezione (due righe con `>>`; `>` cancella il testo della box) · 2026-12-30 ❌ lezione (`[[ $(grep -F …; echo $?) == 0 ]]` mai vera; poi `-c` con `== 1`, al contrario; poi `!= 1`, che con due righe ne aggiunge altre; sospesa)
- **Forme usate:** previsione, secondo `vagrant provision` con `>>` (2026-12-30); scrittura, aggiungere una riga a `/etc/motd` solo se manca (2026-12-30)

### Docker sul Mac: i container usano il kernel Linux, Colima crea una VM con `dockerd`
- **Fonte:** track 1 step 5 (`esercizi/track-1/5`)
- **Livello:** 1 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-16 ✅ quotidiano
- **Forme usate:** aperta, perché `docker version` mostra solo il client e cosa fa Colima (2026-12-16)

### firewalld: zone, servizi, runtime e permanent (`--permanent` più `--reload`)
- **Fonte:** track 1 step 5 (`esercizi/track-1/5`)
- **Livello:** 1 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-15 ❌ esercizio track 1 step 5 («non ho idea di come funziona un firewall»; proposto `--new-zone`; poi comando giusto e previsto da solo che senza `--reload` non vale subito) · 2026-12-16 ✅ quotidiano
- **Forme usate:** crocette, `--add-service=http` senza `--permanent` e riavvio (2026-12-16)

### `/etc/login.defs`: default copiati da `useradd` in `/etc/shadow` alla creazione, non a ogni login
- **Fonte:** track 1 step 6 (`esercizi/track-1/6`)
- **Livello:** 1 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-15 ◐ esercizio track 1 step 6 (giusto che `remoto`, già esistente, non riceve le scadenze; letti `PASS_MIN_DAYS` e `PASS_MAX_DAYS` come un intervallo da scegliere alla creazione; proposto `PASS_ALWAYS_WARN` per il preavviso, che non è supportato ed è un sì/no; poi `PASS_MAX_DAYS 90` e `PASS_WARN_AGE 5`) · 2026-12-16 ✅ quotidiano
- **Forme usate:** crocette, `PASS_MAX_DAYS 90` e l'utente `remoto` già esistente (2026-12-16)

### `useradd -p` vuole l'hash (`$id$sale$hash`), non la password in chiaro; i campi di `/etc/shadow`
- **Fonte:** track 1 step 6 (`esercizi/track-1/6`)
- **Livello:** 1 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-15 ◐ esercizio track 1 step 6 (piano senza password, scoperto con «con quale password entra?»; letto *encrypted* nel man e previsto da solo che in chiaro non si entra; `openssl-passwd` come comando invece di `openssl passwd`, risolto dalla SYNOPSIS; `-5` SHA-256 invece di `-6`; verifica proposta in `/etc/passwd`, poi trovati da solo 90 e 5 nei campi 5 e 6 di `shadow`; ssh sulla 2230 di Vagrant invece della 2225) · 2026-12-16 ✅ quotidiano
- **Forme usate:** crocette, `useradd -p 1234` e login con `1234` (2026-12-16)

### Scadenza della password (si ripete, campo 5) contro scadenza dell'account (data assoluta, campo 8)
- **Fonte:** track 1 step 6 (`esercizi/track-1/6`)
- **Livello:** 0 · **Prossima:** 2026-12-22
- **Esiti:** 2026-12-15 ◐ esercizio track 1 step 6 (previsto da solo che il default non arriva agli utenti esistenti e proposto `usermod`; voleva un account che «scade ogni 90 giorni»: la data di `-e` non si ripete e chiude l'account finché root non la sposta)
- **Forme usate:** —

### Una coppia di chiavi ssh identifica la persona, non l'utente del server: la stessa pubblica in più `authorized_keys`
- **Fonte:** track 1 step 6 (`esercizi/track-1/6`)
- **Livello:** 0 · **Prossima:** 2026-12-22
- **Esiti:** 2026-12-15 ◐ esercizio track 1 step 6 (giusti coppia sul Mac, pubblica sulla Rocky, `authorized_keys`, `ssh-copy-id -i`; chiesto se rifare `ssh-keygen` per ogni utente)
- **Forme usate:** —
### umask: `modo & ~umask` in bit, `touch` chiede 0666 e non dà mai la `x`; `touch` su un file esistente cambia solo le date
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`)
- **Livello:** 0 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-16 ◐ quotidiano (previsto 665 alla creazione, poi 765 dopo `chmod u+x`; spiegato il calcolo in bit, arrivato a 644 e 744; in lettere prima `-rwxrw-rw-`, poi `r--` per gruppo e altri; secondo `touch` giusto) · 2026-12-21 ❌ settimanale (umask `0027`: scelto `-rwxr-x---`, cioè 0777 meno la umask; `touch` chiede 0666, giusto `-rw-r-----`) · 2026-12-28 ❌ settimanale (umask `0027`: scelto `rwxr-x---` anche per il file; rispiegazione chiesta)
- **Forme usate:** previsione, `umask 0022; touch f; chmod u+x f; touch f; ls -l f | cut -c1-10` (2026-12-16); crocette, umask `0027` e `touch` (2026-12-21); crocette, umask `0027` con `mkdir` e `touch` insieme (2026-12-28)

### `chgrp` senza root: il proprietario può dare il file solo a un gruppo di cui fa parte
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`)
- **Livello:** 0 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-15 ◐ esercizio track 1 step 7 (previsto `chgrp foobar foo.log` senza `sudo`, `Operation not permitted`; con `id` ha capito: `remoto` non è in `foobar`) · 2026-12-21 ❌ settimanale («non lo so», poi con l'indizio di `id` spiegazione chiesta; spiegati la regola, `usermod -aG` e il nuovo login) · 2026-12-28 ◐ settimanale (prima «serve root», poi «il file è mio o del mio gruppo»; con `id` arrivato all'appartenenza al gruppo; gruppi della shell creduti variabili d'ambiente, poi «fissati all'avvio della shell»)
- **Forme usate:** aperta, perché `Operation not permitted` su un file proprio e come farlo funzionare (2026-12-21); aperta, `chgrp` che fallisce prima e dopo `usermod -aG` nello stesso terminale (2026-12-28)
### `ls -l` su un collegamento simbolico mostra il collegamento (`l`), con la `/` finale lo segue; `/bin` è un collegamento a `usr/bin` (usrmerge)
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 1 di `shell_linux.pdf`
- **Livello:** 0 · **Prossima:** 2026-12-28
- **Esiti:** 2026-12-15 ❌ esercizio track 1 step 7 (`ls -l /bin | grep ^c` sbagliato due volte) · 2026-12-21 ◐ settimanale (detto «file testuali» e «esce con un errore»; «non ricordo» e «bo» su usrmerge; arrivato con l'esperimento `ls -l /bin` contro `ls -l /bin/`)
- **Forme usate:** previsione, `ls -l /bin | grep ^c; echo $?` (2026-12-21)

### L'ordine alfabetico di `ls` e `sort` dipende dal locale (`LC_COLLATE`): in `C` le maiuscole vengono prima
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 2 di `shell_linux.pdf`
- **Livello:** 0 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-15 ◐ esercizio track 1 step 7 (previsto che `LC_ALL=C ls /etc | head -7` desse la stessa lista; dall'output ha visto le maiuscole in testa) · 2026-12-21 ❌ settimanale (scelto `a b A B`, minuscole prima; in `C` l'ordine è quello dei codici ASCII, `A B a b`) · 2026-12-28 ◐ settimanale (prima solo «usa il linguaggio C», senza l'ordine; con l'indizio sui codici dei caratteri ordine e motivo giusti)
- **Forme usate:** crocette, `printf 'b\nB\na\nA\n' | LC_ALL=C sort` (2026-12-21); previsione, `LC_ALL=C ls` con `appunti`, `README`, `9`, `Zeta`, `10` (2026-12-28)
### `relatime`: l'`atime` si aggiorna solo se è più vecchio di `mtime`/`ctime` o di 24 ore
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 4 di `shell_linux.pdf`
- **Livello:** 0 · **Prossima:** 2026-12-23
- **Esiti:** 2026-12-15 ❌ esercizio track 1 step 7 (previsto che `cat /usr/bin/less` portasse `less` in cima a `ls -u`; visto `relatime` in `findmnt /`, risposta chiesta) · 2026-12-16 ◐ quotidiano (regola giusta al primo colpo; il perché del default con due domande ridotte: aggiornare l'inode, ogni lettura diventa una scrittura)
- **Forme usate:** aperta, perché `less` non va in cima a `ls -u` e perché `relatime` è il default (2026-12-16)
### Le date di un file: `atime`, `mtime`, `ctime` (cambio dell'inode), `btime`; `utime` è una system call
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 4 di `shell_linux.pdf`
- **Livello:** 0 · **Prossima:** 2026-12-22
- **Esiti:** 2026-12-15 ◐ esercizio track 1 step 7 (elencato `utime` tra le date; con `stat` l'ha escluso; `ctime` giusto)
- **Forme usate:** —
### Date in secondi dall'epoch UTC: `touch -t` intende l'ora locale, il fuso va detto (`-d '… UTC'`); il `ctime` non si imposta
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 2 di `15-soluzioni.pdf`
- **Livello:** 0 · **Prossima:** 2026-12-24
- **Esiti:** 2026-12-16 ◐ esercizio track 1 step 7 (`touch -t 197001010000` sembrava giusto con `ls -l`; con `stat -c %X` visto `-3600`, arrivato al fuso da solo; `ctime` all'ora attuale previsto giusto) · 2026-12-17 ❌ quotidiano (scelto «`%X` conta dalla mezzanotte locale»; `%X` sono secondi dall'epoch UTC, è `-t` a leggere l'ora locale)
- **Forme usate:** crocette, `-3600` da `touch -t 197001010000` (2026-12-17)
### `rm` chiede conferma solo per un file non scrivibile (con stdin su terminale); `-f` la toglie e tace sui file assenti
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 4 di `15-soluzioni.pdf`
- **Livello:** 1 · **Prossima:** 2026-12-31
- **Esiti:** 2026-12-16 ◐ esercizio track 1 step 7 (`rm -f` giusto; alla domanda su quando `rm` chiede conferma ha risposto `sudo rm -f`; con `man rm` arrivato al file senza permesso di scrittura) · 2026-12-17 ✅ quotidiano
- **Forme usate:** crocette, quando `rm` chiede conferma (2026-12-17)
### `cp -a` = `-dR --preserve=all`: `-d` copia il link simbolico invece di seguirlo (*no dereference*)
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 5 di `15-soluzioni.pdf`
- **Livello:** 1 · **Prossima:** 2026-12-31
- **Esiti:** 2026-12-16 ◐ esercizio track 1 step 7 (detto che `-a` «non permette link simbolici», due volte; con la previsione su `cp lnk c1` e `cp -d lnk c2` arrivato a «copia il link stesso»; `--preserve` senza argomento confuso con `all`, poi trovati `context,links,xattr`) · 2026-12-17 ✅ quotidiano
- **Forme usate:** crocette, `cp lnk` contro `cp -d lnk` (2026-12-17)
### `strace [opzioni] comando [argomenti]`: il programma da tracciare va nello stesso comando, dopo `strace`
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 6 di `15-soluzioni.pdf`
- **Livello:** 0 · **Prossima:** 2026-12-17
- **Esiti:** 2026-12-16 ◐ esercizio track 1 step 7 (scritto `mkfs.ext4 disco.img; strace`; con la SYNOPSIS di `man strace` e il `command [args]` indicato arrivato a `strace -o mkfs.trace mkfs.ext4 disco.img`)
- **Forme usate:** —
### Un processo termina con la system call `exit_group` (tutti i thread), che non ritorna (`= ?`)
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 6 di `15-soluzioni.pdf`
- **Livello:** 0 · **Prossima:** 2026-12-17
- **Esiti:** 2026-12-16 ◐ esercizio track 1 step 7 («non lo so» sull'ultima chiamata di `mkfs`; dal codice di uscita `$?` arrivato a `exit`; il nome vero `exit_group` visto nell'output di `tac`)
- **Forme usate:** —
### `ls -l` comincia con la riga `total`: `head -n` conta righe, non file
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 7 di `15-soluzioni.pdf`
- **Livello:** 0 · **Prossima:** 2026-12-17
- **Esiti:** 2026-12-16 ◐ esercizio track 1 step 7 (`ls -ltc | head -5`, previsti 5 file; lanciato, contati 4 e riconosciuta da solo la riga `total`)
- **Forme usate:** —
### `sort -t SEP -k N -n` ordina le righe intere per un campo; a chiave uguale confronta la riga intera (`-s` per tenere l'ordine)
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 10 di `15-soluzioni.pdf`
- **Livello:** 1 · **Prossima:** 2026-12-31
- **Esiti:** 2026-12-16 ◐ esercizio track 1 step 7 (prima `cut -f4` passato a `sort -n`, che perde le righe; con l'indizio su `-t`/`-k` arrivato a `sort -t: -k4 -n`; previsto `root` in cima, era terzo, e spiegato da solo il confronto sulla riga intera) · 2026-12-17 ✅ quotidiano
- **Forme usate:** previsione, `printf 'b:1\na:1\nc:0\n' | sort -t: -k2 -n` (2026-12-17)
### `find / -name "*.log"`: il percorso di partenza va scritto, il pattern va tra virgolette (altrimenti lo espande la shell)
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 11 di `15-soluzioni.pdf`
- **Livello:** 0 · **Prossima:** 2026-12-17
- **Esiti:** 2026-12-16 ◐ esercizio track 1 step 7 (scritto `find -name *.log`; con le domande trovati da solo `/` e le virgolette, e previsto giusto che `find` riceve `a.log b.log`)
- **Forme usate:** —
### L'«oppure» di `find` è `-o`, con le condizioni raggruppate da `\( … \)`; `|` e `$( )` sono della shell
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 12 di `15-soluzioni.pdf`
- **Livello:** 0 · **Prossima:** 2026-12-24
- **Esiti:** 2026-12-16 ❌ esercizio track 1 step 7 (`-iname` e `?` = un carattere giusti; per l'oppure scritto `| -iname …` e `"*.$(htm|html)"`; risposta chiesta); 2026-12-16 ❌ esercizio 15 (scritto `-name \("*.trace" | "*.strace" \) --delete`, `|` di nuovo al posto di `-o`, parentesi attaccate, un solo `-name`; risposta chiesta) · 2026-12-17 ◐ quotidiano (parentesi giuste; «non ho idea» su quali file cancella; con `find . -name '*.txt' -delete` trovato il `-a` implicito, poi «solo i `.tmp`»)
- **Forme usate:** aperta, cosa cancella `find /var/tmp -name '*.log' -o -name '*.tmp' -delete` (2026-12-17)
### `find -size N` vuol dire «uguale», arrotondando per eccesso all'unità: `+N` più di, `-1M` solo file vuoti
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 13 di `15-soluzioni.pdf`
- **Livello:** 0 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-16 ◐ esercizio track 1 step 7 (scritto `-size 1M`, previsto che trovasse il file da 5 MB; visto l'output atteso, ricavato `+` e l'arrotondamento di 1,5 MiB a 2) · 2026-12-17 ❌ quotidiano (scelto «da 1 MiB in su»: è `+1M`; `1M` è uguale dopo l'arrotondamento, da 1 byte a 1 MiB) · 2026-12-21 ❌ settimanale (`-size -1M`: scelto «i file sotto 1 MiB»; arrotondati per eccesso valgono almeno 1, e meno di 1 è solo 0: il file vuoto) · 2026-12-28 ❌ settimanale (scelto `-1024k` per i file sotto 1 MiB: perde quelli fra 1023 KiB e 1 MiB; non sapeva che 1048576 byte sono 1 MiB)
- **Forme usate:** crocette, cosa trova `-size 1M` (2026-12-17); crocette, cosa trova `-size -1M` (2026-12-21); crocette, quale comando trova tutti e soli i file sotto 1 MiB (2026-12-28)
### Nome di file che comincia con `-`: `rm -- -ltc` o `rm ./-ltc` (le virgolette non bastano, le toglie la shell)
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 7 di `15-soluzioni.pdf`
- **Livello:** 1 · **Prossima:** 2026-12-31
- **Esiti:** 2026-12-17 ✅ quotidiano
- **Forme usate:** crocette, cancellare il file `-ltc` (2026-12-17)
### `stat`: `Device` è il file system che contiene il file, `Device type` (major,minor) il dispositivo che il file rappresenta
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 1 di `15-soluzioni.pdf`
- **Livello:** 0 · **Prossima:** 2026-12-24
- **Esiti:** 2026-12-17 ❌ quotidiano («non ricordo», spiegazione chiesta)
- **Forme usate:** aperta, `Device` contro `Device type` in `stat /dev/sda` (2026-12-17)
### `<` vuole il nome di un file, `<<<` (here-string) il testo; un argomento è un nome, non un contenuto
- **Fonte:** track 1 step 7 (`esercizi/track-1/7`), esercizio 5 di `shell_linux.pdf`
- **Livello:** 0 · **Prossima:** 2026-12-22
- **Esiti:** 2026-12-15 ◐ esercizio track 1 step 7 (`head -7 "$a"`, poi `head -7 < "$a"` con `a=$(ls /etc)`; con la previsione su `printf 'uno\ndue\n'` è arrivato a `<<<`)
- **Forme usate:** —

### Dopo un `cd` assoluto, i nomi relativi si cercano nella cartella corrente
- **Fonte:** track 1 step 8 (`esercizi/track-1/8`), `cleanup`
- **Livello:** 0 · **Prossima:** 2026-12-24
- **Esiti:** 2026-12-17 ◐ esercizio track 1 step 8 (`cd /var/log; cat /dev/null > messages`: detto che `messages` finisce in `/`; con `pwd` arrivato a `/var/log/messages`)
- **Forme usate:** —

### Leggere e scrivere sono permessi diversi: `wtmp` (`-rw-rw-r-- root utmp`) lo legge chiunque, `messages` (`-rw-------`) solo root
- **Fonte:** track 1 step 8 (`esercizi/track-1/8`), `cleanup`
- **Livello:** 1 · **Prossima:** 2027-01-01
- **Esiti:** 2026-12-17 ◐ esercizio track 1 step 8 (detto «entrambi accessibili solo da root»; con `ls -l` arrivato a `last` senza `sudo`) · 2026-12-18 ✅ quotidiano
- **Forme usate:** crocette, `last` da utente con `wtmp` a `-rw-rw-r-- root utmp` (2026-12-18)

### Svuotare un file: basta `> file` (o `: > file`); `echo "" > file` lascia il newline
- **Fonte:** track 1 step 8 (`esercizi/track-1/8`), `cleanup`
- **Livello:** 0 · **Prossima:** 2026-12-25
- **Esiti:** 2026-12-17 ◐ esercizio track 1 step 8 (proposto `echo "" > file`; con la previsione dei byte visto il `\n`, poi `> file` da solo) · 2026-12-18 ◐ quotidiano (detto subito il newline di `echo ""`; come funziona `> file` senza comando solo dopo l'indizio, con «lo stdin però è vuoto»: lo stdin non c'entra, nessuno scrive)
- **Forme usate:** aperta, perché `> messages` funziona senza comando e cosa cambia da `echo "" > messages` (2026-12-18)

### La variabile del `for` non sparisce a fine ciclo: resta l'ultimo valore (in bash niente visibilità di blocco)
- **Fonte:** track 1 step 8 (`esercizi/track-1/8`), `naked-variables`
- **Livello:** 1 · **Prossima:** 2027-01-01
- **Esiti:** 2026-12-17 ◐ esercizio track 1 step 8 (previsto che dopo `for a in 7 8 9 11` `a` tornasse a 21, «vale solo dentro il for»; con `x=prima; for x in 1 2 3; do :; done; echo "$x"` arrivato all'ultimo valore) · 2026-12-18 ✅ quotidiano
- **Forme usate:** crocette, `a=21; for a in 7 9 11; do :; done; echo "$a"` (2026-12-18)

### `$0` è il nome dello script come l'hai scritto (`bash s.sh` → `s.sh`, `./s.sh` → `./s.sh`)
- **Fonte:** track 1 step 8 (`esercizi/track-1/8`), `positional-parameters`
- **Livello:** 1 · **Prossima:** 2027-01-01
- **Esiti:** 2026-12-18 ✅ quotidiano
- **Forme usate:** crocette, `echo "$0"` lanciato con `bash s.sh` (2026-12-18)

### `$10` è `$1` seguito da `0`: dal decimo parametro servono le graffe (`${10}`)
- **Fonte:** track 1 step 8 (`esercizi/track-1/8`), `positional-parameters`
- **Livello:** 1 · **Prossima:** 2027-01-01
- **Esiti:** 2026-12-18 ✅ quotidiano
- **Forme usate:** crocette, `echo "$10"` con `a … j` (2026-12-18)

### Root è l'UID 0, non il nome: il kernel controlla il numero (`$UID`, `$EUID`)
- **Fonte:** track 1 step 8 (`esercizi/track-1/8`)
- **Livello:** 1 · **Prossima:** 2027-01-05
- **Esiti:** 2026-12-18 ❌ esercizio track 1 step 8 (detto «l'UID è univoco ed è un numero, il nome una stringa»; l'UID non è univoco, `toor` con UID 0 è root, e conta che è il numero controllato dal kernel; spiegato) · 2026-12-22 ✅ quotidiano
- **Forme usate:** aperta, `[ "$USER" = root ]` contro `[ "$UID" -eq 0 ]` (2026-12-22)

### `kill` manda un segnale al PID indicato; `trap` ne cambia l'azione nel destinatario
- **Fonte:** track 1 step 8 (`esercizi/track-1/8`)
- **Livello:** 0 · **Prossima:** 2026-12-21
- **Esiti:** 2026-12-18 ◐ esercizio track 1 step 8 (`trap` chiesto, spiegato; giusto che `USR1` viene sostituito da `exit`, ma creduto che `exit` ricevesse il PID; detto «`kill` deve uccidere»; con «cosa non sa `kill` da solo?» arrivato al destinatario)
- **Forme usate:** —

### Trappola su `EXIT` e `wait`: niente processi in background lasciati vivi (orfani) dopo lo script
- **Fonte:** track 1 step 8 (`esercizi/track-1/8`)
- **Livello:** 0 · **Prossima:** alla ripresa delle lezioni bash
- **Esiti:** 2026-12-18 ◐ esercizio track 1 step 8 (senza la trappola e con Ctrl+C detto «viene scritto l'echo», che era nella trappola tolta; con «arriva al `kill` finale?» arrivato a «la barra resta aperta»; `wait` prima riformulato come domanda, poi con l'indizio dello `sleep` detto che la barra è ancora attiva) · 2026-12-22 ❌ quotidiano («non lo so») · 2026-12-29 ❌ quotidiano («non ricordo più»; rimandato su mia richiesta a quando riprendo le lezioni bash)
- **Forme usate:** crocette, ciclo in background e `exit 0` senza `trap` (2026-12-22); previsione, `sleep 300 &` con e senza `trap … EXIT` (non risposta) (2026-12-29)

### Array senza `declare -A`: l'indice è aritmetico, una parola vale 0 e i valori si sovrascrivono
- **Fonte:** track 1 step 8 (`esercizi/track-1/8`)
- **Livello:** 0 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-18 ◐ esercizio track 1 step 8 (giusto chiave-valore come un dizionario; senza `declare -A` previsto «lo considera array normale»; con l'indizio di `$(( Charles ))` detto 0, poi «non stampa nessuno»; con `x=…` assegnata tre volte arrivato a «stampa l'ultimo») · 2026-12-22 ❌ quotidiano (scelto `3 2`, come un array associativo) · 2026-12-28 ◐ settimanale (notata la mancanza di `declare -A`, previsto comunque `Roma`; con l'indizio sul tipo degli indici arrivato a `Parigi`)
- **Forme usate:** crocette, `a[mele]=3; a[pere]=5` e poi valore e numero di elementi (2026-12-22); previsione, `capitale[italia]` e `capitale[francia]`, con un comando inesistente a metà script (2026-12-28)

### Glob e regex: in regex `*` ripete il pezzo prima, zero o più volte
- **Fonte:** [[regex|Espressioni regolari]]; track extra 7
- **Livello:** 0 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-22 ❌ quotidiano (scelto `ab`, `abbb`, `abc`, come il glob `ab*`)
- **Forme usate:** crocette, `grep -E '^ab*$'` su `a`, `ab`, `abbb`, `abc` (2026-12-22)

### BRE ed ERE: `+` è letterale in `grep` senza `-E`
- **Fonte:** [[regex|Espressioni regolari]]; track extra 7
- **Livello:** 1 · **Prossima:** 2027-01-05
- **Esiti:** 2026-12-22 ✅ quotidiano
- **Forme usate:** crocette, `grep 'go+'` su `go`, `goo`, `go+` (2026-12-22)

### `$?` è il codice dell'ultimo comando: ogni comando lo riscrive, anche `echo`
- **Fonte:** track 1 step 8 (`esercizi/track-1/8`)
- **Livello:** 0 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-22 ❌ quotidiano (scelto `1` e `0`: giusto lo `0`, sbagliato il codice di un comando inesistente, 127)
- **Forme usate:** crocette, `lskdf` seguito da due `echo $?` (2026-12-22)

### `grep -o` stampa solo i pezzi che corrispondono, uno per riga
- **Fonte:** [[regex|Espressioni regolari]]; track extra 7
- **Livello:** 0 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-22 ◐ quotidiano (prima «la prima riga e la terza», righe intere; con i pezzi riga per riga arrivato a `abc`, `def`, `X`)
- **Forme usate:** previsione, `grep -Eo '[a-zA-Z]+'` su `abc123def`, `---`, `42`, `X` (2026-12-22)

### Regex: dentro le quadre `|` e `$` sono letterali, per due alternative serve il gruppo
- **Fonte:** esercizio 7 track extra (`esercizi/track-extra/bash/7`)
- **Livello:** 0 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-22 ❌ esercizio (proposte insieme `[^!|$]` e `([^!]|$)`, preferita la seconda, giusta) · 2026-12-23 ❌ quotidiano (scelto anche `#|nota`: la `|` dentro `[^…]` letta come OR e non come carattere escluso) · 2026-12-28 ❌ settimanale (accettate `|` e `cc`: la `|` è fra i caratteri esclusi, e `[^…]` è un carattere solo)
- **Forme usate:** crocette, `^#[^!|$]` su `#!/bin/bash`, `#`, `#|nota`, `# nota` (2026-12-23); crocette, `^[^a|b]$` su `a`, `|`, `c`, `cc` (2026-12-28)

### Regex: una classe è un solo carattere, l'intervallo è fra caratteri e non fra numeri (`[0-255]`)
- **Fonte:** esercizio 8 track extra (`esercizi/track-extra/bash/8`)
- **Livello:** 1 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-22 ❌ esercizio (letto «da 0 a 2 e poi 55», poi «uno tra 0, 1 e 2 e sicuramente due 5»; con `1`, `5`, `7` dati a `grep` arrivato a «uno tra 0, 1, 2 oppure 5»; più tardi `[1-90-9]` per due cifre, corretto in `[1-9][0-9]`) · 2026-12-23 ✅ quotidiano
- **Forme usate:** crocette, `^[10-12]$` su `0`, `1`, `2`, `10`, `11`, `12` (2026-12-23)

### Regex: un intervallo di numeri si divide in casi, se il limite di una cifra dipende da quella prima
- **Fonte:** esercizio 8 track extra (`esercizi/track-extra/bash/8`)
- **Livello:** 1 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-22 ❌ esercizio (`[0-2][0-5]{2}` perdeva `186` e `199`; poi `2[0-5]{2}` perdeva `209` e `249`; arrivato a `2[0-4][0-9]` e `25[0-5]`) · 2026-12-23 ✅ quotidiano
- **Forme usate:** aperta, `[0-9]{1,3}` che accetta 999 e perché `[0-255]` non lo corregge (2026-12-23)

### Regex: quando servono le tonde con `|` e con `{n}`
- **Fonte:** esercizio 8 track extra (`esercizi/track-extra/bash/8`)
- **Livello:** 1 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-22 ❌ esercizio (non ricordava quando servono con `|`; chiesto a cosa si riferiscono le graffe; punto e cifre nella stessa classe, `[1-4.]{3}`, poi `([1-4]\.){3}[1-4]`) · 2026-12-23 ✅ quotidiano
- **Forme usate:** crocette, `^25|30$` su `25`, `257`, `130`, `30` (2026-12-23)

### Regex: un quantificatore prende il più possibile (`a{3,6}` su sette `a` ne prende sei)
- **Fonte:** [[regex|Espressioni regolari]]; quotidiano 2026-12-23
- **Livello:** 0 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-23 ◐ quotidiano (indeciso fra sei `a` e tre più quattro; con `abc` preso intero da `[a-zA-Z]+` arrivato alla priorità del massimo)
- **Forme usate:** previsione, `grep -Eo 'a{3,6}'` su sette `a` (2026-12-23)

### Regex: i bordi di una sequenza (`{3,6}` da solo prende anche 7) e i bordi di riga
- **Fonte:** esercizio 7 track extra (`esercizi/track-extra/bash/7`)
- **Livello:** 0 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-22 ❌ esercizio (previsto giusto che `a{3,6}` prende anche 7; per escluderla prima `a{3,6}b`, poi `[^a]a{3,6}[^a]`, poi da solo i bordi di riga con `^` e `$`) · 2026-12-22 ❌ esercizio 8 (indirizzo senza ancore: `256.1.1.1` passava come `56.1.1.1`; con `-o` e il richiamo a `1234` arrivato a `^…$`)
- **Forme usate:** —

### Regex: senza `^` il `#` si trova in qualunque punto della riga; spazio, tab e `[[:space:]]`
- **Fonte:** esercizio 7 track extra (`esercizi/track-extra/bash/7`)
- **Livello:** 0 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-22 ❌ esercizio (tolta l'ancora per prendere i commenti rientrati: avrebbe cancellato `echo "fine" # …`, previsto da solo; poi `^ *#`; il tab chiesto, arrivato a `[[:space:]]` dall'appunto)
- **Forme usate:** —

### `grep -w`: la parola intera, con la punteggiatura attorno
- **Fonte:** esercizio 7 track extra (`esercizi/track-extra/bash/7`)
- **Livello:** 0 · **Prossima:** 2026-12-29
- **Esiti:** 2026-12-22 ❌ esercizio (bordi scritti a mano, `(^| )…( |$)`, che perdono `apple,` e `(pear)`; con il rimando alla tabella delle opzioni arrivato a `-w`)
- **Forme usate:** —

## Git

### Cosa registra un commit: istantanea, non differenze
- **Fonte:** esercizio 1 git track extra (`esercizi/track-extra/git`), test sui prerequisiti
- **Livello:** 1 · **Prossima:** 2027-01-11
- **Esiti:** 2026-12-22 ❌ esercizio (creduto che un commit contenga solo le righe cambiate rispetto al precedente) · 2026-12-23 ❌ lezione (detto che il secondo commit elenca solo il file cambiato; arrivato a «tutti» pensando a chi clona) · 2026-12-28 ✅ quotidiano
- **Forme usate:** crocette, che cosa registra Git in un commit (2026-12-22); aperta, `a.txt` e `b.txt` con solo `a.txt` cambiato: quali file elenca il secondo commit (2026-12-23); crocette, una riga cambiata in un repository di 1000 file (2026-12-28)

### Gli oggetti di Git: blob, tree e commit
- **Fonte:** [[lezione-git-branch-merge|Lezione git]] passo 1
- **Livello:** 1 · **Prossima:** 2027-01-13
- **Esiti:** 2026-12-23 ❌ lezione (previsti il commit e `refs/heads/main` dopo il primo commit, dimenticato il tree; visto con `git cat-file -p HEAD`) · 2026-12-23 ❌ lezione (previsto un blob nuovo anche per il file non cambiato; con l'indizio sull'hash del contenuto arrivato a «coincidono») · 2026-12-30 ✅ quotidiano (a distanza)
- **Forme usate:** previsione, quanti file in `.git/objects` dopo il primo commit con due file (2026-12-23); previsione, oggetti nuovi al secondo commit con un solo file cambiato (2026-12-23); aperta, `git mv a.txt c.txt` e commit: oggetti nuovi e riusati (2026-12-30)

### Che cos'è un branch per Git
- **Fonte:** esercizio 1 git track extra (`esercizi/track-extra/git`), test sui prerequisiti
- **Livello:** 1 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-22 ❌ esercizio (creduto una copia dei commit dal punto in cui è stato creato, poi un elenco di commit; con «avanza» e il commit genitore arrivato al puntatore, ma creduto che il branch conservi anche il punto da cui diverge) · 2026-12-23 ❌ quotidiano (scelto di nuovo «una copia dei commit») · 2026-12-23 ✅ quotidiano (aperta, dopo la correzione della crocetta)
- **Forme usate:** crocette, che cos'è un branch (2026-12-22); crocette, cosa crea `git branch prova` con 300 commit (2026-12-23); aperta, `git branch -d prova` con 300 commit (2026-12-23)

### Il merge a tre vie: i due ultimi commit e l'antenato comune
- **Fonte:** esercizio 1 git track extra (`esercizi/track-extra/git`), test sui prerequisiti
- **Livello:** 2 · **Prossima:** 2027-01-27
- **Esiti:** 2026-12-22 ❌ esercizio (indicati i due ultimi commit, non l'antenato comune; «in comune» letto come file uguali fra i due, non come commit; con il caso `porta=80` / `porta=8080` arrivato da solo al commit da cui parte la divergenza) · 2026-12-23 ❌ quotidiano (scelti di nuovo solo i due ultimi commit) · 2026-12-23 ✅ lezione (antenato comune trovato da solo) · 2026-12-23 ❌ lezione (previsto un conflitto su `b.txt`, cambiato da un lato solo, per aver letto male la tabella; corretto con un indizio) · 2026-12-23 ✅ esercizio 3 (conflitto su `server.conf`, `max=50` da `main`) · 2026-12-28 ✅ esercizio 4 (antenato, un commit per lato e divergenza detti da solo; corretto il lessico, «parent a entrambi» per antenato comune) · 2026-12-28 ✅ esercizio 5 (due commit di fila pubblicati su remoti diversi non danno conflitto: uno è solo indietro)
- **Forme usate:** aperta, grafo con `master` su D e `testing` su F: quali commit confronta il merge e come trova quello comune (2026-12-22); crocette, grafo con `main` su C e `testing` su E (2026-12-23); previsione, tabella con antenato, `main` e `testing` e due file cambiati da lati diversi (2026-12-23); previsione, due file, uno cambiato da entrambi i lati e uno solo da `main` (2026-12-23); aperta, quali commit servono per provocare un conflitto su `foo.yaml` (2026-12-28)

### Il commit di merge e i suoi due genitori
- **Fonte:** [[lezione-git-branch-merge|Lezione git]] passo 4
- **Livello:** 1 · **Prossima:** 2027-01-11
- **Esiti:** 2026-12-23 ❌ lezione (indicato come `parent` l'antenato comune; arrivato ai due ultimi commit pensando a come si risale la storia) · 2026-12-28 ✅ quotidiano
- **Forme usate:** previsione, `parent` del commit di merge fra `main` e `testing` divergenti (2026-12-23); crocette, righe `parent` con `main` su D e `testing` su F (2026-12-28)

### Quali commit appartengono a un branch: la raggiungibilità
- **Fonte:** [[lezione-git-branch-merge|Lezione git]] passo 4
- **Livello:** 0 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-23 ❌ lezione (creduto che `terzo`, creato su `testing`, non fosse in `main` dopo il merge; arrivato risalendo i `parent` sul grafo) · 2026-12-23 ❌ esercizio 3 (non saputo cosa fa `git merge` di un commit già raggiungibile da `main`; spiegazione chiesta) · 2026-12-23 ❌ esercizio 2 (non saputo se `git gc` da solo elimina i vecchi commit dopo `filter-branch`; risposta chiesta) · 2026-12-28 ◐ quotidiano (giusto che i commit restino fino alla pulizia; il reflog con un indizio)
- **Forme usate:** aperta, dopo il merge di `testing` in `main`: quali commit si raggiungono dai due branch (2026-12-23); previsione, rifare il merge di un commit scartato con `-s ours` (2026-12-23); aperta, `git gc` senza togliere `refs/original` e reflog (2026-12-23); aperta, recuperare due commit dopo `git branch -D esperimento` (2026-12-28)

### Fast-forward: quando il merge sposta solo il puntatore
- **Fonte:** [[lezione-git-branch-merge|Lezione git]] passo 4
- **Livello:** 2 · **Prossima:** 2027-01-27
- **Esiti:** 2026-12-23 ❌ lezione (non saputo se `git merge main` da `testing`, rimasto indietro, crea un commit; spiegazione chiesta) · 2026-12-23 ✅ esercizio 3 (proposto da solo per portare `main` sul commit di merge, e spiegato perché è possibile) · 2026-12-28 ✅ quotidiano (precisato: dipende da `main` senza commit propri, non dall'assenza di conflitti)
- **Forme usate:** previsione, `git merge main` da `testing` già contenuto in `main` (2026-12-23); aperta, perché il secondo merge può essere un fast-forward e il primo no (2026-12-23); previsione, `git log --oneline | wc -l` e numero di `parent` dopo il merge di `prova` (2026-12-28)

### Uscire da un conflitto: contenuto finale del file e chiusura del merge
- **Fonte:** esercizio 1 git track extra; [[lezione-git-branch-merge|Lezione git]] passo 0
- **Livello:** 1 · **Prossima:** 2027-01-11
- **Esiti:** 2026-12-22 ❌ esercizio (riconosciute le due versioni; non saputo cosa resta nel file e come si conclude il merge) · 2026-12-23 ✅ lezione (passi e contenuto finale detti da solo, con `git status` davanti) · 2026-12-28 ✅ quotidiano (contenuto giusto; aggiunto che `git add` dichiara risolto senza controllare i marcatori)
- **Forme usate:** aperta, `config` con i marcatori: contenuto finale e passi di chiusura (2026-12-22); aperta, `git add .` e `git commit` senza aprire il file in conflitto (2026-12-28)

### *Ours* e *theirs*, strategia (`-s`) e opzione (`-X`) di merge
- **Fonte:** esercizio 3 git track extra (`esercizi/track-extra/git`); [[git-strategie-merge|Strategie di merge]]
- **Livello:** 0 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-23 ❌ esercizio 3 (non ricordati i nomi dei due lati, spiegazione chiesta; provato `-s theirs`, che non esiste; con un indizio arrivato a cambiare branch e usare `-s ours`) · 2026-12-28 ❌ quotidiano (`-X ours` letto come la strategia *ours*; rispiegazione chiesta) · 2026-12-28 ◐ esercizio 4 (previsto che restassero entrambe le indentazioni; con un indizio detto che *ours* è `master`)
- **Forme usate:** aperta, come chiama Git i due lati del merge (2026-12-23); previsione, `git merge -s ours testing` da `main` (2026-12-23); crocette, `git merge -X ours testing` con un conflitto e un file nuovo solo su `testing` (2026-12-28); previsione, chi è *ours* in `git merge -X … devel` da `master` (2026-12-28)

### `git rm`: da quali commit sparisce il file
- **Fonte:** esercizio 2 git track extra (`esercizi/track-extra/git`); [[git-riscrivere-storia|Riscrivere la storia]]
- **Livello:** 1 · **Prossima:** 2027-01-11
- **Esiti:** 2026-12-23 ❌ esercizio 2 (previsto che togliesse il file da tutti i tree e il blob; corretto dall'output di `git ls-tree HEAD~1`) · 2026-12-28 ✅ quotidiano
- **Forme usate:** previsione, `git ls-tree` di `HEAD` e `HEAD~1` dopo `git rm` e commit (2026-12-23); crocette, cosa trova chi clona dopo `git rm`, commit e push (2026-12-28)

### Riscrivere la storia: perché cambiano gli hash dei discendenti
- **Fonte:** esercizio 2 git track extra (`esercizi/track-extra/git`); [[git-riscrivere-storia|Riscrivere la storia]]
- **Livello:** 1 · **Prossima:** 2027-01-11
- **Esiti:** 2026-12-23 ◐ esercizio 2 (giusto che cambino tree e commit; creduto di poter tenere il commit successivo, poi visto il `parent` e detto da solo quali dei cinque cambiano) · 2026-12-28 ✅ quotidiano
- **Forme usate:** aperta, quali commit restano identici togliendo un file dal secondo di cinque (2026-12-23); crocette, storia A-E con il file entrato in C e tolto in D (2026-12-28)

### `git filter-branch --tree-filter` e i vecchi oggetti
- **Fonte:** esercizio 2 git track extra (`esercizi/track-extra/git`); [[git-riscrivere-storia|Riscrivere la storia]]
- **Livello:** 0 · **Prossima:** 2026-12-30
- **Esiti:** 2026-12-23 ◐ esercizio 2 (proposto prima `cherry-pick`; il filtro creduto un testo da modificare, poi `rm -f` e la riga completa da solo) · 2026-12-23 ❌ esercizio 2 (password ancora leggibile dopo la riscrittura creduta una cache; `refs/original` preso per un branch; spiegazione dei passi del manuale chiesta)
- **Forme usate:** aperta, scrivere la riga di `filter-branch` (2026-12-23); aperta, perché `git show` legge ancora il vecchio commit (2026-12-23)

### Righe adiacenti e hunk: quando il merge va in conflitto
- **Fonte:** esercizio 4 git track extra (`esercizi/track-extra/git`); [[git-strategie-merge|Strategie di merge]]
- **Livello:** 1 · **Prossima:** 2027-01-12
- **Esiti:** 2026-12-28 ◐ esercizio 4 (detto che servono le stesse righe; non saputo cosa aspettarsi con le righe 2 e 3; con un indizio arrivato a «lo stesso hunk») · 2026-12-29 ✅ quotidiano
- **Forme usate:** previsione, `master` cambia la riga 3 e `devel` la 2 (2026-12-28); crocette, quale di quattro casi dà conflitto (2026-12-29)

### Ignorare gli spazi nel merge: `-X ignore-space-change` e `-X ignore-all-space`
- **Fonte:** esercizio 4 git track extra (`esercizi/track-extra/git`); [[git-strategie-merge|Strategie di merge]]
- **Livello:** 0 · **Prossima:** 2027-01-04
- **Esiti:** 2026-12-28 ◐ esercizio 4 (testo del manuale da spiegare; poi scelta giusta fra `-b` e `-w`; che con soli spazi da entrambi i lati resti *theirs* è emerso dalla prova, la previsione *ours* era stata confermata per errore da Claude)
- **Forme usate:** confronto, tre coppie di righe con `-b` e `-w` (2026-12-28)

### Prevenire i conflitti di indentazione: linter, formatter, hook e CI
- **Fonte:** esercizio 4 git track extra (`esercizi/track-extra/git`); [[git-strategie-merge|Strategie di merge]]
- **Livello:** 1 · **Prossima:** 2027-01-12
- **Esiti:** 2026-12-28 ◐ esercizio 4 (giusto quando è innocuo ignorare gli spazi; «LSP» per linter o formatter; controllo «prima del commit», che si può saltare: serve anche la CI) · 2026-12-29 ✅ quotidiano
- **Forme usate:** aperta, in quale momento far partire il controllo perché nessuno lo salti (2026-12-28); crocette, l'hook `pre-commit` che al collega non parte dopo il clone (2026-12-29)

### Che cos'è un remoto e dove sta il suo indirizzo
- **Fonte:** [[lezione-git-remoti|Lezione git, i remoti]]
- **Livello:** 0 · **Prossima:** 2027-01-05
- **Esiti:** 2026-12-28 ◐ lezione (detto un riferimento, in `refs`; con un indizio su cosa contiene un riferimento arrivato a `config`; giusto che `remote add` non controlli l'indirizzo) · 2026-12-29 ◐ quotidiano (pensato al reflog, domanda non capita; giusto dopo la riformulazione)
- **Forme usate:** previsione, `git remote add` verso una cartella che non esiste (2026-12-28); crocette, dov'è scritto l'indirizzo vecchio di un remoto spostato (2026-12-29)

### Repository bare
- **Fonte:** [[lezione-git-remoti|Lezione git, i remoti]]
- **Livello:** 0 · **Prossima:** 2027-01-05
- **Esiti:** 2026-12-28 ◐ lezione (giusto che serva solo `.git`; previsto di trovarci dentro la cartella `.git`, corretto con un indizio) · 2026-12-28 ◐ esercizio 5 (dimenticato `git init --bare`, trovato con un indizio) · 2026-12-29 ◐ quotidiano («non lo so»; con gli indizi: creduto fermo `master` del remoto, poi spostata `HEAD`; index e staging area da chiarire)
- **Forme usate:** previsione, `ls -F` dentro un repository bare (2026-12-28); aperta, push verso un repository con il branch estratto: cosa cambia e perché è un problema (2026-12-29)

### Remote-tracking branch e `fetch`
- **Fonte:** [[lezione-git-remoti|Lezione git, i remoti]]
- **Livello:** 2 · **Prossima:** 2027-01-28
- **Esiti:** 2026-12-28 ✅ lezione (dove stanno i tre `master` dopo un commit senza push; merge possibile senza rete, fetch no) · 2026-12-29 ✅ quotidiano
- **Forme usate:** previsione, `master`, `ufficio/master` e il `master` del remoto dopo un commit; aperta, merge e fetch senza rete (2026-12-28); previsione, `cat` e `wc -l` in un secondo clone prima e dopo il merge (2026-12-29)

### Push rifiutato e regola del fast-forward
- **Fonte:** [[lezione-git-remoti|Lezione git, i remoti]]
- **Livello:** 1 · **Prossima:** 2027-01-12
- **Esiti:** 2026-12-28 ◐ lezione (giusto che il remoto non possa accettare; la domanda sui due push dopo il merge capita solo riformulata) · 2026-12-29 ✅ quotidiano
- **Forme usate:** previsione, push con `quarto` sul remoto e `quinto` in locale (2026-12-28); crocette, stesso push subito dopo il solo `fetch` (2026-12-29)

### `pull` = fetch + merge
- **Fonte:** [[lezione-git-remoti|Lezione git, i remoti]]
- **Livello:** 1 · **Prossima:** 2027-01-12
- **Esiti:** 2026-12-28 ◐ lezione (detto fetch e rebase) · 2026-12-29 ✅ quotidiano (il rebase confuso con un fast-forward, corretto)
- **Forme usate:** aperta, i due comandi dentro `pull` (2026-12-28); aperta, stesso `git pull --no-rebase` con e senza commit di merge (2026-12-29)

### Mirroring: `clone --mirror` e `push --mirror`
- **Fonte:** [[lezione-git-remoti|Lezione git, i remoti]]
- **Livello:** 1 · **Prossima:** 2027-01-12
- **Esiti:** 2026-12-28 ◐ lezione («non ho idea di come funziona»; con il disegno arrivato a cosa contiene lo specchio, al branch cancellato e a `master` uguale ad A) · 2026-12-28 ◐ esercizio 5 (eseguito con i comandi suggeriti) · 2026-12-29 ✅ quotidiano
- **Forme usate:** previsione, che fine fanno in B un branch e un commit che in A non ci sono (2026-12-28); crocette, `push --mirror` da uno specchio vecchio di una settimana (2026-12-29)

### Ruby: `"a" + 1` dà `TypeError`, le stringhe non si convertono da sole
- **Fonte:** [[lezione-ruby-vagrantfile|Lezione Ruby]] passo 1
- **Livello:** 0 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-29 ❌ lezione (previsto `a1`) · 2026-12-30 ◐ quotidiano (previsto `attuale: 2200` e codice 0; con l'indizio sui tipi ai due lati del `+` arrivato all'errore)
- **Forme usate:** previsione, `puts "a" + 1` in fondo a uno script (2026-12-29); previsione, `"#{porta + 1}"` contro `"attuale: " + porta`, con `$?` (2026-12-30)

### Ruby: un metodo come `upcase` restituisce un valore nuovo e la variabile non cambia
- **Fonte:** [[lezione-ruby-vagrantfile|Lezione Ruby]] passo 2
- **Livello:** 0 · **Prossima:** 2027-01-06
- **Esiti:** 2026-12-29 ❌ lezione (previsto che `nome` non fosse più riconosciuto; visto l'output, spiegato da solo che `upcase` restituisce senza modificare) · 2026-12-30 ❌ quotidiano (giusto che `s` resti `rocky`, ma creduto che anche `s.upcase + "9"` usasse il valore originale: `rocky9`; dubbio sul `+` fra stringhe)
- **Forme usate:** previsione, `puts nome` dopo due `nome.upcase` (2026-12-29); crocette, `t = s.upcase + "9"` e poi `puts s`, `puts t` (2026-12-30)

### Ruby: `m.memoria = 1024` chiama il metodo `memoria=`, creato da `attr_accessor`
- **Fonte:** [[lezione-ruby-vagrantfile|Lezione Ruby]] passo 3
- **Livello:** 1 · **Prossima:** 2027-01-13
- **Esiti:** 2026-12-29 ◐ lezione («non lo so», poi creduto che la riga usasse `attr_accessor`; con l'indizio della classe vuota arrivato a `memoria=`) · 2026-12-30 ✅ quotidiano
- **Forme usate:** aperta, che cosa fa Ruby a `m.memoria = 1024` dopo l'errore su `colore=` (2026-12-29); crocette, perché `vb.memori = 1024` dà `undefined method` (2026-12-30)

### Ruby: le coppie `chiave: valore` in fondo a una chiamata sono un solo hash
- **Fonte:** [[lezione-ruby-vagrantfile|Lezione Ruby]] passo 4
- **Livello:** 1 · **Prossima:** 2027-01-13
- **Esiti:** 2026-12-29 ❌ lezione (previsto un errore per tre argomenti su due parametri; poi riconosciuto da solo l'array associativo) · 2026-12-30 ✅ quotidiano
- **Forme usate:** previsione, `network "forwarded_port", guest: 22, host: 2230` con due parametri (2026-12-29); riscrittura della chiamata con parentesi e graffe (2026-12-29); crocette, quanti argomenti riceve `config.vm.network` (2026-12-30)

### Ruby: i blocchi `do |x| … end` e `yield`
- **Fonte:** [[lezione-ruby-vagrantfile|Lezione Ruby]] passo 5
- **Livello:** 2 · **Prossima:** 2027-01-29
- **Esiti:** 2026-12-29 ❌ lezione (letto `do … end` come un ciclo; non trovata la riga che esegue il blocco, spiegazione chiesta) · 2026-12-29 ✅ lezione (con l'esempio del panino: ordine delle righe e valore del parametro) · 2026-12-30 ✅ quotidiano · 2026-12-30 ✅ quotidiano
- **Forme usate:** previsione, `configura do |config|` con `yield m` (2026-12-29); previsione, il panino con e senza parametro (2026-12-29); crocette, un metodo con due `yield` e una riga in mezzo (2026-12-30); aperta, nel Vagrantfile chi esegue il blocco e da dove arriva `config` (2026-12-30)

### Ruby: `each` chiama il blocco con uno `yield` per elemento
- **Fonte:** [[lezione-ruby-vagrantfile|Lezione Ruby]] passo 7
- **Livello:** 0 · **Prossima:** 2027-01-05
- **Esiti:** 2026-12-29 ◐ lezione (creduto che con `each` il blocco non passasse da `yield`; scritto `due_nodi` con più indizi, prima con `alfa` senza virgolette)
- **Forme usate:** scrittura di un metodo che imita `each` con due `yield` (2026-12-29)

### Ruby: leggere un hash, `h["chiave"]` dà solo il valore, il ciclo dà la coppia
- **Fonte:** [[lezione-ruby-vagrantfile|Lezione Ruby]] passo 7
- **Livello:** 0 · **Prossima:** 2027-01-05
- **Esiti:** 2026-12-29 ❌ lezione (`yield dizionario[alfa]`, senza virgolette e senza il nome; con il `for` chiesto come indicizzare, soluzione chiesta)
- **Forme usate:** scrittura, `due_nodi` con l'hash come argomento e poi con un `for` (2026-12-29)
