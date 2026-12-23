# Track 1, step 7: permessi, gruppi, esercizi sulla shell

Assegnato da: … il AAAA-MM-GG. Consegna: AAAA-MM-GG.

## Consegna

Scegliere una delle VM installate nello step 5 ed eseguire i seguenti step

Creare file di nome "foo.log" tramite comando "touch"
Assegnare permessi di lettura, scrittura ed esecuzione per il proprietario al file foo.log
Creare un gruppo denominato "foobar"
Cambiare il gruppo proprietario di foo.log in foobar
Seguire passo passo gli esercizi svolti (quindi replicarli) del seguente PDF shell_linux.pdf
Seguire passo passo gli esercizi svolti (quindi replicarli) del seguente PDF 15-soluzioni.pdf

## Stato

| # | Punto | Stato |
|---|---|---|
| 1 | Scelta della VM | ✅ `rock_clone`, la stessa dello step 6 |
| 2 | `foo.log` creato con `touch` | ✅ nasce `-rw-r--r--` (umask `0022`) |
| 3 | Lettura, scrittura ed esecuzione per il proprietario | ✅ `chmod u+rwx`, diventa `-rwxr--r--` |
| 4 | Gruppo `foobar` | ✅ `sudo groupadd foobar` |
| 5 | `foo.log` al gruppo `foobar` | ✅ `sudo chgrp`, senza `sudo` è negato |
| 6 | Esercizi di `shell_linux.pdf` | ✅ 6/6 |
| 7 | Esercizi di `15-soluzioni.pdf` | ✅ 15/15 |

## Implementazione

VM: `rock_clone` (Rocky Linux 9), `ssh -p 2225 remoto@127.0.0.1`, utente `remoto`, nella home.

### `foo.log` e i permessi del proprietario

Previsione: umask `0022`, quindi il file nasce `0666 & ~0022 = 0644`, cioè `-rw-r--r--`.

Al primo tentativo `foo.log` esisteva già da una prova precedente: `touch` ha aggiornato solo le date e il file era già `-rwxr--r--`. L'ho cancellato e ricreato:

```
[remoto@rock-web ~]$ umask
0022
[remoto@rock-web ~]$ rm foo.log
[remoto@rock-web ~]$ touch foo.log
[remoto@rock-web ~]$ ls -l foo.log
-rw-r--r--. 1 remoto remoto 0 Dec 15 16:18 foo.log
[remoto@rock-web ~]$ chmod u+rwx foo.log
[remoto@rock-web ~]$ ls -l foo.log
-rwxr--r--. 1 remoto remoto 0 Dec 15 16:18 foo.log
```

### Gruppo `foobar` e `chgrp`

Previsione: `groupadd` vuole `sudo`, `chgrp` no, perché `remoto` è il proprietario del file. Sbagliata per `chgrp`:

```
[remoto@rock-web ~]$ sudo groupadd foobar
[remoto@rock-web ~]$ chgrp foobar foo.log
chgrp: changing group of 'foo.log': Operation not permitted
[remoto@rock-web ~]$ sudo chgrp foobar foo.log
[remoto@rock-web ~]$ ls -l
-rwxr--r--. 1 remoto foobar 0 Dec 15 16:18 foo.log
```

Con `id` si vede che `remoto` non è in `foobar`. Senza privilegi, il proprietario può cambiare il gruppo del file solo verso un gruppo a cui appartiene. Approfondimento: [[../../../studio/06-comandi/permessi|Permessi, proprietario e gruppo]].

### Esercizi di `shell_linux.pdf`

1. Determinare il numero di files nella directory /bin la cui prima lettera è “c”.
2. Creare un file contenente i nomi dei primi 7 files della directory /etc.
3. Determinare il numero dei files della current directory nel cui nome compare la stringa “string”.
4. Creare un file contenente una lista col nome di 10 comandi di /bin ordinati secondo il momento dell’ultimo accesso.
5. Creare un file contenente i nomi dei primi 7 files e gli ultimi 6 files (in ordine alfabetico) della directory /etc.
6. Creare un file contenente una lista coi nomi di 8 files in /usr/sbin ordinati secondo il momento dell’ultima modifica.

#### Esercizio 1

```
[remoto@rock-web ~]$ ls /bin | grep -E ^c | wc -l
42
```

Primo tentativo: `ls -l /bin | grep -E ^c | wc -l`. Due problemi:
- con `-l` ogni riga comincia con i permessi, quindi `^c` cerca la `c` dei permessi e non l'iniziale del nome;
- su Rocky `/bin` è un collegamento simbolico a `usr/bin` (usrmerge). Con `-l`, `ls` mostra il collegamento stesso, `/bin -> usr/bin`, e non il contenuto. Senza `-l` lo segue.

Il conteggio è giusto perché in una pipe `ls` stampa un nome per riga.

#### Esercizio 2

```
[remoto@rock-web ~]$ ls /etc/ | head -7 > file.txt
[remoto@rock-web ~]$ cat file.txt
adjtime
aliases
alternatives
anacrontab
audit
authselect
bash_completion.d
```

«I primi 7» dipendono dal locale. Avevo previsto la stessa lista con `LC_ALL=C`, ma lì le maiuscole vengono prima:

```
[remoto@rock-web ~]$ LC_ALL=C ls /etc/ | head -7
DIR_COLORS
DIR_COLORS.lightbgcolor
GREP_COLORS
NetworkManager
X11
adjtime
aliases
```

#### Esercizio 3

```
ls -a | grep string | wc -l
```

Primo tentativo: `ls | grep string | wc -l`. Provato in `~/prova3` con `string.txt`, `mystring`, `nostr` e `.string_nascosto`, dava 2, perché senza `-a` `ls` salta i nomi che cominciano con il punto. Con `-a` dà 3. `-a` mostra anche `.` e `..`, che qui non danno fastidio; `-A` li esclude.

#### Esercizio 4

```
[remoto@rock-web prova3]$ ls -u /bin | head -10 > file.txt
[remoto@rock-web prova3]$ cat file.txt
stat
vi
less
captoinfo
infotocap
reset
scsi-rescan
ex
rvi
rview
```

Le date di un file sono quattro: `atime` (accesso), `mtime` (modifica del contenuto), `ctime` (cambiamento dell'inode, non la creazione) e `btime` (nascita, con `statx()`). Avevo messo nell'elenco anche `utime`, che non è una data ma una vecchia system call. Con GNU `ls`, `-u` da solo ordina per `atime`; con `-l` serve aggiungere `-t`.

Esperimento: `cat /usr/bin/less > /dev/null` non ha portato `less` in cima. Avevo previsto di sì. La `/` è montata `relatime`: l'`atime` si aggiorna solo se è più vecchio di `mtime` o `ctime`, oppure di più di 24 ore. Approfondimento: [[../../../studio/03-storage/inode|Inode]], sezione sulle date.

#### Esercizio 5

```
[remoto@rock-web prova3]$ a=$(ls /etc); head -7 <<< "$a" >file.txt; tail -6 <<< "$a" >>file.txt
[remoto@rock-web prova3]$ cat file.txt
adjtime
aliases
alternatives
anacrontab
audit
authselect
bash_completion.d
X11
xattr.conf
xdg
yum
yum.conf
yum.repos.d
```

Tentativi:
- `head -7 "$a"`: `head` prende la lista come **nome** di un file da aprire;
- `head -7 < "$a"`: anche `<` vuole il nome di un file;
- `head -7 <<< "$a"`: la here-string passa il **testo** come standard input.

`X11` tra gli ultimi conferma l'ordinamento del locale visto nell'esercizio 2.

#### Esercizio 6

```
[remoto@rock-web prova3]$ ls -t /usr/sbin | head -8 > file.txt
[remoto@rock-web prova3]$ cat file.txt
arptables
arptables-restore
arptables-save
ebtables
ebtables-restore
ebtables-save
ip6tables
ip6tables-restore
```

`-t` ordina per `mtime`. Avevo previsto in cima i file aggiornati dall'ultimo `dnf update`. In cima ci sono invece collegamenti simbolici verso `/etc/alternatives`, creati il 14 dicembre alle 15:57 durante un'installazione. I file veri hanno l'`mtime` della compilazione, non dell'installazione, perché `rpm` conserva le date del pacchetto:

```
[remoto@rock-web prova3]$ ls -l /usr/sbin/sshd
-rwxr-xr-x. 1 root root 416696 May 20  2026 /usr/sbin/sshd
[remoto@rock-web prova3]$ rpm -qi openssh-server | grep -E 'Build Date|Install Date'
Install Date: Mon 14 Dec 2026 03:58:34 PM CET
Build Date  : Wed 20 May 2026 02:47:47 AM CEST
```

### Esercizi di `15-soluzioni.pdf`

Lezione 15, «File system: uso» (Sistemi Operativi, UniMoRe). La numerazione è quella del PDF, che salta l'8 e il 10.

1. Si stampi l'insieme dei metadati per i file seguenti: `$HOME`, `/tmp/.X11-unix/X0`, `/dev/sda1`, `/dev/tty0`. Notate delle differenze?
2. Si crei un file nuovo di contenuto nullo. Leggendo la pagina manuale del comando relativo, si individui un modo per impostare i timestamp al 1/1/1970, ore 00:00.
3. Si crei la gerarchia di directory `dir1/dir2/dir3`.
4. Esaminando la pagina di manuale del comando relativo, si individui un modo per forzare la cancellazione di file in maniera batch.
5. Che cosa fa in più l'opzione `-a` di `cp` rispetto a `--preserve=all`?
6. Leggendo la pagina di manuale del comando opportuno, si individui un modo per stampare un file «al contrario» (dall'ultima alla prima riga). Si applichi tale metodo per stampare il file `mkfs.trace` al contrario.
7. Si visualizzino in formato lungo i cinque file più recenti nella directory attuale.
9. Si produca un file contenente gli username e le shell da essi utilizzate.
10. Si ordini il file `/etc/passwd`: ordinamento numerico crescente, campo GID. (Nel PDF il testo è numerato 13, la soluzione 10.)
11. Nell'ipotesi che un file di configurazione verifichi il pattern di shell `*.log`, si individuino tutti i file di log nel sistema.
12. Si individuino tutti i file HTML nel sistema.
13. Si individuino tutti i file più grandi di 1MB presenti nell'intero sistema.
14. Si produca un elenco di tutti i file nel sistema con relativa dimensione. Si ordini l'elenco secondo la dimensione. Si estragga la «top ten» dei file più grandi.
15. Si individuino tutti i file di estensione `.trace` o `.strace` e li si cancellino forzatamente.
16. Si cerchi di individuare all'interno della directory `/usr/include` i numeri interi che rappresentano le chiamate di sistema.

#### Esercizio 1

```
[remoto@rock-web ~]$ for i in "$HOME" "/tmp/.X11-unix/X0" "/dev/sda1" "/dev/tty0"; do stat $i; done
  File: /home/remoto
  Size: 156             Blocks: 0          IO Block: 4096   directory
Device: fd00h/64768d    Inode: 13117845    Links: 4
...
stat: cannot statx '/tmp/.X11-unix/X0': No such file or directory
  File: /dev/sda1
  Size: 0               Blocks: 0          IO Block: 512    block special file
Device: 6h/6d   Inode: 309         Links: 1     Device type: 8,1
...
  File: /dev/tty0
  Size: 0               Blocks: 0          IO Block: 4096   character special file
Device: 6h/6d   Inode: 13          Links: 1     Device type: 4,0
...
```

Differenze viste subito: `Device type` solo in `/dev`, `Size: 0` in `/dev`, `X0` assente, e il `Context` SELinux (`unconfined_u` contro `system_u`), che è di Rocky e non del file system. Le altre le ho capite con le domande:

- il **tipo** in fondo alla riga di `Size`: directory, blocchi, caratteri;
- `Device type` `8,1`: major = driver (`8` → `sd` fra i `Block devices` di `/proc/devices`), minor = unità. Verificato con `ls -l /dev/sda* /dev/tty0 /dev/tty1`;
- `Device` è dove **sta** il file: `fd00h` = `253,0`, device mapper (LVM); `6h` = `0,6`, `devtmpfs`, file system virtuale, per questo major 0;
- `X0` è il socket del display `:0` del server X, che su una Rocky minimal non c'è. Avevo detto «display manager»: è il server X, il display manager è la schermata di login che gira sopra. Al posto di `X0` ho cercato un socket con `find / -type s 2>/dev/null | head` e previsto `Size` 0, tipo `socket`, permessi con `s`.

Il comando ha un difetto che qui non si vede: `stat $i` senza virgolette spezza un percorso con spazi.

Approfondimento: [[../../../studio/03-storage/inode|Inode]], sezione sui tipi di file.

#### Esercizio 2

```
[remoto@rock-web ~]$ touch -d '1970-01-01 00:00 UTC' pino
[remoto@rock-web ~]$ stat pino
...
Access: 1970-01-01 01:00:00.000000000 +0100
Modify: 1970-01-01 01:00:00.000000000 +0100
Change: 2026-12-16 14:14:28.820653590 +0100
 Birth: 2026-12-16 14:00:46.816936544 +0100
```

Primo tentativo: `touch -t 197001010000 pino`. `ls -l` mostrava `Jan  1  1970`, ma `stat -c '%X %Y %Z' pino` dava `-3600 -3600 1797426046`. `-t` legge la data nel fuso locale (CET, UTC+1), mentre lo 0 dell'epoch è alle 00:00 UTC. Con `-d` la data si scrive in formato libero e il fuso si può indicare.

Previsioni giuste: `atime` e `mtime` a 0, `ctime` all'ora attuale perché `touch` cambia l'inode e il `ctime` non si imposta a mano. `stat` mostra `01:00 +0100` perché stampa nel fuso locale lo stesso istante, 0 secondi.

Per leggere il manuale completo (`info '(coreutils) touch invocation'`): `info` non è installato sulla Rocky minimal, e `dnf` non risolveva `mirrors.rockylinux.org` (DNS della VM, da guardare a parte). Ho letto la pagina su gnu.org. `touch` non si installa da solo: è in `coreutils`.

#### Esercizio 3

```
[remoto@rock-web ~]$ mkdir -p dir1/dir2/dir3
[remoto@rock-web ~]$ ls -R dir1
dir1:
dir2

dir1/dir2:
dir3

dir1/dir2/dir3:
```

`-p` sta per `--parents`: crea anche le directory intermedie che mancano. Le previsioni, tutte giuste:

```
[remoto@rock-web ~]$ mkdir dir1/dir2/dir3
mkdir: cannot create directory ‘dir1/dir2/dir3’: File exists
[remoto@rock-web ~]$ mkdir -p dir1/dir2/dir3; echo $?
0
[remoto@rock-web ~]$ rm -r dir1
[remoto@rock-web ~]$ mkdir dir1/dir2/dir3
mkdir: cannot create directory ‘dir1/dir2/dir3’: No such file or directory
[remoto@rock-web ~]$ ls -d dir1
ls: cannot access 'dir1': No such file or directory
```

- senza `-p` e senza `dir1`, `mkdir` esce subito con un errore e non crea niente, nemmeno `dir1`;
- con la gerarchia già presente, senza `-p` dà `File exists`, con `-p` esce con 0: si può rilanciare senza errori.
- `No such file or directory` cita il percorso intero, ma a mancare è la directory genitrice `dir1/dir2`. `mkdir` riporta l'errore della system call `mkdir()` (`ENOENT`) sul percorso che le ha passato.

#### Esercizio 4

`rm -f` (`--force`): non chiede conferma e non segnala i file che non esistono.

Da `man rm`: senza `-f`, `rm` chiede conferma solo se il file non è scrivibile e lo standard input è un terminale. Previsione giusta: con un file senza permesso di scrittura `rm` chiede conferma, e rispondendo `n` il file resta.

Esperimento **non lanciato**, output atteso:

```
$ touch prova
$ chmod a-w prova
$ rm prova
rm: remove write-protected regular empty file 'prova'? n
$ rm -f prova
$ ls -l prova
ls: cannot access 'prova': No such file or directory
```

#### Esercizio 5

`-a` sta per `--archive` ed equivale a `-dR --preserve=all`. In più rispetto a `--preserve=all` aggiunge:

- `-R`: la copia ricorsiva;
- `-d` (`--no-dereference --preserve=links`): un link simbolico nella sorgente viene copiato come link, invece di seguirlo e copiare il file a cui punta.

Avevo detto che `-a` «non permette» link simbolici nella sorgente. Mi ha corretto la previsione su questo caso:

```
echo ciao > orig
ln -s orig lnk
cp lnk c1      # c1: file normale con dentro ciao
cp -d lnk c2   # c2: link simbolico verso orig
ls -l c1 c2
```

`--preserve` senza argomento conserva `mode,ownership,timestamps`; `all` aggiunge `context` (etichetta SELinux), `links` (gli hard link restano tali nella copia) e `xattr` (attributi estesi).

#### Esercizio 6

`tac`, cioè `cat` al contrario. Il file `mkfs.trace` non c'era: è l'output di `strace` (*system call trace*) lanciato su `mkfs`. L'ho creato su un file immagine, perché `mkfs` su un dispositivo vero cancella il file system:

```
[remoto@rock-web ~]$ dd if=/dev/zero of=disco.img bs=1M count=50
[remoto@rock-web ~]$ strace -o mkfs.trace mkfs.ext4 disco.img
mke2fs 1.46.5 (30-Dec-2021)
...
Writing superblocks and filesystem accounting information: done
[remoto@rock-web ~]$ tac mkfs.trace | head -5
+++ exited with 0 +++
exit_group(0)                           = ?
write(1, "done\n\n", 6)                 = 6
close(3)                                = 0
fsync(3)                                = 0
```

- Primo tentativo: `mkfs.ext4 disco.img; strace`. Il `;` lancia due comandi separati, e `strace` da solo non ha niente da tracciare. Nella SYNOPSIS il programma va dopo `strace`, come `command [args]`.
- `sudo` non serve: `disco.img` è mio e scrivibile. `/dev/sda1` è `root:disk`, `brw-rw----`.
- Avevo previsto `exit` come ultima chiamata: è `exit_group`, che chiude tutti i thread del processo e non ritorna (`= ?`). `+++ exited with 0 +++` è una riga di `strace`, non una system call.

#### Esercizio 7

```
ls -ltc | head -6
```

Ho scelto apposta `-c`: con `-t` ordina per `ctime`. Il compromesso rispetto a `-t` da solo (`mtime`) è che il `ctime` cambia anche con `chmod`, `chown`, rename e hard link, quindi un file vecchio con i permessi appena cambiati risulta «recente».

Primo tentativo: `head -5`. Avevo previsto 5 file, ne sono usciti 4: la prima riga di `ls -l` è `total`, la somma dei blocchi in KiB, e `head` conta righe, non file.

Nell'output c'erano due file nati da comandi scritti male: `-ltc` e `trace -o mkfs.trace mkfs.ext4 disco.imgqqq`. `rm -ltc` legge il nome come opzioni (`invalid option -- 'l'`); funzionano `rm ./-ltc` e `rm -- -ltc` (`--` = fine delle opzioni, POSIX). Il secondo nome va tra virgolette, altrimenti la shell lo spezza sugli spazi in cinque argomenti. Cancellati tutti e due.

#### Esercizio 9

```
[remoto@rock-web ~]$ cat /etc/passwd | cut -d ":" -f1,7 > file
[remoto@rock-web ~]$ head -5 file
root:/bin/bash
bin:/sbin/nologin
daemon:/sbin/nologin
adm:/sbin/nologin
lp:/sbin/nologin
[remoto@rock-web ~]$ wc -l file /etc/passwd
  26 file
  26 /etc/passwd
  52 total
```

- In `/etc/passwd` ci sono sette campi separati da `:`: username primo, shell settimo.
- Il `cat` non serve: `cut -d: -f1,7 /etc/passwd` (*useless use of cat*).
- `/etc/passwd` contiene solo gli utenti locali. Con LDAP o AD via `sssd` si usa `getent passwd`, che segue `/etc/nsswitch.conf`.
- `/sbin/nologin` serve agli utenti di sistema, che fanno girare i servizi e non devono fare login: stampa un messaggio ed esce con un codice diverso da 0. `/sbin` per FHS sta per *system binaries*.

#### Esercizio 10

```
[remoto@rock-web ~]$ sort -t ":" -k4 -n /etc/passwd
halt:x:7:0:halt:/sbin:/sbin/halt
operator:x:11:0:operator:/root:/sbin/nologin
root:x:0:0:root:/root:/bin/bash
shutdown:x:6:0:shutdown:/sbin:/sbin/shutdown
sync:x:5:0:sync:/sbin:/bin/sync
bin:x:1:1:bin:/bin:/sbin/nologin
...
remoto:x:1000:1000::/home/remoto:/bin/bash
...
nobody:x:65534:65534:Kernel Overflow User:/:/sbin/nologin
```

- Il formato del file è in `man 5 passwd`: la sezione 5 è quella dei formati dei file, mentre `man passwd` apre il comando (sezione 1). Il GID è il quarto campo.
- Primo tentativo: `sort -n <<< $(cut -d ":" -f4 /etc/passwd)`. Ordina solo i numeri e perde il resto delle righe. È `sort` che deve scegliere il campo: `-t` (separatore) e `-k` (chiave), come `-d` e `-f` di `cut`.
- Senza `-n` l'ordine è lessicografico: `100`, `1000`, `12`, `2` (previsto giusto).
- `-k4` va dal campo 4 alla fine della riga; con `-n` non conta perché il numero si ferma al `:`. La forma precisa è `-k4,4`.
- Avevo previsto `root` in cima: è terzo. Con la chiave uguale, `sort` confronta le righe intere (*last-resort comparison*), quindi `halt` < `operator` < `root`. Con `-s` (*stable*) resta l'ordine del file.

#### Esercizio 11

```
[remoto@rock-web ~]$ sudo find / -name "*.log" 2>/dev/null
/var/log/audit/audit.log
/var/log/anaconda/anaconda.log
...
/var/log/dnf.log
/var/log/hawkey.log
/var/tmp/dnf-remoto-awvjl64k/dnf.log
...
/usr/lib/rpm/rpm.log
```

22 file. Primo tentativo: `find -name *.log`, con due difetti:

- senza percorso GNU `find` parte da `.`: serve `/`;
- senza virgolette è la shell a espandere `*.log`. Con `a.log` e `b.log` nella directory corrente `find` riceve `-name a.log b.log` e dà errore (`paths must precede expression`). Con un solo file cerca solo quel nome, senza avvisare.

Previsione giusta: da `remoto` escono molti `Permission denied`. `2>/dev/null` da solo li nasconde ma lascia un risultato incompleto; `sudo` li elimina, va bene perché `find` legge soltanto.

`*.log` non trova tutti i log: su Rocky `/var/log/secure` (accessi `ssh`, `sudo`) e `/var/log/messages` non hanno estensione, e il journal di `systemd` è binario (`*.journal`, si legge con `journalctl`).

#### Esercizio 12

```
[remoto@rock-web ~]$ sudo find / \( -iname "*.html" -o -iname "*.htm" \) 2>/dev/null
/var/www/html/index.html
/usr/share/doc/tzdata/theory.html
...
/usr/share/httpd/noindex/index.html
```

- `-iname` (*insensitive*) trova anche `INDEX.HTML`.
- `.htm` è l'estensione a tre caratteri di DOS e Windows. `*.htm?` non lo trova, perché `?` vuole esattamente un carattere; nei glob non c'è un carattere facoltativo.
- Ho provato `| -iname "*.html"` e `"*.$(htm|html)"`: sono sintassi della shell (pipe e sostituzione di comando), non di `find`. La risposta l'ho chiesta: `-o` (*or*), con le condizioni raggruppate da `\( \)`. Il backslash serve perché le parentesi sono anche sintassi della shell. `-a` ha la precedenza su `-o`, quindi con una terza condizione le parentesi diventano necessarie.
- Nessun `.htm` sulla VM: quasi tutto in `/usr/share/doc`, più le pagine di Apache (step 6).

#### Esercizio 13

```
sudo find / -size +1M 2>/dev/null
```

Primo tentativo: `-size 1M`. Avevo previsto che trovasse un file da 5 MB e non uno da 500 KB: è il contrario.

- Il numero senza segno vuol dire «uguale»: `+` è «più di», `-` «meno di».
- `find` arrotonda per eccesso all'unità indicata: 500 KiB → 1 MiB, quindi `-size 1M` trova i file tra 1 byte e 1 MiB. Con `+1M` l'arrotondamento non fa danni (1,5 MiB → 2 > 1); `-size -1M` invece trova solo i file vuoti.

Esperimento e conteggio **non lanciati**. Output atteso:

```
$ find . -maxdepth 1 -size 1M      # dopo dd di grande (5M) e piccolo (500K)
./piccolo
$ sudo find / -size +1G 2>/dev/null
/proc/kcore
```

Avevo previsto niente sopra 1 GiB, perché il disco è piccolo. `/proc/kcore` (~128T) è la memoria del kernel in formato *core dump*, in un file system virtuale: la dimensione è lo spazio di indirizzi del kernel. Nelle ricerche su tutto il sistema si escludono `/proc` e `/sys`, per esempio con `-xdev`.

#### Esercizio 14

```
[remoto@rock-web ~]$ find / -printf "%s %p\n" 2>/dev/null | sort -n | tac | head -10
140737471590400 /proc/kcore
240539311 /boot/initramfs-0-rescue-918a95221cd242af834b5fa3df271612.img
223542144 /usr/lib/locale/locale-archive.real
223542144 /usr/lib/locale/locale-archive
51277620 /usr/lib/firmware/nvidia/ga102/gsp/gsp-570.144.bin.xz
43277155 /boot/initramfs-5.14.0-687.10.1.el9_8.0.1.x86_64.img
29243496 /usr/lib64/polkit-1/libmozjs-78.so
28340224 /var/lib/rpm/rpmdb.sqlite
25639284 /usr/lib/firmware/nvidia/ga102/gsp/gsp-535.113.01.bin.xz
17506292 /usr/lib/firmware/mrvl/prestera/mvsw_prestera_fw_arm64-v4.1.img.xz
```

Scomposizione: `find`, `sort -n`, `head -10`. `find` da solo stampa solo i nomi: con `-printf` si sceglie il formato.

- Primo tentativo: `-printf "%b"`. `%b` è lo spazio **occupato** in blocchi da 512 byte: un file da 5 byte dà 8, perché il file system assegna almeno un blocco da 4096 byte. `%s` è la dimensione **apparente** in byte, come `ls -l` (l'altra è come `du`).
- `sort -n | tac` equivale a `sort -nr`.
- `/proc/kcore` in cima: 140737471590400 byte = 128 TiB (esercizio 13).
- Senza `sudo` i file nelle directory non leggibili mancano senza avviso.

#### Esercizio 15

```
[remoto@rock-web ~]$ sudo find / \( -name "*.trace" -o -name "*.strace" \) -delete
[remoto@rock-web ~]$ sudo find / \( -name "*.trace" -o -name "*.strace" \) -print
[remoto@rock-web ~]$
```

Tentativi: `-name \("*.trace" | "*.strace" ) --delete` (errore di sintassi di bash su `)`), poi con `\)`: la shell spezza sulla `|`, `find` cerca `(*.trace` e `*.strace` diventa un comando. Errori: `|` al posto di `-o` (come all'esercizio 12), `\(` attaccata al pattern, un solo `-name`, `--delete` invece di `-delete`. La risposta l'ho chiesta.

- `-delete` cancella senza `rm` e senza conferma; in alternativa `-exec rm -f {} +`.
- `find` valuta da sinistra a destra: `-delete` prima dei test cancella tutto ciò che incontra. Prima si prova con `-print`, su una directory di prova.
- La verifica con `-print` non stampa niente. La home era già stata svuotata, quindi probabilmente non c'era niente da cancellare.

#### Esercizio 16

`/usr/include` contiene gli header C (`.h`), cioè le dichiarazioni per il compilatore. Sulla Rocky minimal c'era solo `python3.9`. Gli header del kernel per lo spazio utente sono nel pacchetto `kernel-headers` (non `kernel-devel`, che serve a compilare moduli). Il nome del pacchetto l'ho chiesto:

```
[remoto@rock-web ~]$ sudo dnf install kernel-headers
[remoto@rock-web ~]$ ls /usr/include/asm | head
amd_hsmp.h
a.out.h
...
```

Ricerca con `grep -r exit_group /usr/include`. Ho previsto giusto più di una riga. Output **non lanciato**, atteso:

```
/usr/include/asm/unistd_32.h:#define __NR_exit_group 252
/usr/include/asm/unistd_64.h:#define __NR_exit_group 231
/usr/include/asm/unistd_x32.h:#define __NR_exit_group (__X32_SYSCALL_BIT + 231)
/usr/include/asm-generic/unistd.h:#define __NR_exit_group 94
```

Lo stesso nome ha numeri diversi per ogni architettura: `unistd_64.h` x86_64 (la VM), `unistd_32.h` i386, `unistd_x32.h` x32, `asm-generic` arm64 e riscv. I numeri della VM sono le righe `#define __NR_` di `/usr/include/asm/unistd_64.h`, da `read` (0) in poi.

## Resoconto

Ho usato `rock_clone`, la Rocky dello step 6, lavorando come `remoto` nella home.

Con la umask `0022` mi aspettavo che `foo.log` nascesse `-rw-r--r--`, perché il kernel parte da `0666` e toglie i bit della umask. Il primo `ls -l` però mostrava già la `x`: il file esisteva da una prova precedente, e `touch` su un file che c'è già aggiorna solo le date. L'ho cancellato e ricreato, ed è nato come previsto; con `chmod u+rwx` è diventato `-rwxr--r--`. Il gruppo `foobar` l'ho creato con `sudo groupadd`. Pensavo che per `chgrp` bastasse essere il proprietario del file, invece ho avuto `Operation not permitted`: con `id` ho visto che `remoto` non fa parte di `foobar`, e senza privilegi il proprietario può dare il file solo a un gruppo a cui appartiene. Ho usato `sudo chgrp`.

Negli esercizi di `shell_linux.pdf` gli errori mi hanno insegnato più dei comandi. Per contare i file di `/bin` che cominciano con `c` avevo usato `ls -l`, ma così `^c` cercava la `c` nei permessi, e su Rocky `/bin` è un collegamento a `usr/bin` che `ls -l` mostra invece di seguire. «I primi 7 file di `/etc`» dipendono dal locale: con `LC_ALL=C` le maiuscole vengono prima. Per contare i file con `string` nel nome serve `ls -a`, altrimenti quelli nascosti mancano. Per l'ordinamento per accesso ho ripassato le quattro date di un file (`atime`, `mtime`, `ctime`, `btime`). Leggere `less` non lo ha portato in cima a `ls -u` perché la `/` è montata `relatime`, che aggiorna l'`atime` solo in certi casi per non trasformare ogni lettura in una scrittura. Per i primi e gli ultimi file di `/etc` ho dovuto capire che `head "$a"` e `head < "$a"` cercano un file con quel nome, mentre `<<<` passa il testo. In `ls -t /usr/sbin` i programmi installati da poco non erano in cima, perché `rpm` conserva la data di compilazione dei file.

In `15-soluzioni.pdf` ho cominciato con `stat` su una directory, un dispositivo a blocchi e uno a caratteri. I file di `/dev` non hanno dimensione ma una coppia major,minor (driver e unità), e stanno su `devtmpfs`, un file system virtuale. Il socket `/tmp/.X11-unix/X0` non c'è, perché è del server grafico X, che su una Rocky minimal manca. Per portare le date di un file al 1/1/1970 avevo usato `touch -t`, e `ls -l` sembrava darmi ragione. Con `stat -c %X` però ho visto `-3600`: `-t` legge l'ora nel fuso locale, mentre lo zero dell'epoch è alle 00:00 UTC. Con `touch -d '1970-01-01 00:00 UTC'` è venuto 0. Il `ctime` invece resta all'ora attuale, perché non si può impostare a mano.

Poi i comandi sui file. `mkdir -p` crea anche le directory intermedie, e non dà errore se la gerarchia esiste già. `rm -f` non chiede conferma, ma `rm` la chiede solo per i file senza permesso di scrittura, e io all'inizio non lo sapevo. Nella home mi era rimasto un file chiamato `-ltc`, nato da un comando sbagliato: `rm -ltc` lo legge come opzioni, quindi l'ho cancellato con `rm ./-ltc`. In `cp -a` pensavo che i link simbolici fossero vietati. In realtà `-a` include `-d`, che copia il link come link invece di seguirlo e copiare il file a cui punta.

Il file `mkfs.trace` non c'era, così l'ho creato io: è l'output di `strace`, che registra le chiamate di sistema di un programma. Non volevo lanciare `mkfs` su un disco vero, quindi ho creato con `dd` un file immagine da 50 MiB e l'ho formattato con `strace -o mkfs.trace mkfs.ext4 disco.img`. Non è servito `sudo`, perché il file era mio. Al primo tentativo avevo scritto `mkfs.ext4 disco.img; strace`, che lancia due comandi separati. Con `tac` ho letto la traccia al contrario: in cima c'è `exit_group`, la chiamata con cui il processo termina tutti i suoi thread, preceduta da `fsync` e `close` sull'immagine.

Gli altri esercizi giravano intorno a `sort` e a `find`. Con `ls -ltc | head -5` vedevo solo quattro file, perché la prima riga di `ls -l` è `total`. Per ordinare `/etc/passwd` per GID avevo prima estratto la colonna con `cut`, perdendo il resto delle righe; poi ho fatto scegliere il campo a `sort`, con `-t :` e `-k4 -n`. `root` non è uscito primo perché, a parità di chiave, `sort` confronta la riga intera. Con `find` ho imparato a indicare `/` come punto di partenza e a mettere il pattern tra virgolette, altrimenti lo espande la shell prima che `find` lo veda. Il pattern `*.log` non trova tutti i log: `/var/log/secure` e `/var/log/messages` non hanno estensione. `-size 1M` vuol dire «uguale a 1 MiB», con arrotondamento per eccesso, quindi per «più grande di» serve `+1M`. Nella classifica dei file più grandi, fatta con `-printf "%s %p\n"`, `sort -n` e `tac`, al primo posto c'è `/proc/kcore`, da 128 TiB: è la memoria del kernel vista come file, non spazio su disco. L'«oppure» di `find` l'ho sbagliato due volte, usando la pipe della shell al posto di `-o` con le condizioni raggruppate da `\( \)`. Per cancellare i file `.trace` e `.strace` ho usato `-delete`, che va scritto dopo i test, e ho verificato con `-print` che non ne restasse nessuno.

Nell'ultimo esercizio ho scoperto che su una Rocky minimal `/usr/include` contiene quasi solo gli header di Python. I numeri delle chiamate di sistema sono negli header del kernel, che ho installato con il pacchetto `kernel-headers`: sono le costanti `__NR_` di `asm/unistd_64.h`, e lo stesso nome ha numeri diversi per ogni architettura.
