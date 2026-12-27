## Terza review: si può unire dopo quattro correzioni

**Verdetto: sì, dopo correzioni precise (reperti 1-4).** La guardia sui dischi ha retto a tutti gli stati provati, ma `azzera` può ancora togliere da `/etc/fstab` la riga di `/boot`, e in due casi il kit cancella gli esercizi e scrive «Non ho toccato niente», o lascia lo studente bloccato su un errore che non è suo.

Esaminato `4de1cf7`. Banco: Rocky 9.9 e 9.8 in QEMU senza KVM, controller AHCI, disco di sistema da 20 GiB, tre dischi da 2 GiB «VBOX HARDDISK» con seriali diversi. Le correzioni proposte sono in `proposte.diff`, i log citati in `review-pr4-terza/log/`, sul branch `review/pr4-terza`.

### Reperti

| # | Gravità | Dove | Effetto | Come si riproduce | Correzione proposta |
|---|---|---|---|---|---|
| 1 | Alta | `prepara.sh:239-271` | `azzera` e `prepara` tolgono da fstab la riga di `/boot`. 6d63fd1 la salva solo se è identica a quella dell'inventario. Al riavvio `/boot` non è montata e gli aggiornamenti del kernel finiscono nella cartella vuota sotto. | Dopo l'inventario aggiungi `nodev` alla riga di `/boot`, copia la partizione con `dd` su D1, `prepara.sh azzera`. (`c03_boot.log`) | Non togliere una riga se il suo identificativo sta anche su un disco che non è un bersaglio. |
| 2 | Alta | `prepara.sh:377-405`, `3983` | Se sulla VM c'è già un utente `marco`, `prepara.sh 03 4` e `10 2` scrivono «Non ho toccato niente» dopo aver azzerato D1-D3 e lasciano `anna` e `luca` già creati. | `useradd marco`, `prepara.sh 01 3`, `prepara.sh 03 4`: esce con 3 e il disco della 01 3 è vuoto. (`g05_utente.log`) | Controllare i nomi in `requisiti`, prima di `azzera`. |
| 3 | Media | `prepara.sh:104` | Uno scenario interrotto non lascia traccia: `dischi --rifai` è accettato e mette gli utenti del kit nella fotografia di base. Da lì `azzera` non li toglie più e la 03 4 è rifiutata per sempre. | Ctrl-C durante `prepara.sh 03 4`, `dischi --rifai`, `azzera`, `prepara.sh 03 4`. (`g05_utente.log`) | Segnare lo scenario iniziato e rifiutare `--rifai` finché `azzera` non lo toglie. |
| 4 | Media | `verifica.sh:782` | 05 1: una soluzione giusta è bocciata. Il ticket non chiede GPT, ma il correttore accetta solo il tipo GPT di «Linux LVM» e non quello MBR. | 14 controlli su 15 con una tabella MBR. (`p05_1.log`) | Accettare tutti e due i tipi. |
| 5 | Bassa | `verifica.sh` `p_04_3` | 04 3: passa anche chi perde in fstab la priorità della swap sulla partizione, che il ticket vuole «com'è, con priorità 10». Dopo un riavvio la priorità è un'altra. | (`p04_3.log`) | Controllare anche l'opzione in fstab, come fa la 04 1. |
| 6 | Bassa | `prepara.sh:1273` | 3bbfbb9 avvisa che un disco è occupato da un dispositivo device mapper estraneo, ma solo dopo aver smontato i dischi e tolto VG e righe di fstab. | `dmsetup create` su D3 con la 05 2 preparata, poi `azzera`. (`c06_occupato.log`) | Fare il controllo prima di qualsiasi scrittura. |
| 7 | Bassa | `prepara.sh:1861-1863`, `1295` | Una `/srv/progetti` dell'utente resta con gruppo e permessi del kit, e con un GID senza nome dopo `azzera`. Le cartelle vuote con il nome di un punto del kit vengono cancellate. | (`g05_utente.log`) | Fotografarle all'inventario e riportarle com'erano. |

[8 UUID clone g10; 9 g07; 10 g06; 11 g03 a secco; 12 SC2094]

### I 16 commit
[tabella breve o frase]

### Cosa ho provato

### Cosa non ho provato

### Da provare a mano in VirtualBox, dalla voce più rischiosa
