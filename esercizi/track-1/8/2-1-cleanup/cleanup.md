# cleanup.sh

ABS Guide, [Example 2-1](https://tldp.org/LDP/abs/html/sha-bang.html): svuota due file di log in `/var/log`.

## Riga per riga

```bash
# Cleanup
# Run as root, of course.
```

Commenti. Il secondo avverte che serve root: lo script scrive su file di sistema. Non c'è lo shebang (`#!/bin/bash`), quindi lo script va lanciato passandolo a una shell: `bash cleanup.sh`.

```bash
cd /var/log
```

`cd` (*change directory*) con un percorso **assoluto**, che comincia con `/`: lo script lavora in `/var/log` qualunque sia la cartella da cui lo lanci. Da qui in poi i nomi senza `/` davanti si cercano in `/var/log`.

```bash
cat /dev/null > messages
cat /dev/null > wtmp
```

- `> messages`: la **shell** apre `/var/log/messages` in scrittura e lo **tronca** a 0 byte, **prima** di lanciare il comando.
- `cat /dev/null`: copia sullo stdout il contenuto di `/dev/null`, che è vuoto (`cat /dev/null | wc -c` dà `0`). Non scrive niente nel file: lo svuotamento l'ha già fatto il `>`.

I due file:

| File | Cosa contiene | Permessi su Rocky 9 |
|---|---|---|
| `messages` | il log generale del sistema, scritto da `rsyslog` | `-rw-------` `root root`: solo root legge e scrive |
| `wtmp` | lo storico di login e logout (binario), letto da `last` | `-rw-rw-r--` `root utmp`: tutti leggono, scrivono root e il gruppo `utmp` |

Per **leggere** `wtmp` non serve root (`last` funziona da utente normale); per **svuotare** tutti e due sì, perché serve la `w`.

```bash
echo "Log files cleaned up."
```

Stampa il messaggio **sempre**, anche se le righe prima sono fallite: lo script non controlla l'esito di nessun comando.

## Prove su `lab-rocky`

Da utente normale:

```
[remoto@lab-rocky 2-1-cleanup]$ bash cleanup.sh
cleanup.sh: riga 5: messages: Permesso negato
cleanup.sh: riga 6: wtmp: Permesso negato
Log files cleaned up.
```

- L'errore comincia con `cleanup.sh: riga 5:`: lo firma la shell, non `cat` (che scriverebbe `cat: …`). È la redirezione a fallire.
- Fallita la redirezione, `cat` di quella riga non parte; lo script va avanti e l'`echo` dichiara un successo che non c'è stato.

Da root (`sudo bash cleanup.sh`), dopo:

```
-rw-------. 1 root root 0 17 dic 15.47 /var/log/messages
-rw-rw-r--. 1 root utmp 0 17 dic 15.47 /var/log/wtmp
```

Prima erano 509576 e 109056 byte. Permessi e proprietario sono rimasti quelli: `>` non crea un file nuovo, svuota lo stesso inode. Cambia solo `mtime`.

## Difetti e alternative

- **`cat /dev/null` è superfluo**: basta la redirezione, `> messages`. La forma portabile è `: > messages` (`:` è il comando che non fa niente; in zsh un `>` senza comando lancerebbe `cat` in attesa dello stdin). `echo "" > file` invece lascia 1 byte, il newline.
- **Nessun controllo**: né che chi lancia sia root, né che `cd` riesca, né che le scritture vadano a buon fine. Un `cd` fallito farebbe troncare `messages` e `wtmp` nella cartella corrente.
- **Manca lo shebang**: senza, `./cleanup.sh` lo fa eseguire dalla shell che lo lancia, che non è detto sia `bash`.
- **Su una macchina vera non si fa**: `messages` e `wtmp` sono le prime cose che si leggono dopo un guasto o un'intrusione. I log si ruotano e si comprimono con `logrotate`, non si azzerano a mano.

Approfondimento: [[redirezione-pipe|Redirezione e pipe]], sezione «Chi apre il file, e quando».
