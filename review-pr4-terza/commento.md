## Terza review: si può unire dopo cinque correzioni

**Verdetto: sì, dopo correzioni precise (reperti 1-5).** La guardia sui dischi ha retto in tutti gli stati provati. `azzera` però può ancora togliere da `/etc/fstab` righe che non sono del kit, compresa quella di `/boot`, e in un caso `prepara.sh` cancella i dischi dedicati e scrive «Non ho toccato niente».

Ho esaminato `4de1cf7`. Banco: Rocky 9.9 e 9.8 in QEMU senza KVM, controller AHCI, disco di sistema da 20 GiB e tre dischi da 2 GiB «VBOX HARDDISK» con seriali diversi. Log, script di prova e [`proposte.diff`](https://github.com/DMGiulioRomano/formazione_sou/blob/review/pr4-terza/review-pr4-terza/proposte.diff) sono sul branch [`review/pr4-terza`](https://github.com/DMGiulioRomano/formazione_sou/tree/review/pr4-terza/review-pr4-terza). **Le cartelle `prove/SPOILER/` e `log/SPOILER/` contengono le soluzioni dei problemi: chi li deve ancora risolvere non le apra.**

### Reperti

Per unire bastano le correzioni dei primi cinque; `proposte.diff` le contiene tutte e dodici. Ogni reperto è riprodotto in VM. I log citati stanno nella cartella `log/` del branch.

| # | Gravità | Dove | Effetto | Come si riproduce | Correzione proposta |
|---|---|---|---|---|---|
| 1 | Alta | `prepara.sh:233-271` | Se una copia di `/boot` sta su un disco dedicato, `azzera` e ogni `prepara` tolgono da fstab la riga di `/boot`. 6d63fd1 la salva solo se è identica a quella dell'inventario. Dopo il riavvio `/boot` non è montata: un kernel nuovo finirebbe nella cartella vuota sotto. | Dopo l'inventario aggiungi un'opzione alla riga di `/boot`, copia la partizione su D1 con `dd`, lancia `prepara.sh azzera`, riavvia. Log `c03_boot`, `c03_boot_riavvio` | Non togliere una riga se lo stesso identificativo sta anche su un disco che non è un bersaglio |
| 2 | Alta | `prepara.sh:377-405`, `3983` | Se nella VM c'è già un utente `marco`, `prepara.sh 03 4` e `10 2` azzerano D1-D3, poi scrivono «Non ho toccato niente» ed escono con 3. Con la 03 4 restano creati anche `anna` e `luca`. | `useradd marco`, `prepara.sh 01 3`, `prepara.sh 03 4`: il disco della 01 3 è vuoto. Log `g05_utente` | Controllare i nomi in `requisiti`, prima di `azzera` |
| 3 | Media | `prepara.sh:196-231`, `267` | Una riga tua su un punto del kit, con il disco scollegato (un USB che monti su `/srv/backup`), sparisce da fstab anche se c'era già all'inventario. | Aggiungi la riga, rifai l'inventario, `prepara.sh 01 1`. Log `g07_fstab_utente` | Rifiutare, come per le altre righe tue su quei punti |
| 4 | Media | `prepara.sh:104` | Uno scenario interrotto non lascia traccia: `dischi --rifai` è accettato e gli utenti del kit entrano nella fotografia di base. `azzera` non li toglie più, e la 03 4 è rifiutata («esiste già un gruppo sviluppo che non è del kit») finché non li elimini a mano. | Interrompi `prepara.sh 03 4` (segnale TERM) dopo la creazione degli utenti, poi `dischi --rifai`, `azzera`, `prepara.sh 03 4`. Log `g05_utente` | Segnare lo scenario iniziato e rifiutare `--rifai` finché `azzera` non lo toglie |
| 5 | Media | `verifica.sh:782` | 05 1 boccia una soluzione giusta: il ticket non chiede GPT, il correttore sì. | 14 controlli su 15 con una tabella MBR. Log `SPOILER/p05_1` | Accettare il tipo «Linux LVM» di entrambe le tabelle |
| 6 | Bassa | `verifica.sh:755` | 04 3 promuove chi perde in fstab la priorità della swap sulla partizione. Il ticket la vuole «com'è, con priorità 10». | Togliere la priorità dalla riga di fstab a problema risolto: 10 controlli su 10. Log `SPOILER/p04_3` | Controllare l'opzione in fstab, come fa la 04 1 |
| 7 | Bassa | `prepara.sh:1271-1276` | 3bbfbb9 dice che cosa tiene occupato un disco, ma solo dopo aver smontato, tolto i VG e le righe di fstab. | Con la 05 2 preparata, un `dmsetup create` su D3 e `azzera`. Log `c06_occupato` | Spostare il controllo prima di qualsiasi scrittura |
| 8 | Bassa | `prepara.sh:1861-1863`, `1295` | Una tua `/srv/progetti` resta con gruppo e permessi del kit, e dopo `azzera` con un GID senza nome. Le cartelle vuote con il nome di un punto del kit vengono cancellate. | Crea `/srv/progetti` con un tuo file, `prepara.sh 03 4`, `azzera`. Log `g05_utente`, `g11_cartelle` | Fotografarle all'inventario e riportarle com'erano (quelle nate dopo l'inventario restano scoperte) |
| 9 | Bassa | `prepara.sh:32-37` | Se un comando fallisce a metà scenario con 1, 3 o 4, il kit esce con quel codice e non spiega niente. Per il kit 3 vuol dire «rifiutato, non ho toccato niente», ma i dischi sono già azzerati. | Un tuo VG `vgdati` su un quarto disco, fuori dall'inventario e non ancora visto da LVM, poi `prepara.sh 05 2`. Log `g14_vg_omonimo`, `g06_errore_a_meta` | Scrivere «Mi sono fermato a metà» per ogni uscita che il kit non ha già spiegato |
| 10 | Bassa | `verifica.sh:1684` | Dopo il riavvio finale la 11 1 può dare un NO a chi non ha toccato niente: all'avvio `man-db-restart-cache-update.service` si disabilita da solo e cambia `multi-user.target.wants`. Succede se il riavvio precedente ha interrotto l'indice di `man`. | Lezione 11 dall'inizio alla fine, con un riavvio subito dopo aver installato i pacchetti: 57 controlli su 58. Log `SPOILER/lez11_z` | Ignorare la data di quella cartella, non i link che contiene |
| 11 | Bassa | `prepara.sh:4019` | Con l'inventario `--loop`, dopo un riavvio `prepara.sh 01 1` si ferma con «D1 non è collegato: ricollegalo», e non dice che basta `azzera`. Le lezioni non usano `--loop`. | `dischi --rifai --loop`, `losetup -D`, `prepara.sh 01 1`. Log `g15_loop_riavvio` | Ricollegare i loop prima dei requisiti |
| 12 | Bassa | `lib/comune.sh:136` | Se l'inventario cita due volte lo stesso disco (può succedere solo ritoccandolo a mano), `azzera` non finisce mai: `lsblk` di util-linux 2.37.4 entra in un ciclo infinito. | `lsblk -nrpo NAME,TYPE /dev/sdb /dev/sdb`. Log `g04_inventario_rovinato` | Togliere i doppioni in `tutti_i_bersagli` |

**`--a-secco`.** Su 50 scenari e su `azzera` non scrive niente sui dischi dedicati né fra i file di sistema confrontati. Lascia solo un file vuoto, `/run/lab-linux.pid`; il diff evita anche quello.

**«Tutte le scritture passano da qui».** Il commento su `fai` è falso. Ho controllato le scritture dirette una per una: quelle degli scenari stanno dentro un controllo su `A_SECCO`, e ogni `mkfs`, `mkswap` e `sfdisk` lavora su un dispositivo passato da `ammesso` o creato in quel momento dal kit. Elenco in `scritture_dirette.txt`; il diff corregge il commento.

**shellcheck.** Con la 0.11.0 i due SC2094 (`lib/comune.sh:90` e `97`) sono falsi allarmi: il file si legge e si scrive sotto lo stesso `flock`, e `9>>` lo apre senza svuotarlo. La frase «shellcheck è pulito» nella descrizione con quella versione non è vera. Basta un `disable` motivato, incluso nel diff.

**Minori, senza correzione nel diff.** Con uno scenario in piedi e un clone del suo disco collegato, il kit rifiuta senza scrivere, ma chiama «righe tue» una riga che ha scritto lui (log `g02_uuid_doppi`). Con una riga illeggibile nell'inventario `azzera` pulisce gli altri dischi ed esce con 0 senza dirlo (log `g04_inventario_rovinato`). **Non riprodotto**, ricavato dalla lettura: nella lezione 10 la mancanza di un pacchetto e SELinux spento fermano il kit dopo `azzera` (`prepara.sh:2964-2976`), quindi a dischi già vuoti; lo stesso vale per il controllo iniziale della 05 4 (`2136-2141`).

### I 16 commit

In tutti e 16 il difetto si riproduce sul commit precedente e, nel caso descritto dal messaggio, sparisce con la correzione. Due sono chiusi a metà: 6d63fd1 (reperto 1) e 3bbfbb9 (reperto 7). 4d64338 lascia un residuo: con il VG spento, una swap scritta come `/dev/VG/LV` resta in fstab, e `azzera` lo segnala.

### Cosa ho provato

- **Guardia:** VG a cavallo fra un disco dedicato e uno estraneo, disco estraneo staccato, inventario rovinato, copia del PV di sistema su D1, clone di un disco del kit collegato prima e dopo `azzera`, VG tuo montato su un punto del kit. Nessuna scrittura del kit fuori dai bersagli, misurata sui settori scritti e, dove il disco non era montato in scrittura, sull'impronta del contenuto.
- **Correttori:** tutti e 39 i problemi con almeno una soluzione giusta, 37 anche con una ingenua. Restano senza ingenua 08 2 e 11 1, che ho risolto solo per la strada della lezione. Per 05 1 e 04 3 vedi i reperti 5 e 6; negli altri le giuste passano e le ingenue sono bocciate per il motivo giusto.
- **Riavvii:** 07 4, 08 4 e 09 4 sulla 9.8; 08 3 sulla 9.9 (sulla 9.8 solo la soluzione ingenua); 08 2 dal menu di GRUB sulla 9.9; lezione 11 completa sulla 9.8 e, con le correzioni, sulla 9.9, dal blocco al riavvio di prova finale, con il menu di GRUB scelto da tastiera.
- **Lezioni:** i passi di «Preparare la macchina» dentro la VM (pacchetti e inventario); 01, 05 e 11 seguite dall'inizio alla fine con i soli comandi scritti lì. Nessun blocco, e nessuna affermazione falsa fra quelle verificate su man e documentazione Red Hat. Un solo passaggio implicito: `laboratorio-installazione-rocky.md` avvia la VM con `--type headless`, mentre 07, 08, 10 e 11 chiedono la finestra e non dicono di riavviarla senza quell'opzione.
- **Lingua italiana:** sei scenari con `it_IT.UTF-8`, stessi esiti.
- **Merge con `main` (3f6d1be):** pulito. L'unico file toccato da entrambi è `CLAUDE.md`; con `README.md` e `00-home.md` resta coerente.
- **`proposte.diff`:** si applica a `4de1cf7`, shellcheck 0.11.0 esce con 0. Ogni correzione è provata sul caso del suo reperto; poi otto scenari di sette lezioni preparati, verificati e azzerati senza residui del kit. In quel giro `local-fs.target` è risultato inattivo una volta. Non si è ripetuto in tre giri con le correzioni e tre senza, e non ne conosco la causa.

### Cosa non ho provato

- VirtualBox: tutto il banco è QEMU, con un'immagine cloud portata allo stato di un'installazione da ISO.
- Nove delle undici pulizie con una soluzione (fatte solo 01 e 05). Preparate tutte a secco.
- La parte di «Preparare la macchina» che si fa in VirtualBox: creazione dei dischi e snapshot.
- Le lezioni 02-04 e 06-10 come testo, dall'inizio alla fine: ne ho usato i ticket.
- Lo spegnimento forzato durante `azzera` e un disco dedicato che si guasta davvero.

### Da provare a mano in VirtualBox, dalla voce più rischiosa

1. Snapshot della VM con i tre dischi collegati, poi `prepara.sh dischi`: i tre seriali devono essere quelli dei dischi da 2 GiB, mai quello del disco di sistema.
2. 11 1 completa dalla finestra: il blocco, Macchina → Reset, il menu con Esc, emergency mode, il riavvio di prova, `verifica.sh 11 1`.
3. `azzera` dopo una lezione 10 e una 11, lanciato via SSH: la sessione deve restare viva; poi riavvio e confronto di `/etc/fstab`, `/boot/loader/entries` e `firewall-cmd --list-all` con quelli di prima.
4. 07 4: emergency mode con la password di root dalla finestra, senza rete.
5. 08 2: modificare una voce del menu di GRUB con la tastiera italiana. Se GRUB legge i tasti come su una tastiera americana, alcuni simboli stanno altrove, e la lezione non lo dice.
6. 10 1: dal Mac, l'inoltro di una porta verso la 80 della VM.
7. Ripristino dello snapshot: devono tornare indietro anche i tre dischi.

---
_Generated by [Claude Code](https://claude.ai/code)_
