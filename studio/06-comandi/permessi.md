---
tags:
  - comandi
  - nota
aliases:
  - Permessi, proprietario e gruppo
---
# Permessi, proprietario e gruppo: `umask`, `chmod`, `chgrp`

Come nascono i permessi di un file, come si cambiano e chi può cambiarli. Nata dal [[../../esercizi/track-1/7/README|track 1, step 7]].

## Dove vivono

Il proprietario (UID), il gruppo (GID) e il *mode* di un file stanno nel suo [[../03-storage/inode|inode]], non nel nome e non nella directory. Il mode è un campo di 12 bit:

| Bit | Significato | In `ls -l` |
|---|---|---|
| 3 speciali | setuid, setgid, sticky | `s`, `s`, `t` al posto della `x` |
| 3 per il proprietario (`u`, *user*) | lettura, scrittura, esecuzione | 2°-4° carattere |
| 3 per il gruppo (`g`, *group*) | lettura, scrittura, esecuzione | 5°-7° carattere |
| 3 per gli altri (`o`, *others*) | lettura, scrittura, esecuzione | 8°-10° carattere |

In ottale ogni terna è una cifra: `r` = 4, `w` = 2, `x` = 1. Così `rwxr--r--` diventa `744`.

Il carattere dopo i permessi in `ls -l`:
- `.` vuol dire che il file ha un contesto SELinux, cioè un'etichetta di sicurezza in più (succede su Rocky e RHEL);
- `+` vuol dire che il file ha delle ACL, permessi aggiuntivi per altri utenti o gruppi;
- nessun carattere vuol dire nessuno dei due.

## Come nasce un file: la `umask`

Il programma che crea un file chiede un modo di partenza: `0666` per i file e `0777` per le directory. `touch` e la redirezione `>` chiedono `0666`, cioè nessuna esecuzione. Il kernel poi toglie i bit della **umask** (*user file-creation mode mask*) del processo:

```
0666 & ~0022 = 0644   →  -rw-r--r--
0777 & ~0022 = 0755   →  drwxr-xr-x
```

La umask non *dà* permessi, li toglie. Un file nuovo non nasce mai eseguibile: la `x` va aggiunta con `chmod`.

Il comando `umask` è un builtin della shell, perché deve cambiare la maschera della shell stessa, che poi passa ai processi figli. Il primo `0` di `0022` si riferisce ai bit speciali.

## `touch` non ricrea

`touch` (letteralmente «toccare») è nato per aggiornare le date di un file: per esempio per far credere a `make` che un sorgente sia stato modificato. La creazione è un effetto secondario:

- se il file non esiste, lo apre con `O_CREAT` e il modo `0666`, a cui il kernel toglie la umask;
- se il file esiste già, chiama soltanto `utimensat()`, che aggiorna le date di accesso e di modifica. **Non tocca né i permessi né il contenuto.**

Trappola vista nello step 7: dopo `touch foo.log`, un `ls -l` mostrava già `-rwxr--r--`, perché il file era rimasto da una prova precedente. Per verificarlo: `stat foo.log` (righe `Birth`, `Modify`, `Change`).

## `chmod`: cambiare il mode

`chmod` sta per *change mode*. Accetta due forme:

- **simbolica:** `chmod u+rwx file`. Indica chi (`u`, `g`, `o`, `a`), un'operazione (`+` aggiunge, `-` toglie, `=` imposta) e i bit. Lascia stare tutti gli altri bit.
- **ottale:** `chmod 744 file`. Imposta tutti i 9 bit in una volta.

Lo possono usare solo il proprietario del file e root.

## `chown` e `chgrp`: cambiare proprietario e gruppo

- `chown` (*change owner*): `chown utente:gruppo file`.
- `chgrp` (*change group*): `chgrp gruppo file`. Usa la stessa system call `chown()` e cambia solo il GID.

Le regole del kernel:

| Chi | Proprietario | Gruppo |
|---|---|---|
| root (capability `CAP_CHOWN`) | qualsiasi | qualsiasi |
| il proprietario, senza privilegi | **no** | solo verso un gruppo **di cui fa parte** |
| gli altri | no | no |

Se un utente qualsiasi potesse regalare i file ad altri, potrebbe consumare la loro quota disco oppure far passare un file come loro. Per questo, nello step 7, `chgrp foobar foo.log` lanciato da `remoto` ha dato `Operation not permitted`: `id` mostrava che `remoto` non è in `foobar`.

Per i gruppi si usano:
- `groupadd`, che aggiunge una riga a `/etc/group` e a `/etc/gshadow` (serve root);
- `id`, che mostra UID, GID primario e gruppi supplementari del processo corrente.
- `usermod -aG gruppo utente`, che aggiunge l'utente a un gruppo supplementare (`-a`, *append*: senza, `-G` sostituisce quelli che ha già; serve root).

Dopo `usermod -aG`, nello stesso terminale `chgrp` fallisce ancora. I gruppi sono **credenziali del processo**, tenute dal kernel: si leggono da `/etc/group` al login, e i processi figli le ereditano. Per averle aggiornate serve un nuovo login; `newgrp gruppo` apre una shell con quel gruppo senza uscire. Una nuova `bash` non basta, perché eredita i gruppi vecchi.

---

↑ [[mappa-comandi|Comandi]]
