# Terza review della PR 4: stato

- Testa esaminata: 4de1cf7 (ccr-3fb0cb12-u6ejlf). Consegna: un solo commento sulla PR 4 e `proposte.diff`.
- Banco: QEMU 8.2 senza KVM (TCG, lento: ogni prepara 40-140 s), Rocky 9.9 (VM a, b, c) e 9.8 (z), checksum verificati.
- Script in `prove/` (casi in `prove/casi/`, soluzioni in `prove/SPOILER/`), esiti in `log/`.

## Fatto
- [x] Lettura del kit e di tutte le lezioni, prima delle review precedenti; poi il confronto
- [x] Banco acceso, inventario da terminale, istantanea «pulita»
- [x] Merge con main (525a594): pulito, CLAUDE.md, README e 00-home coerenti
- [x] shellcheck 0.11.0: due SC2094 in comune.sh, falso allarme
- [x] 9f401ab, 4de1cf7, a6c0c1f, 4d64338, 27e19cc, d1a0a36: difetto riprodotto prima, corretto dopo

## Reperti confermati in VM
- 05 1: soluzione giusta con MBR (tipo 8e) bocciata (log/p05_1.log)
- 6d63fd1 chiuso a metà: riga di /boot ritoccata dopo l'inventario, copia di /boot su un disco dedicato: azzera la toglie (log/c03_boot.log)

## In corso
- [ ] Casi g01-g09 (guardia e azzera), c06-c10 (commit), problemi 05-10, lezione 11 con riavvii sulla 9.8
- [ ] proposte.diff: scritte in un worktree, da collaudare (caso.sh con PROP=cartella)
- [ ] Lezioni 01, 05, 11 da studente
- [ ] Commento

## Aggiornamento 27 dicembre, 16:50 UTC

Reperti confermati in VM (gli appunti completi andranno nel commento):

- **R1** riga di `/boot` tolta da fstab se ritoccata dopo l'inventario e se una copia di /boot sta su un bersaglio (`log/c03_boot.log`).
- **R2** utente `marco` già presente: `prepara.sh 03 4` e `10 2` scrivono «Non ho toccato niente», poi azzerano D1-D3, escono con 3 e lasciano gli utenti di prova già creati (`log/g05_utente.log`).
- **R3** 05 1 con tabella MBR e tipo 8e bocciata 14/15 (`log/p05_1.log`).
- **R9bis** `/srv/progetti` dell'utente resta con gruppo e permessi del kit dopo azzera, con un GID orfano (1001); `/srv/app` e `/srv/web` vuote e già presenti vengono cancellate (`log/g05_utente.log`). Il caso con le cartelle già nell'inventario è `g11`.
- **R8** con un dm su D3, azzera smonta, toglie VG e righe di fstab e solo dopo si ferma con 1 (`log/c06_occupato.log`).
- Residuo minore di 4d64338: `/dev/VG/LV` swap con il VG spento resta in fstab, ma azzera avvisa (`log/c02*.log`).

Chiuso senza reperto: c04 («uscita 1» era della prova, che non risolve tutto il ticket; la soluzione completa passa 10/10 sulla 9.8), c05 (d1a0a36), g01 (guardia con VG a cavallo, disco staccato, VG dell'utente su /srv/dati).

Proposte: nel worktree `prop` dello scratchpad ci sono F1-F9 e F10 (cartelle dell'utente nei punti del kit). Le prove con `PROP=` sono in coda (log con suffisso `_prop`).
- **R7** `prepara.sh 03 4` interrotto, poi `dischi --rifai`: accettato con 0; dopo `azzera` restano anna, luca, marco e il gruppo sviluppo («non ha la forma di un utente del kit») (`log/g05_utente.log`).
- **R12** 04 3: il ticket vuole la swap «com'è, con priorità 10», ma perdere `pri=10` in fstab passa 10/10 (`log/p04_3.log`). Proposta F11 in `verifica.sh`.
- Proposta F5 estesa: `alla_fine` parla anche con i codici 2-4 usciti da un comando e non dal kit.
- Bozza del commento: `commento_bozza.md`. Restano da inserire gli esiti di g10 (cloni), g07 (riga dell'utente su /srv/backup), g06 (errori a metà), g03 (a secco), c07-c10, lez11, riavvii sulla 9.8 e le prove delle proposte (`*_prop.log`).
- Scritture dirette (senza `fai`): elenco in `log/scritture_dirette.txt`; quelle fuori da un controllo su A_SECCO sono inventario, file temporanei e funzioni chiamate solo dentro un controllo. Eccezioni: il file PID e `losetup` in `ricollega_loop` (F7).

## Esiti alle 17:05 UTC

- bbce48a: prima riprodotto (dopo l'interruzione firewalld e crond restavano disabilitati), PR corretta (`log/c07_foto_interrotta.log`).
- 407954d: prima riprodotto, PR corretta (`c10`, parte sulla 01 4).
- g02 (clone di un disco del kit collegato con lo scenario in piedi): rifiuto con 3 e nessun settore scritto sul clone, ma il messaggio dice «righe tue» di una riga scritta dal kit. Il caso con il clone ricollegato dopo azzera è `g10`, in coda.
- g04 (inventario rovinato): nessuna scrittura fuori dai bersagli nei casi letti. `azzera` con un bersaglio che non si legge azzera gli altri ed esce con 0 senza dirlo (minore).
- Correttori sulla 9.8: 01 1 (2 giuste, 2 ingenue), 05 3 (1 e 1), 04 3 (vedi R12), 03 4 (2 e 3), 05 2: esiti attesi tranne R12.
- 75463e4, b0afe31, 711a424, 9b0cc8c (parte 05 2): prima riprodotto, PR corretta (`c08`, `c10`). La parte 11 1 di 9b0cc8c si prova in fondo a `lez11`.
- **R13** (bassa) stesso disco su due righe dell'inventario: `azzera` appeso su `lsblk` (util-linux 2.37.4 va in ciclo infinito con un argomento ripetuto). Solo con il file modificato a mano. F12 in `tutti_i_bersagli`.
- Proposte provate: F1 (05 1, `p05_1_prop.log`: MBR e GPT 16/16, ingenua bocciata).

## Esiti alle 17:36 UTC

- **R5** confermato: riga di fstab dell'utente su `/srv/backup` (nofail, disco scollegato), già all'inventario: `prepara.sh 01 1` la toglie (`log/g07_fstab_utente.log`). Media. F3 la copre, prova in coda.
- 4ca26b6 e 3855c5a: prima riprodotto, PR corretta (`log/c09_correttori.log`). Con questi, dei 16 commit manca solo la parte 11 1 di 9b0cc8c.
- g08 (LANG=it_IT.UTF-8 su sei problemi): nessun difetto.
- F11 provata (`log/p04_3_prop.log`): giuste 11/11, ingenue bocciate, compresa quella che perde la priorità.
- s01: 01 2 con fdisk interattivo 20/20; pulizia 23/24 per un limite della mia prova (tabella riletta con il disco ancora aperto), da rifare con un'attesa.
- lez11 sulla 9.8: kernel panic, reset, menu con Esc e scelta del kernel buono (`log/lez11_menu_grub*.png`); il resto in corso.

## Esiti alle 18:00 UTC

- F3 provata su c03 (`log/c03_boot_prop.log`): la riga di /boot ritoccata resta, con azzera e con 01 1. F9 provata su g02 (`g02_uuid_doppi_prop`): rifiuto con il messaggio giusto.
- lez11 sulla 9.8 (`log/lez11_z.log`): panic, reset, menu, emergency, riparazione, riavvio finale. 57/58: l'unico NO è **R14** (basso): `cambiati_dopo_avvio` (`verifica.sh:1684`) scambia per una modifica dello studente quella che `man-db-restart-cache-update.service` fa da sé all'avvio, se il riavvio prima ha interrotto l'indice di man. F13. Il correttore di prima-9b0cc8c si interrompe a metà: difetto riprodotto, PR corretta. Tutti i 16 commit sono coperti.
- **R6** confermato (g06): mkfs/sfdisk/useradd che escono con 1, 3 o 4 a metà scenario danno solo il loro messaggio, e il 3 si legge «rifiutato, non ho toccato niente» con i dischi già azzerati. Bassa. F5.
- g03c (a secco, 04 3 - 06 3 e azzera): nessuna scrittura del kit; i 3 settori su sdb sono del filesystem XFS montato dallo scenario di partenza, non aumentano nei giri seguenti.
- In coda: g13 (tracce di --a-secco in /run e sui loop), lez11 con le proposte su b (9.9), g01 con le proposte.

## Esiti alle 18:15 UTC

- g10, primo caso (04 2, clone ricollegato dopo azzera, tre giri): il kit monta il suo disco, zero settori scritti sul clone, file del clone identici. In corso 07 3 e 08 2.
- g03d (a secco, 02 3 - 04 pulizia, azzera): nessuna scrittura.
- 07 4 sulla 9.8 con riavvio: 17/17.
- g06, disco di sistema pieno: fstab non si rovina, azzera torna allo stato di prima.
- F9 provata su g02: quattro casi su quattro con il messaggio giusto e zero settori sul clone.

## Esiti alle 18:36 UTC

- Proposte provate: F2 (utenti omonimi), F6 (--rifai dopo un'interruzione), F3 parte «disco scollegato» (g07), F10 (cartelle, g11). Tutte nei log `*_prop`.
- g10: 07 3 e i primi due giri della 08 2 senza un settore scritto sul clone. R4 scende a rischio teorico (il kit monta per UUID subito dopo mkfs, e conta sul fatto che udev abbia già spostato il link).
- 08 4 sulla 9.8 con riavvio: 8/8. 08 3: 8/9, ma il NO è giusto: nel banco (immagine cloud) manca `GRUB_CMDLINE_LINUX` e la mia soluzione non toccava `GRUB_CMDLINE_LINUX_DEFAULT`. Rifatta in `08_3_g_grubby2`, in coda su a.
- g03b (a secco, 06 2 - 09 1): nessuna scrittura finora.

## Esiti alle 18:55 UTC

- **g10 chiuso** (04 2, 07 3, 08 2, tre giri l'uno): il kit monta sempre il suo disco, zero settori scritti sul clone, file del clone identici. Nessun reperto.
- **F9 scartata**: risolveva un rischio che la prova non conferma, e faceva rifiutare `azzera` quando è collegato un clone, caso che oggi funziona. Tolta da `prop`; i log `*_con_F9` e `g10_clone_dopo_prop_con_F9.log` sono della versione scartata. Resta l'osservazione sul messaggio «righe tue».
- g11 senza proposte: `/srv/app`, `/srv/dati`, `/srv/web` vuote dell'utente cancellate, `/srv/progetti` resta 2770 con GID orfano (R8). Con F10 tutto torna com'era.
- 09 4 sulla 9.8 con riavvio: 11/11. 08 3 (g_grubby2) sulla 9.9: 9/9.
- 06 3: g_backup 7/7, i_reduce bocciata 6 su 7 per il motivo giusto; g_vgck bocciata: da capire se ha torto la mia soluzione (rifaccio con l'output intero, in coda su a).
- In coda su a: 06 3, g02 e c03 con le proposte senza F9.

## Esiti alle 19:05 UTC

- A secco chiuso: tutti i 50 scenari e gli `azzera` (g03a, g03c, g03d, g03b), zero settori scritti sui bersagli. Le differenze nelle impronte sono dell'impronta stessa (rpm, semanage) o di setroubleshoot.
- g09: copia del PV di sistema su D1: azzera e 05 1 non toccano il VG rocky. VG `vgdati` dell'utente su un quarto disco: 05 2 azzera D1-D2 e poi `vgcreate` esce con 3, senza spiegazione (è R10 senza programmi finti). Sul disco dell'utente +70 e +37 settori con XFS montato: g14 stabilisce se è il kit o XFS.
- 06 3: g_vgck era sbagliata (sintassi di pvcreate). Il correttore ha ragione. 07 1 (2 giuste, 2 ingenue) e 07 2 (1 giusta, 2 ingenue): esiti attesi. 01 pulizia 24/24.

## Esiti alle 19:18 UTC

- F4 provata (`c06_occupato_prop`): con un dm estraneo su D3 azzera rifiuta e VG, montaggio e riga di fstab della 05 2 restano. F5 provata su mkfs.xfs con 1, 3, 4, 5 (`g06_errore_a_meta_prop`, in corso): sempre «Mi sono fermato a metà» e uscita 1.
- g02 con le proposte senza F9: stessi esiti della PR, zero settori sul clone.
- 07 3, 08 1, 10 2: giuste piene, ingenue bocciate per il motivo giusto. 01 pulizia 24/24, `man -k` pieno dopo l'indice.
- In corso o in coda: lez11 PROP (b), c03 e g14 (a), r01, g12, g13, g01 (c), 10 3 e seguenti (z).

## Esiti alle 19:50 UTC

- **g14 chiude il dubbio di g09**: disco dell'utente in sola lettura, 05 2 e azzera non ci scrivono un settore e l'sha256 dell'intero disco è identico; senza lanciare il kit, con XFS montato in scrittura, il contatore cresce da solo di 70 e passa settori. L'invariante «nessuna scrittura fuori inventario» regge in tutti gli stati provati.
- F5 provata del tutto (g06 PROP: mkfs, sfdisk, useradd con 1, 3, 4, 5).
- lez11 con le proposte sulla 9.9: 58/58 (F13 provata; il correttore senza F13, nello stesso stato, dà ancora il NO).
- 09 1: esiti attesi. 10 3: g_ricca 19/19, i_aperta bocciata; g_zona 18/19, da capire (rifaccio con l'output intero su a).
- Aggiunte prove per 02 1, 02 3, 02 4, 03 1, 03 2, 03 3, 06 1, 09 3 (a e b) e 08 2 dal menu di GRUB (`prove/lez08_2.sh`, b).
- In coda: r01 PROP (c); g13, g12, g01 (a, b); 10 1, 10 4, 09 2, 06 2, 04 1, 04 2, 02 2 e quattro ingenue con riavvio (z).

## Esiti alle 19:56 UTC

- F12 provata (g12 PROP: disco doppio nell'inventario, azzera finisce). g01 con le proposte: stessi rifiuti della PR, zero scritture sul disco estraneo; i settori in più con vgsuo montato sono di XFS (vedi g14).
- g13 sulla PR: unica traccia di --a-secco è `/run/lab-linux.pid`, vuoto. F7 in coda.
- 10 1: esiti attesi. 10 3 g_zona: la mia soluzione usava opzioni di firewall-cmd incompatibili; corretta e in coda su b.
- **Sospetto R15** (da g13): inventario `--loop` e macchina riavviata: `prepara.sh NN P` si ferma in `requisiti` («D1 non è collegato») perché `ricollega_loop` gira solo dentro azzera e verifica. g15 lo prova (a), F15 lo corregge chiamando `ricollega_loop` prima di `requisiti`. Bassa: le lezioni non usano --loop.

## Esiti alle 20:02 UTC

- F7 provata: con le proposte `--a-secco` non lascia nemmeno il file PID.
- 02 1, 02 3, 02 4, 03 3, 10 4: giuste piene, ingenue bocciate per il motivo giusto.
- 09 2: la mia «giusta» cadeva nella trappola del problema (ordine dei drop-in): ribattezzata ingenua, bocciata per il motivo giusto. La giusta vera è in coda su b.
- r01 PROP in corso: 03 4, 05 pulizia, 06 3, 08 4, 09 1, 10 2 si preparano (uscita 0).

## Esiti alle 20:15 UTC

- 03 1, 03 2, 04 1, 04 2, 06 1, 06 2 (due giuste diverse), 09 3: esiti attesi, nessun difetto nei correttori.
- lez08_2: primo tentativo fallito per colpa mia (Esc premuto prima che GRUB partisse); ora aspetta «Restarting system» sulla seriale. Rilanciata in fondo alla coda di b.
- r01 PROP: tutti gli scenari preparati con uscita 0, manca il confronto finale delle impronte.

## Esiti alle 20:32 UTC

- **r01 PROP superata**: otto scenari (03 4, 05 pulizia, 06 3, 08 4, 09 1, 10 2, 11 1, 11 pulizia) preparati, bocciati allo stato di partenza, azzera uscita 0, nessun residuo del kit. Unica differenza da spiegare: `local-fs.target` inattivo dopo azzera. g16 stabilisce se è systemd (umount di una riga di fstab), PR o proposte.
- **R15** confermato (g15): con `--loop`, dopo un riavvio `prepara.sh NN P` esce con 2 («D1 non è collegato»); `azzera` ricollega. F15 provata.
- 02 2, 09 2 (g_ultimo 10/10), 10 3 (g_zona 19/19): esiti attesi. 08 3 ingenua sulla 9.8: bocciata 7/9 per il motivo giusto.
- `proposte.diff` generato: si applica a 4de1cf7, bash -n e shellcheck 0.11.0 puliti. In coda le prove sulla versione definitiva: g13, g05, c03 (c), g07, g11, g16 (a). Poi 01 2 (c) e 05 4 (a) con le ingenue.
- Manca: lez08_2 (b), ingenue 08 4, 07 4, 09 4 con riavvio (z).

## Esiti alle 20:45 UTC

- **08 2 dal menu di GRUB sulla 9.9: 16/16.** Dopo il riavvio i dischi hanno cambiato nome (D1 = /dev/sda, sistema altrove): azzera ha lavorato sui tre seriali giusti e il sistema è intatto.
- 08 4 ingenua sulla 9.8: bocciata 6/8. Versione definitiva del diff: g13, g05, g07, g11 confermate.
- g16: con 01 1, 03 2, 05 2, 07 3 `local-fs.target` resta attivo; un umount qualsiasi non lo spegne (la mia ipotesi era sbagliata). L'orario in r01 cade nella 06 3: g17 lo prova sul kit della PR (b).

## Esiti alle 20:53 UTC

- c03 con la versione definitiva: fstab intatto in tutti i casi. 01 2: g_sfdisk 20/20, ingenua 16/20. Con riavvio sulla 9.8: 07 4 ingenua 15/17, 09 4 ingenua 6/11, bocciate per il motivo giusto. La coda di z è finita.
- g17: sul kit della PR 05 pulizia e 06 3 non spengono local-fs.target. g18 ripete tre volte la sequenza di r01: PR su b, proposte su c.
- Manca solo 05 4 (a) e g18, poi si pubblica.
