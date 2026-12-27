## Terza review: si può unire dopo cinque correzioni

**Verdetto: sì, dopo correzioni precise (reperti 1-5).** La guardia sui dischi ha retto a tutti gli stati provati, ma `azzera` può ancora togliere da `/etc/fstab` righe che non sono del kit, compresa quella di `/boot`; in un caso il kit cancella i dischi dedicati e scrive «Non ho toccato niente».

Ho esaminato `4de1cf7`. Banco: Rocky 9.9 e 9.8 in QEMU senza KVM, controller AHCI, disco di sistema da 20 GiB e tre dischi da 2 GiB «VBOX HARDDISK» con seriali diversi. Log, casi di prova e `proposte.diff` sono sul branch [`review/pr4-terza`](https://github.com/DMGiulioRomano/formazione_sou/tree/review/pr4-terza/review-pr4-terza).

### Reperti

| # | Gravità | Dove | Effetto | Come si riproduce | Correzione proposta |
|---|---|---|---|---|---|
| 1 | Alta | `prepara.sh:239-271` | `azzera` e ogni `prepara` tolgono da fstab la riga di `/boot`. 6d63fd1 la salva solo se è identica a quella dell'inventario. Al riavvio `/boot` non è montata e un aggiornamento del kernel scrive nella cartella vuota sotto. | Dopo l'inventario aggiungi `nodev` alla riga di `/boot`, copia la partizione su D1 con `dd`, lancia `prepara.sh azzera`. Log `c03_boot` | Non togliere una riga se lo stesso identificativo sta anche su un disco che non è un bersaglio |
| 2 | Alta | `prepara.sh:377-405`, `3983` | Se nella VM c'è già un utente `marco`, `prepara.sh 03 4` e `10 2` azzerano D1-D3, poi scrivono «Non ho toccato niente» ed escono con 3. `anna` e `luca` restano creati. | `useradd marco`, `prepara.sh 01 3`, `prepara.sh 03 4`: il disco della 01 3 è vuoto. Log `g05_utente` | Controllare i nomi in `requisiti`, prima di `azzera` |
| 3 | Media | `prepara.sh:267`, `219-231` | Una riga dell'utente su un punto del kit, con il disco scollegato (un USB `nofail` su `/srv/backup`), viene tolta da fstab anche se c'era già all'inventario. | Aggiungi la riga, rifai l'inventario, `prepara.sh 01 1`. Log `g07_fstab_utente` | Rifiutare come per le altre righe dell'utente su quei punti |
| 4 | Media | `prepara.sh:104` | Uno scenario interrotto non lascia traccia: `dischi --rifai` è accettato e gli utenti del kit entrano nella fotografia di base. `azzera` non li toglie più e la 03 4 è rifiutata («esiste già un gruppo sviluppo che non è del kit») finché non li si elimina a mano. | Interrompi `prepara.sh 03 4` dopo la creazione degli utenti, poi `dischi --rifai`, `azzera`, `prepara.sh 03 4`. Log `g05_utente` | Segnare lo scenario iniziato e rifiutare `--rifai` finché `azzera` non lo toglie |
| 5 | Media | `verifica.sh:782` | 05 1 boccia una soluzione giusta: il ticket non chiede GPT, il correttore sì. | 14 controlli su 15 con una tabella MBR. Log `p05_1` | Accettare il tipo «Linux LVM» di entrambe le tabelle |
| 6 | Bassa | `verifica.sh`, `p_04_3` | 04 3 promuove chi perde in fstab la priorità 10 della swap sulla partizione, che il ticket vuole «com'è». | Log `p04_3` | Controllare l'opzione in fstab, come fa la 04 1 |
| 7 | Bassa | `prepara.sh:1271-1276` | 3bbfbb9 dice che cosa tiene occupato un disco, ma solo dopo aver smontato, tolto i VG e le righe di fstab. | Con la 05 2 preparata, un `dmsetup create` su D3 e `azzera`. Log `c06_occupato` | Spostare il controllo prima di qualsiasi scrittura |
| 8 | Bassa | `prepara.sh:1861-1863`, `1295` | Una `/srv/progetti` dell'utente resta con gruppo e permessi del kit, e dopo `azzera` con un GID senza nome. Le cartelle vuote con il nome di un punto del kit vengono cancellate. | Log `g05_utente` | Fotografarle all'inventario e riportarle com'erano |
| 9 | Bassa | `lib/comune.sh:136` | Se l'inventario cita due volte lo stesso disco (solo ritoccandolo a mano), `azzera` non finisce mai: `lsblk` di util-linux 2.37.4 entra in un ciclo infinito. | `lsblk -nrpo NAME,TYPE /dev/sdb /dev/sdb`. Log `g04_inventario_rovinato` | Togliere i doppioni in `tutti_i_bersagli` |
| 10 | Bassa | `prepara.sh`, `alla_fine` | Se un programma chiamato dal kit fallisce a metà scenario con 1, 3 o 4, il kit esce con quel codice e senza spiegare. Per il kit 3 vuol dire «rifiutato, non ho toccato niente», ma i dischi sono già azzerati. | Un VG tuo che si chiama `vgdati` su un quarto disco, poi `prepara.sh 05 2`: D1 e D2 azzerati, uscita 3. Log `g09_cloni_lvm`, `g06_errore_a_meta` | Scrivere «Mi sono fermato a metà» per ogni uscita che il kit non ha già spiegato |
| 11 | Bassa | `verifica.sh:1684` | Dopo il riavvio finale la 11 1 può dare un NO a chi non ha toccato niente: all'avvio `man-db-restart-cache-update.service` si disabilita da solo e cambia `multi-user.target.wants`. Succede se il riavvio precedente ha interrotto l'indice di `man`; riavviando ancora passa. | Lezione 11 sulla 9.8: 57 controlli su 58. Log `lez11_z` | Escludere la data di quella cartella, non i link che contiene |

[ATTESA: g13 tracce a secco; g14 chi scrive]

**shellcheck.** Con la 0.11.0 i due SC2094 (`lib/comune.sh:90` e `97`) sono falsi allarmi: il file si legge e si scrive sotto lo stesso `flock`, e `9>>` lo apre senza svuotarlo. La frase «shellcheck è pulito» nella descrizione però è falsa con quella versione: basta un `disable` motivato, incluso nel diff.

### I 16 commit

In tutti e 16 il difetto si riproduce sul commit precedente e, nel caso descritto dal messaggio, sparisce con la correzione. Due sono chiusi a metà: 6d63fd1 (reperto 1) e 3bbfbb9 (reperto 7). 4d64338 lascia un residuo: con il VG spento, una swap scritta come `/dev/VG/LV` resta in fstab, e `azzera` lo segnala.

### Cosa ho provato

### Cosa non ho provato

### Da provare a mano in VirtualBox, dalla voce più rischiosa
