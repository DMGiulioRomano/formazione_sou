# Revisione della PR #4: avanzamento

File di lavoro, da togliere nel lotto 9. Tiene il conto dei findings della review della PR #4, un lotto per sessione.

**Fonti.** Review 6072098847 (1/4: giudizio, G1-G15); commenti 7188988438 (2/4: M, m, s), 7189089072 (3/4: §2.6, problemi, §4.1 e §4.2), 7189225072 (4/4: esiti, appendici A, C, B10 e il diff delle correzioni). Le righe citate nella review (V:394, P:3400…) sono del commit b9d4b57.

**Stati.** `[ ]` da fare · `[x] <sha>` fatto · `[~]` proposta non collaudata · `[-] motivo` non si fa · `[?]` da decidere con lo studente, a fine lotto.

**Sigle di §4.** `F1`-`F28` sono le righe di §4.1 (affermazioni false) nell'ordine della tabella; `Q1`-`Q5` quelle di §4.2 (dubbie).

## Lotto 0: file di avanzamento

- [x] questo file

## Lotto 1: `azzera` tocca solo ciò che è del kit

- [x] 94a5da4 G9 — `azzera` cancellava configurazioni dell'utente fuori dalle lezioni che le usano. Fatti i punti 1 (parti riportate solo dopo un problema delle lezioni 07-11 che le usano; fotografie al primo prepara di quelle lezioni), 3 (copie in `/var/lib/lab-linux/copie/`) e 4 (L00). Collaudato sul banco
- [x] 6cd1717 ba210ae G7 — `azzera` poteva togliere dal file dei dispositivi di LVM la voce del PV di sistema (`DEVNAME` vecchio). Il collaudo ha trovato un errore nel diff della review (`losetup` con `set -e`), corretto in ba210ae. Collaudato anche il ramo `--deldev … --deviceidtype`
- [x] db8e600 ba210ae G1 — 01 4: il correttore faceva scrivere lo script dello studente su `/etc/hostname`, da root. Collaudato
- [x] 598d9b0 M23 — `pulisci_fstab` toglieva righe dell'utente su un punto del kit. Fatta la proposta: rifiuto con 3 se una riga altrui monta su un punto del kit; via le righe orfane. Collaudato
- [x] 598d9b0 M9 — `pulisci_fstab` toglieva righe `LABEL=` dell'utente uguali a meno delle maiuscole. Collaudato
- [-] G9, punto 2 — SELinux: togliere solo le differenze nei nomi che le lezioni usano, invece di `semanage import` di tutta la fotografia. Non si fa: le regole, le porte e i moduli che una soluzione aggiunge li sceglie lo studente (un'espressione delle etichette diversa, un'altra porta), e un ripristino per nomi li lascerebbe lì a falsare i problemi dopo, che è ciò che `azzera` deve evitare. Con i punti 1 e 3 l'import tocca solo le lezioni 10-11 e lascia una copia di ciò che toglie
- [x] 8372bdf b27e9ca M10 — `azzera` si fidava dei suoi file di stato. `kernel-finto` dal diff; `utenti-kit`, `file-kit`, `fstab-kit`, loop e `sysctl.d` dalla proposta. Collaudato

## Lotto 2: falsi positivi delle lezioni 01-04

- [x] 81a003d G2 — 01 1: un filesystem creato sulla partizione passava. Collaudato
- [x] 7ca5968 G3 — 01 4: tre casi del contratto non provati. Prove nuove: la sorgente con un secondo nome (secondo nodo nella gabbia), la destinazione al limite (401 MiB → 4) e appena sopra (402 MiB → 0), montata senza tabella e swap attiva (→ 3). Collaudato: le prime due bocciano le ingenue; le ultime due no, chi controlla le firme le prende già (restano come prove del contratto)
- [x] 943dd2b G4 — 02 2: la copia che perde date, proprietari e permessi passava. Messaggi 89:90, 0640/0600, date vecchie; manifest dei metadati al secondo. Collaudato
- [x] 2c6fe09 G5 — 04 P e 11 P: `swapoff -a` passava. Dal diff (`ricorda_per_la_pulizia`, `SWAP_SISTEMA`). Collaudato nella 04 P e, per la sola riga nuova, nella 11 P
- [x] 2c6fe09 G6 — pulizie: le firme dentro le vecchie partizioni non si vedevano. Dal diff (`INIZI_Dn`, `blkid -p -O`, `wipefs` per la GPT di riserva). Collaudato nelle pulizie 01, 07 e, per la sola riga nuova, 11. Resta un caso vicino, vedi le osservazioni del collaudo del lotto 2

## Lotto 3: falsi positivi 07-11 e residui che falsano le prove

- [x] 941e7a3 G10 — 07 4: `noauto` aggirava «niente nofail». Dal diff: il montaggio dev'essere richiesto da `local-fs.target`. Collaudato, con tre riavvii
- [x] db3f00a G11 — 08 1: chi riavviava la macchina o sshd passava. Dal diff: `BOOT_ID` e PID di sshd salvati alla preparazione. Collaudato
- [x] d1d3608 G12 — 10 3: firewalld acceso ma non abilitato passava. Dal diff, più `sonda_non_parte`, che dice «firewalld è spento» invece di «non riesco a preparare la rete di prova». Collaudato
- [x] 28c11ee G13 — 10 P e 11 P: «sempre enforcing» solo con `getenforce`. Dal diff: `enforcing`, e «anche dopo un riavvio» nei due ticket. Collaudato nella 10 P; la 11 P usa la stessa funzione e non l'ho rifatta
- [x] 9402339 G14 — 09 3: il report lasciato dalla prova del servizio sembrava il ricalcolo. Dal diff: `prova_report` toglie il suo report. Collaudato con l'orologio spostato da prima della preparazione, così il timer settimanale non scatta nel salto. La correzione più robusta della review (cercare nel journal chi ha scritto il report) non l'ho fatta: resta promosso solo chi lancia il servizio a mano fra le 22:30 e le 22:45
- [x] b476cbb G15 — 08 2: il soccorso lasciato in `/etc/default/grub` passava. Proposta della review: le voci si guardano con `chiede_soccorso` (ogni grafia), più una riga su `GRUB_CMDLINE_LINUX` e `GRUB_CMDLINE_LINUX_DEFAULT`. Collaudato, con un avvio vero in soccorso
- [x] 40b8d18 M27 — `azzera` non rimetteva la scheda nella sua zona quando la zona sta nel profilo di NetworkManager. Proposta della review: la fotografia salva la zona di ogni connessione attiva (`zone-nm`, presa anche se la fotografia di firewalld c'è già), `riporta_zone_nm` la rimette con `nmcli`. Collaudato
- [x] cb0927b M28 — 09 3: `azzera` non fermava il timer transitorio con una descrizione propria. Dal diff: `TriggeredBy`. Collaudato
- [x] 7870069 Residuo nuovo, non nella review: dopo una 07 4 con `x-systemd.automount`, `azzera` toglieva la riga ma lasciava attivo `srv-dati.automount`, e la `prepara` dopo montava il disco sopra l'autofs. Vedi il collaudo del lotto 3. Era M12, risolto nel lotto 5

## Lotto 4: falsi negativi

- [x] e5f070e G8 — 11 P: il file dei dispositivi di LVM era un requisito nascosto. Prima delle due proposte della review: il ticket e la lezione chiedono «LVM non deve più cercarli all'avvio», con le parole della 05 P, senza nominare il file. Il correttore non cambia
- [x] 43e8669 M1 — 01 4: chi usava `sgdisk` non passava, e l'ordine dei controlli era un requisito. Dal diff: `last-lba` con la riserva di 2048 settori; la «sorgente senza tabella» provata con una destinazione vuota. Collaudato
- [x] a0ef2eb M2 — 02 3: `sgdisk -e` bocciato con un messaggio falso. Dal diff: la GPT di riserva letta da `AlternateLBA`, e a parte l'area utilizzabile. Collaudato
- [x] a29e853 M3 — 03 1: due falsi negativi in fstab. Accettati `/dev/disk/by-uuid/` (`per_uuid`, anche nella 03 3, 03 4 e 04 1) e il tipo `auto`. Collaudato nella 03 1; le altre tre usano la stessa funzione e non le ho rifatte
- [x] 635116c M4 — 07 1: «al massimo 200 MiB» voleva dire esattamente 200. La dimensione è letta come la legge journald (`byte_journald`: base 1024, suffissi maiuscoli), sia nella configurazione sia nel limite annunciato. Collaudato
- [x] e5f070e M22 — 09 4: l'attesa attiva della rete era bocciata. Proposta della review: un `ExecStartPre` con `nm-online` o `systemd-networkd-wait-online`, che non ignora i fallimenti, vale come le dipendenze da `network-online.target`. Collaudato, con quattro riavvii
- [x] e5f070e, 944e164 M26 — 10 1: la 80 aperta con una regola ricca era bocciata. Proposta della review: `aperto` accetta una regola ricca senza sorgente per il servizio o la porta (`regole_per_tutti`), e l'impronta delle regole ricche, alla preparazione e alla verifica, salta quella del sito (`regole_tranne_sito`). Collaudato; la prima versione dell'impronta sbagliava sulla lista vuota, corretta in 944e164
- [x] e5f070e M29 — 11 1: la swap su LV scritta per UUID risultava «non scritta». Proposta della review: `sorgente_reale` passa da `realpath` anche ciò che trova `blkid`. Collaudato sulla funzione, non sull'11 1 intera
- Nota: e5f070e doveva contenere solo G8, ma per un mio `commit -a` ha preso anche le modifiche, non ancora collaudate, di M22, M26 e M29. Era già pushato e non si fa force-push: le ho collaudate dopo, e la correzione di M26 è in 944e164

## Lotto 5: altri medi

- [x] fa9acd3, b6a3230 M6 — `azzera` dalla shell di emergenza uccideva sé stesso e la shell. Fuori dal diff: `riaccendi` non avvia né riavvia unità in emergency mode, e lo dice; vale per crond, httpd e firewalld. Collaudato dalla console seriale; b6a3230 toglie il «riaccendo firewalld» stampato prima del rinvio
- [x] 5583907 M7 — 06 3: un riavvio a metà portava in emergency mode senza preavviso. Seconda proposta della review: il ticket e la lezione dicono di non riavviare finché `vgdati` non è intero, e il percorso chiede la password di root dalla 06. Lo scenario non cambia: con `nofail` il riavvio non insegnerebbe più niente
- [x] 71601ca M8 — `riga_fstab` incollava la riga del kit all'ultima riga di fstab. Dal diff. Collaudato
- [x] dd889f2 M11 — la guardia non vedeva un VG con un PV mancante. Proposta della review, con un'eccezione: il PV che la 06 3 cancella apposta, scritto in `$STATO/pv-tolti` e tolto da `azzera`. Collaudato
- [x] 7870069 M12 — `azzera` lasciava gli automount sui punti del kit. Proposta della review: si ferma l'unità `.automount`, e si smonta l'autofs se resta. Chiude anche il residuo `[?]` del lotto 3. Collaudato
- [x] 5ad3ae2 M13 — un `groupdel` che falliva lasciava `azzera` a metà con il codice 8. Ora `azzera` dice di chi è gruppo principale, va fino in fondo, lascia il gruppo segnato del kit ed esce con 1. Collaudato
- [x] 271e955 M14 — `ticket` scriveva da root seguendo un link simbolico della palestra. Il file si toglie e si ricrea con `noclobber` (`in_palestra`, anche per l'elenco delle pagine). `prepara` rifiuta una cartella di lezione che è un link. Collaudato
- [x] e4304ea M15 — 05 2 e 02 2: il ticket diceva 92% e «pieno per metà», il banco misura 6% e 8%. Prima proposta della review: titoli che dicono ciò che si vede («/srv/db non basterà», «quasi vuoto»). Misurato sul banco
- [x] ef07242, 729d2c3 M17 — 11 1: i messaggi erano l'elenco degli otto guasti, e il riavvio finale non era verificato. Il correttore rifiuta, con «riavvia e rilancia», fstab, GRUB, le voci di avvio, le unità, le zone di firewalld e `/etc/selinux/config` più recenti dell'avvio di adesso, e vuole `firewalld` abilitato (ef07242). Senza `--dettagli` riassume i controlli per area, ognuna con il punto da cui partire, e aspetta la fine dell'avvio prima di guardarlo (729d2c3, lotto 6). Collaudato sull'11 1 intera nel lotto 6
- [x] 1c9bf30 M18 — 10 4: il backend non ripartiva dopo il riavvio che il ticket chiede. Proposta della review: `[Install]` e `enable --now`; `azzera` toglie già il link. Collaudato con un riavvio
- [x] 682edd1 M20 — `azzera` non riportava `/etc/sysctl.conf`. La fotografia ne prende una copia, anche dopo; `azzera` toglie le righe di `vm.swappiness` nate dopo. Collaudato
- [x] a8b68b9 M25 — `azzera` non riportava `use_devicesfile = 0`. `riporta_lvm` rimette il commento e il file dei dispositivi, da `system.devices-unused.*` o dalla fotografia; la 05 4 dice la causa vera. Collaudato
- [-] M5 — spostato fra i gravi: è G10 (lotto 3)
- [-] M19 — spostato fra i gravi: è G15 (lotto 3)

## Lotto 6: riquadri, indizi e messaggi che danno la soluzione

- [x] a36e42a M24 — riquadri «Il contesto» e indizi che davano la soluzione. L'Appendice B5 non è pubblicata (supera il limite di GitHub): ho riscritto i punti che il finding elenca uno per uno.
  - Riquadri: 01 2 (i codici dei tipi), 03 4 (setgid diventa «gruppo proprietario», cioè il problema), 05 2 (*extend* diventa *extent*), 06 2 (*merge* diventa «ritorno indietro», come propone la review), 09 2 (la cartella del drop-in), 10 3 (*source* diventa «rete di gestione»).
  - Indizi: 05 2 n. 2 e 3, 06 3 n. 3, 09 2 n. 3 e 4, 09 4 n. 4, 10 1 n. 3 e 4, 10 2 n. 5. Dicono dove guardare, non l'opzione.
  - Ordine: 03 3 (l'indizio su `nofail` passa per ultimo), 07 3 (il journaling prima del messaggio), 10 1 (l'avvertenza su *runtime-to-permanent* prima delle opzioni).
  - Non fatti: i «7 dubbi» di B5, che il finding non elenca
- [x] b422599 M16 — i messaggi del correttore davano la soluzione. Un controllo fallito mostra ciò che c'è adesso, non il valore atteso; i nomi delle impostazioni nelle descrizioni (`nodev`, `Storage=`, `UPDATEDEFAULT`, `Persistent`, `Nice`, `semanage port`, i booleani della 10 4…) e il nome del disco nella 01 1 escono solo con `--dettagli`. Alla fine il correttore dice che c'è `--dettagli`; il percorso (L00:69) lo spiega. Collaudato
- [x] 729d2c3 M17, terza parte — vedi M17 nel lotto 5. Collaudato

## Lotto 7: affermazioni false e dubbie delle lezioni

§4.1, le false:

- [x] 0ac8152 F1/M21 — 09 2: `MemoryMax` su crond non arriva ai lavori degli utenti, che `pam_systemd` mette in uno scope di sessione. Prima proposta della review: ticket e lezione chiedono il limite per crond e i lavori di root (ciò che il correttore guarda), il nice resta per tutti; il cgroup «tiene dentro i figli, a meno che qualcuno li sposti», e il «Dopo» fa scoprire dove finiscono i lavori di un utente
- [x] 3157f10 F28/DP-1 — il menu di GRUB «compare»: dopo un avvio riuscito è nascosto (`menu_auto_hide`, `timeout_style=hidden`, un secondo). Le lezioni 08 e 11 dicono di premere Esc. La 08 3 chiedeva il menu «visibile 10 secondi», che `GRUB_TIMEOUT=10` da solo non dà: il correttore ora vuole anche il menu non nascosto (`menu_auto_hide` tolto, o `grub.cfg` senza il frammento), con un indizio nuovo; la fotografia ha già il grubenv, `azzera` riporta `menu_auto_hide` e la pulizia 08 lo controlla. Collaudato sulle funzioni (vedi sotto)
- [x] 6428b32 F2 — L11:81: la swap orfana non toglie `running`, allunga l'avvio di 90 s: l'indizio parte da lì
- [x] 6428b32 F3 — L07 (07 4, Indizio 2), L11:75: dopo un timeout di dispositivo nessuna unità resta `failed`. Gli indizi cercano *Timed out* e *Dependency failed* e chiedono perché `--failed` può essere vuoto
- [x] 6428b32 F4 — L02:175: il «fantasma» diventa ciò che succede davvero (chi usa il filesystem ci scrive ancora, e allo smontaggio la firma può tornare)
- [x] 6428b32 F5, F9 — L05:199, L06:133: restano volumi orfani solo se si cancellano le firme a forza con i volumi accesi
- [x] 6428b32 F6 — L04:148: nessuna unità fallita, 90 s in più a ogni avvio
- [x] 6428b32 F7 — L07 (07 1): un Indizio 4 nuovo porta a *flush* in `man journalctl` (è anche m21)
- [x] 6b747d8 F8 — L10:239: `semanage export` non elenca tutto; i moduli li mostra `semodule`
- [x] 6b747d8 F10 — L11:132: il VG ricompare sulla prossima macchina che lo cerca, se il disco entra nel file dei dispositivi
- [x] 6428b32 F11 — L07 e ticket 07 3: niente riavvio nella storia; il disco ha avuto un guasto e il kernel ha fermato il filesystem, come fa il kit
- [x] 6b747d8 F12 — L03 (03 4, Indizio 3): `man chmod` per i nomi dei bit, poi una prova su una cartella
- [x] 6b747d8 F13 — L09:142: l'ora sbagliata per mesi, non per un giorno
- [x] 6b747d8 F14 — L02 (02 2, Indizio 3 e «Dopo»): ext4 fissa il rapporto, non il numero; il «Dopo» chiede quanti inode avrebbe aggiunto la crescita (è anche m30)
- [x] 6b747d8 F15 — L05:87: gli extent si scelgono con il VG e si cambiano solo a certe condizioni (`man vgchange`)
- [x] 6b747d8 F16 — L09:140: l'unità transitoria resta se fallisce
- [x] 6b747d8 F17 — L09:49: dispositivi e scope non hanno un file
- [x] 6428b32 F18 — L07:45: il journal su disco ha un tetto predefinito, che su una `/var` piccola può essere troppo
- [x] 6b747d8 F19 — L01:143: PARTUUID anche in MBR
- [x] 6b747d8 F20 — L03, 03 4 «Dopo»: `s`/`S` e `t`/`T` (è anche m32)
- [x] 6b747d8 F21 — L04:32 e ticket 04 1: «La swap installata con il sistema non è bastata» (è anche m28)
- [x] 6b747d8 F22 — L05:17, 188: `rl` o `rlm` (è anche m33)
- [x] 6b747d8 F23 — L03:113: «le due dipendenze più usate»
- [x] 6b747d8, c9aa0c1 F24 — L02:127, 158: `man -k xfs` per i programmi; per ridurre, una prova. Sul banco `xfs_growfs` del 9.9 riduce un poco, in via sperimentale (1000 blocchi sì, metà no, con «[EXPERIMENTAL] try to shrink unused space»): l'indizio chiede la dimensione che serve, e il riquadro dice «non si possono restringere quanto serve»
- [x] 94a5da4, 6b747d8 F25 — L08 (avvertenza): con G9 la fotografia si fa davvero al primo `prepara` delle lezioni 07, 08, 10 o 11, come già diceva L00; l'avvertenza della 08 ora lo dice uguale (è anche m37)
- [-] F26 — appunto `journaling.md`:10: l'appunto è dello studente, e la review lo segnala soltanto. Lo riporto nel resoconto, senza toccarlo
- [-] F27 — appunto `integrita-fsck.md`:24: come F26; la lezione 07 lo fa già scoprire

§4.2, le dubbie:

- [x] 6428b32 Q1 — L05:199: l'avviso viene da `pvs`, una riga per disco: «fa avvisare LVM a ogni elenco dei PV»
- [x] 6428b32 Q2 — L07 (07 2, Indizio 2): «leggi la risposta fino in fondo: quale riga dice perché si ferma?»
- [x] 6b747d8 Q3 — L08 e ticket 08 4 e 11 1: «Macchina → Reset (Host+R)» (è anche m47)
- [-] Q4 — L00:151, l'EX200 «basato su RHEL 10»: non verificabile da qui (sezione 5 della review). Resta com'è
- [~] 6b747d8 Q5 — le 9 di formulazione: l'Appendice B6 non è pubblicata. Fatte le tre che la review nomina e che ho ritrovato: «non rallenta» (L04:10), growpart sull'«ultima» partizione (L02, 02 3), l'origine di *thundering herd* (L09). Non ritrovate senza B6: gli indizi che funzionano solo con alcuni strumenti e il `sudo` mancante

## Lotto 8a: minori m1-m27

- [x] 1e5bceb m1 — `--a-secco` cambia lo stato
- [x] 1e5bceb m2 — `prepara.sh` senza argomenti esce con 1, L00 dice 2
- [x] fd66734 m3 — `LAB_MODELLO` non documentato, aggira il controllo del modello: il modello è fisso, su un'altra macchina c'è `dischi --loop`
- [x] fd66734 m4 — `dischi --rifai` con uno scenario in piedi
- [x] df79a58 m5 — VG omonimo di quello di sistema su un bersaglio: la guardia segue i VG per UUID
- [x] f65fef8 m6 — i prerequisiti si controllano dopo `azzera`: `requisiti` legge dal problema i dischi e la password di root che chiederà
- [x] dd2ae8b m7 — senza `base/avvio/target` `azzera` esce 1: fotografia atomica, e un target mancante si segnala
- [x] df7dfca m8 — un loop su un file dentro un punto del kit blocca `azzera`
- [x] 6fed7aa m9 — il journal resta persistente dopo la lezione 07 (sulla 9.9 `/var/log/journal` è del pacchetto systemd: la correzione vale dove non c'era)
- [x] 721d119 m10 — `userdel` senza `-r`: si toglie la casella di posta dell'utente
- [x] 6cebec8 m11 — `riporta_crond` copia sopra un file del pacchetto; corretto dal collaudo in dd39e0d
- [x] 5762d73 m12 — inventario `--loop`: immagini e loop restano
- [x] 5a81f25 m13 — `ammesso` accetta `/dev/sr0`
- [x] 03d6238 m14 — `SERVIZI` e `PORTE` ordinati con due lingue diverse
- [x] 39a63a1 m15 — le pulizie confrontano fstab con l'inventario: ora con fstab dopo `azzera`, e tutti i ticket dicono «com'era prima della lezione»
- [x] 8350bb9 m16 — 03 3 con `x-systemd.automount`: messaggio illeggibile
- [x] bdd35be m17 — 02 3 e 02 4: XFS controllati con il 20% di tolleranza
- [x] ef16a03 m18 — 02 2: lo spazio per 50.000 messaggi non è controllato
- [x] 4ba532a m19 — 05 3: il disco tolto resta nel file dei dispositivi; ticket, Compito e «Dopo» in c495703
- [x] 0bece00 m20 — 06 2: il merge in sospeso (criterio con `lvs -a`)
- [x] 6428b32 m21 — 07 1: nessun indizio porta a `journalctl --flush` — fatto con F7, lotto 7
- [x] 644c6bc m22 — 07 2: dopo `errors=remount-ro` `findmnt` dice ancora `rw`; il criterio su `lost+found` usa `sudo` (940bc3c)
- [~] 6579e30 m23 — 07 4: il criterio inutile diventa `findmnt --verify`; l'indizio 2 era già cambiato con F3. La riparazione da SSH prima del riavvio resta accettata: il correttore guarda lo stato finale, e il «Dopo» chiede di `systemctl default`
- [-] m24 — spostato fra i gravi: è G11 (lotto 3)
- [-] m25 — spostato fra i gravi: è G14 (lotto 3)
- [x] 170a6dc m26 — swap su file in un filesystem dei bersagli
- [-] m27 — spostato fra i medi: è M29 (lotto 4)

## Lotto 8b: minori m28-m53 e stile

- [x] 6b747d8 m28 — 04 1: «La macchina non ha swap» (vedi F21) — fatto con F21, lotto 7
- [x] 23cd9ce m29 — 01 P: «i due dischi dedicati», ma sono tre
- [x] 6b747d8 m30 — 02 2 «Dopo»: la partizione si potrebbe ingrandire (vedi F14) — fatto con F14, lotto 7
- [x] bdd35be m31 — 02 4: messaggi in MiB fuorvianti — già risolto con m17, lotto 8a: ora «500 MiB su 500»
- [x] 6b747d8 m32 — 03 4 «Dopo»: `t` minuscola contro `T` (vedi F20) — fatto con F20, lotto 7
- [x] 6b747d8 m33 — 05: il VG di sistema è `rlm`, non `rl` (vedi F22) — fatto con F22, lotto 7
- [x] b4e3e44 m34 — pulizia 05 «Dopo»: `/etc/lvm/archive` mostra i comandi del kit; restano gli archivi delle prove fatte prima della correzione
- [x] 2414e19 m35 — 06 1-2: montare lo snapshot `ro,nouuid` scrive comunque nel COW
- [x] 2414e19 m36 — 08 2: la voce «0-rescue» non è la modalità di soccorso
- [x] 6b747d8 m37 — 08, avvertenza: la fotografia si fa al primo `prepara` (vedi F25) — fatto con F25, lotto 7
- [x] 65af2fa m38 — L00: `git` non è fra i pacchetti
- [x] f6b18da m39 — link ambigui fra `linux/11-progetto-finale.md` e `scripting/11-progetto-…`
- [x] 38d5eb9 m40 — `CLAUDE.md`: Apache, firewall e SELinux sono dalla 10, non dalla 09
- [~] 079140d m41 — T5, T6, T7, T9: `findmnt --verify` controlla solo la riga del problema — fatti la riga intera di fstab, il riavvio vietato e i Compiti allineati ai ticket. Non fatte, senza B4, le «due frasi del percorso»
- [x] 65af2fa m42 — L00:101: l'elenco degli utenti e gruppi di prova
- [x] f2d5484 m43 — grubenv fotografato tutto, riportato solo `saved_entry`
- [x] b2476f6 m44 — utente orfano dopo uno spegnimento brusco
- [x] d96de08 m45 — `riporta_sysctl` forza `vm.swappiness` in memoria
- [x] c596577 m46 — messaggio dopo `azzera`: «Il problema preparato ora è «- -»»
- [x] 6b747d8 m47 — «Macchina → Ripristina»: la voce è «Reset» (vedi Q3) — fatto con Q3, lotto 7
- [x] 95cf7f6 m48 — lanciato da un link simbolico, il kit non trova `lib/`
- [x] 956ace8 m49 — 02 3: il correttore vuole anche il nome della partizione
- [x] 9439fe8 m50 — 09 P: l'unità fallita annunciata non c'è
- [x] 1224247 m51 — 11 1: appena riavviata, «l'avvio è arrivato in fondo» può dare NO
- [x] 8bb3797 m52 — 11 1, il resoconto: mancano una lunghezza e una fonte per le ore della notte
- [x] 5a3db20 m53 — 11 1, indizio 7: su una macchina permissive il sito si vede anche dopo il riavvio
- [x] 07141d4 s1 — i riquadri «Il contesto» delle pulizie hanno 2-3 righe e 0-1 termini
- [x] b2893af s2 — piè di pagina: «↑ ← →» contro «← ↑ →» dello scripting
- [x] 11fca1f s3 — tabella degli appunti, riga 8: parafrasi, non citazione
- [x] 8bb3797 s4 — 11 «Il resoconto dell'incidente» senza criteri né «Dopo» — la mappa lo dice: un'attività da rileggere insieme, senza correttore né «Dopo»

## Lotto 9: rilettura finale

- [x] 668c92f `bash -n` e `shellcheck` su tutto il kit — `bash -n` passa sui quattro script; `shellcheck -x` 0.11 chiama SC2329 le funzioni `p_NN_P` chiamate per nome: aggiunto alla direttiva che aveva già SC2317 (il codice della 0.9). Ora esce con 0
- [x] 4d79f3a N23 — la review la mette dentro m41: `verifica.sh` gira senza errexit, e un errore di bash del kit dentro `$(…)` lasciava un valore vuoto, che può passare. Ora un errore del kit durante il problema boccia, con un messaggio. Collaudato
- [ ] togliere questo file
- [ ] aggiornare la descrizione della PR: fatto e da collaudare

## Collaudo

Un blocco per lotto, aggiunto alla fine di ogni lotto. Il lotto 0 non tocca il kit: niente da collaudare.

### Collaudo lotto 1 — fatto sul banco, 26/11

**Il banco.** Una VM Rocky 9.9 (immagine GenericCloud LVM 20261112) in QEMU 8.2.2 senza KVM, dentro il container della sessione, fuori dal repo (`/root/banco`). Hardware come la `lab-rocky`: controller AHCI, disco di sistema da 20 GiB e tre dischi dedicati raw da 2048 MiB, tutti «VBOX HARDDISK» con seriali `VB…`; VG di sistema `rocky` con `lvroot` e `swap`, file dei dispositivi di LVM creato con `vgimportdevices -a`, SELinux enforcing, firewalld abilitato e attivo, i pacchetti della riga di L00. Il disco di sistema si chiama `sdd`, i bersagli `sda`-`sdc`. Il kit del ramo è copiato in `/home/remoto/formazione_sou`; quello di b9d4b57, per le controprove, in `/home/remoto/vecchio`. Le soluzioni giuste usate stanno solo in `/root/banco/soluzioni`, fuori dal repo.

| ID | Prova | Kit di prima (b9d4b57) | Kit del ramo |
|---|---|---|---|
| G1 | 01 4, lo script ingenuo con `dd` del «Riprodurre» | — | bocciato 4/23, **rc=1**; `/etc/hostname` identico (`cmp`) |
| G1 | 01 4, una soluzione giusta scritta dal ticket | — | 23/23, **rc=0** |
| G7 | 04 3, `DEVNAME` del PV di sistema riscritto `/dev/sda2` (una partizione di D1), `azzera` | «tolgo dal file dei dispositivi di LVM: /dev/sda2», `lvs` vuoto | rc=0, la voce del sistema resta, `lvs` vede `lvroot` e `swap` |
| G7 | un PV su D2 tolto con `pvremove` (riga con `PVID=.`), `azzera` | — | la riga di D2 va via (col primo diff no: `losetup` fermava la funzione, corretto in ba210ae) |
| G7 | come sopra, ma con il `DEVNAME` della riga di D2 riscritto `/dev/sdd4` (il disco di sistema) | — | la riga di D2 va via per IDNAME (`--deviceidtype`), la voce del sistema resta |
| M9 | `LABEL=backup` e `LABEL=ARCHIVIO2` dell'utente, `prepara 03 3` (D3 `BACKUP`), `azzera` | «tolgo da /etc/fstab: LABEL=backup …» | rc=0, restano tutte e due |
| M23 | `tmpfs /srv/www …` dell'utente, `azzera` e `prepara 03 1` | — | **rc=3** tutte e due, la riga elencata, `lsblk` identico |
| M23 | la stessa riga su `/srv/mio` | — | rc=0, la riga resta |
| M23 | una riga orfana `UUID=0000… /srv/dati`, e la riga del kit della 07 4 | — | tolte tutte e due, rc=0 |
| M10 | `utente 0` e `utente root` in `utenti-kit`, `..` in `file-kit`, l'UUID di `/boot` in `fstab-kit`; a secco, poi davvero | — | «non tocco l'utente 0/root», «non tolgo …/lab-x/../../conf/httpd.conf», nessun `pkill`; root, `httpd.conf` e le righe di `/boot` restano; i tre file di stato si svuotano |
| M10 | 03 4 e poi `azzera`, con `utente 0` aggiunto | — | anna, luca, marco e sviluppo tolti, `0` no |
| M10 | 08 1, `/root/vittima` in `kernel-finto`, `azzera` | — | «non tolgo /root/vittima», il file resta |
| M10 | `D4 loop /root/vittima.img` nell'inventario, `azzera` | — | **rc=3**, «non è un'immagine del kit», nessun loop |
| M10 | `/etc/sysctl.d/99-mio.conf` di soli commenti; `90-swap.conf` con `vm.swappiness = 10` dopo la 04 1 | — | il primo resta, il secondo va via |
| G9 | senza fotografie, la configurazione del «Riprodurre» (porta 8888, `httpd_can_sendmail on`, modulo `mio`, porta 9999 di firewalld, `conf.d/mio.conf`) più un drop-in di crond, poi `prepara 03 4` | (G9) tutto tolto | rc=0, niente toccato, nessuna fotografia |
| G9 | `prepara 10 1` (fotografa web e avvio), durante la lezione porta 7777, la 7778 con `semanage` e `httpd_can_network_connect on`, poi `azzera` | — | la configurazione di prima resta; 7777, 7778 e il booleano tornano indietro; copia in `copie/<data>/` con `etc/firewalld`, `selinux/semanage.export` (con la 7778) e `selinux/booleani` |
| G9 | `prepara 09 1`, un drop-in di crond nuovo, `azzera` | — | tolto il nuovo, con copia; resta quello di prima |
| G9 | `prepara 10 2`, un modulo `mio2` nuovo, `azzera` | — | tolto `mio2`, con `mio2.cil` in copia; resta `mio` |
| G9 | regressione: 10 1 giusta; 08 1 senza fare niente e poi giusta | — | 10 1 17/17 rc=0; 08 1 2/4, poi 4/4 rc=0 |

Note del collaudo: «Creating mailbox file: File exists» alla 03 4 è m10 (lotto 8a). Le prove M10 a secco stampano due volte i messaggi degli utenti: corretto in b27e9ca.

### Collaudo lotto 2 — fatto sul banco, 26/11

Stesso banco del lotto 1. Dopo il riavvio i dischi hanno cambiato nome: il sistema è `sda`, i bersagli `sdb`-`sdd`. Le soluzioni giuste e le varianti ingenue stanno in `/root/banco/soluzioni`, fuori dal repo:
- per la 01 4, una giusta e tre ingenue ricavate da lei: confronta i nomi invece dei dispositivi, non lascia posto alla GPT di riserva, non guarda le swap;
- per le pulizie, una pulizia giusta generica e quattro varianti: `swapoff -a`, `wipefs` sui soli dischi, `dd` sul primo MiB, partizioni e `dd` sul primo MiB;
- per la 02 2, la giusta con `cp -a` e l'ingenua con `cp -r`.

| ID | Prova | Correttore di prima (b9d4b57) | Correttore del ramo |
|---|---|---|---|
| G2 | 01 1 giusta (`sfdisk`) | — | 12/12, rc=0 |
| G2 | la stessa con `mkfs.xfs` sulla partizione | passava (G2) | 11/12, **rc=1**, «e sopra non c'è un filesystem» |
| G3 | 01 4 giusta | — | 29/29, rc=0 |
| G3 | confronta i nomi (`realpath`) invece dei dispositivi | — | 28/29: «la sorgente anche come destinazione, con un altro nome» (ottiene 3) |
| G3 | non lascia posto alla GPT di riserva | — | 28/29: la destinazione da 401 MiB dà 1 invece di 4 |
| G3 | non guarda `/proc/swaps` | — | 29/29: la swap ha una firma, e la giusta la prende già lì |
| G4 | 02 2 giusta, copia con `cp -a` | 6/6 | 7/7, rc=0 |
| G4 | ingenua, copia con `cp -r` | 6/6 | 6/7, **rc=1**, «con i proprietari, i permessi e le date di prima» |
| G5 | 04 P giusta | 19/19 | 24/24, rc=0 |
| G5 | 04 P con `swapoff -a` | 19/19 | 23/24, **rc=1**, «la swap del sistema è ancora accesa» (`/dev/dm-1`) |
| G5 | 11 P con `swapoff -a` (pulizia generica, solo la riga nuova) | — | NO «la swap del sistema è ancora accesa» |
| G6 | 01 P giusta | rc=0 | rc=0 |
| G6 | 01 P: `wipefs` sui soli dischi; `dd` sul primo MiB; partizioni e `dd` sul primo MiB | rc=0 tutte | **rc=1** tutte: «nessuna firma dove stavano le partizioni» e/o «non ha firme che wipefs vede (anche la GPT di riserva)» |
| G6 | 07 P giusta; `wipefs` sui soli dischi | 19/19; 19/19 | 24/24; 23/24, **rc=1** (firme a 1 MiB di D1-D3) |
| G6 | 11 P, `wipefs` sui soli dischi (solo la riga nuova) | — | NO «nessuna firma dove stavano le partizioni» per D2 e D3 |
| — | `prepara 11 pulizia` con `ricorda_per_la_pulizia` | — | rc=0; `SWAP_SISTEMA=/dev/dm-1`, la swap di D3 esclusa |

**Osservazioni.**
- Nella 11 P la variante «solo dischi» toglie il VG e le etichette dei PV prima di cancellare i dischi. All'inizio della partizione di D1 non resta nessuna firma, ma gli XFS dei volumi `vgdati-dati` e `vgdati-web` restano più avanti, dentro la vecchia area del PV, e il correttore non li guarda. È un caso vicino a G6, ma non quello della review: Deciso dopo il lotto 5: non si corregge. Rifatto lo stesso VG, `lvcreate` cancella la firma rimasta («Wiping xfs signature», provato sul banco), quindi il filesystem non ricompare come nel caso delle partizioni. E chiederlo boccerebbe la procedura standard (`lvremove`, `vgremove`, `pvremove`) con una firma che `wipefs` e `blkid` senza `-O` non mostrano: sarebbe un requisito nascosto, come quello di G8.
- Le prove nuove della 01 4 sulla swap attiva e sul disco montato senza tabella non distinguono da sole una soluzione che controlla le firme: lo dice la riga di G3.

### Collaudo lotto 3 — fatto sul banco, 26/11

Stesso banco dei lotti 1 e 2: il sistema è `sda`, i bersagli `sdb`-`sdd`. Le soluzioni giuste e le varianti ingenue stanno in `/root/banco/soluzioni`, fuori dal repo: la 07 4 nelle tre forme della riga di fstab, la 09 3 con e senza ricalcolo, la 10 3, la «scheda in `trusted`» della 10 1 e la pulizia della 10.
- Per la 09 3 l'orologio della VM è stato messo alle 20:00 prima della preparazione. Così il ricalcolo è quello della sera stessa, e nel salto fino alle 22:3x il timer settimanale non scatta: era il limite del collaudo della review.
- Per la 08 2 il menu di GRUB del banco non esce sulla console seriale. La scelta a mano è fatta con una voce usa e getta e `grub2-reboot`; la voce è tolta dal soccorso, prima del controllo.

| ID | Prova | Correttore di prima (b9d4b57) | Correttore del ramo |
|---|---|---|---|
| G10 | 07 4, UUID corretto dalla console di emergenza, riavvio | 15/15 | 16/16, rc=0 |
| G10 | 07 4, UUID giusto con `noauto`, riavvio, `mount /srv/dati` | 15/15, rc=0 | 15/16, **rc=1**, «e lo monta l'avvio… (local-fs.target lo richiede)» |
| G10 | 07 4, UUID giusto con `x-systemd.automount`, riavvio | 14/15, rc=1, solo «è montato dalla partizione» | 14/16, rc=1, anche la riga nuova |
| G11 | 08 1, `set-default` e `isolate` | 4/4 | 6/6, rc=0 |
| G11 | 08 1, la giusta più `systemctl restart sshd` | 4/4, rc=0 | 5/6, **rc=1**, «e senza riavviare sshd» |
| G11 | 08 1, `set-default` e riavvio | 4/4, rc=0 | 4/6, **rc=1**, «senza riavviare la macchina» e «sshd» |
| G14 | 09 3 senza ricalcolo, prima delle 22:30 | 18/19, rc=1 | 18/19, rc=1 |
| G14 | la stessa alle 22:32 | 19/19, rc=0 (col report della sua prova) | 18/19, **rc=1**, «il ricalcolo… è stato fatto» |
| G14 | 09 3 giusta con `--description` propria: prima delle 22:30; alle 22:31, scattata | 20/20; 19/19 | 20/20; 19/19, rc=0 |
| M28 | `prepara 09 3` dopo la giusta con `--description` | il timer resta; poi il solo timer settimanale prende 20/20 | «fermo ricalcolo-direzione.timer…», nessun timer, niente del report in `/run/systemd/transient`; lo stesso `systemd-run` riparte senza «already loaded» |
| M27 | 10 1 con la scheda in `trusted` (adesso e permanente), `prepara 10 3`, 10 3 giusta | zona `trusted` anche nel profilo; 17/18, «da un'altra rete la console non si raggiunge» | «la connessione di eth0 torna nella zona «predefinita»», `public`, profilo vuoto; 19/19, rc=0 |
| G12 | 10 3 giusta | 18/18 | 19/19, rc=0 |
| G12 | la stessa con firewalld disabilitato | 18/18, rc=0 | 18/19, **rc=1**, «e parte all'avvio» |
| G12 | la stessa con firewalld fermo | — | «firewalld è spento: la prova da fuori non si può fare» |
| G13 | 10 P giusta | 28/28 | 35/35, rc=0 |
| G13 | la stessa con `SELINUX=permissive` nel file | 28/28, rc=0 | 34/35, **rc=1**, «e lo sarà dopo il riavvio» |
| G15 | 08 2 giusta: avvio in soccorso, `umount` ed `e2fsck -f -y`, riavvio | 15/15 | 16/16, rc=0 |
| G15 | la stessa con `systemd.unit=rescue.target` in `GRUB_CMDLINE_LINUX_DEFAULT` | 15/15, rc=0 | 15/16, **rc=1**, «né /etc/default/grub» |
| G15 | la stessa con `single` in tutte le voci (`grubby --update-kernel=ALL`) | 14/15, solo «nemmeno i kernel futuri» | 14/16, anche «nessuna voce del menu avvia in soccorso» |

**Osservazioni.**
- Il primo tentativo della 07 4 giusta è finito in emergenza per un errore del mio script: `findmnt /srv/dati` vedeva due righe, l'autofs rimasto dalla prova prima e la partizione. Da qui viene il residuo del `[?]`:
  - dopo una 07 4 con `x-systemd.automount`, `azzera` toglie la riga di fstab e fa `daemon-reload`;
  - ma `srv-dati.automount` resta attivo e l'autofs resta montato su `/srv/dati`, e la `prepara` dopo monta la partizione sopra;
  - l'ho riprodotto senza riavvio (`systemctl start srv-dati.automount`, poi `prepara 07 4`); sparisce al primo riavvio.
- La 11 P non l'ho rifatta per G13: la riga nuova è la stessa funzione `enforcing` della 10 P, e la mia pulizia generica non sistema servizi, firewall e SELinux della 11.

### Collaudo lotto 4 — fatto sul banco, 27/11

Stesso banco dei lotti 1-3. Le soluzioni giuste e le varianti stanno in `/root/banco/soluzioni`, fuori dal repo:
- la 01 4 nelle forme `sfdisk` e `sgdisk -R`, quella che controlla la destinazione prima della sorgente, e l'ingenua che si porta dietro il `last-lba` della sorgente;
- la 02 3 con `growpart`, con `sgdisk -e` e la partizione rifatta, e con il solo `xfs_growfs`;
- la 03 1 per `UUID=`, per `/dev/disk/by-uuid/` con tipo `auto`, e per nome del dispositivo;
- la 07 1 con tre valori di `SystemMaxUse`;
- la 09 4 in quattro forme;
- la 10 1 col servizio `http`, con una regola ricca, e con la regola ricca ma la 3306 lasciata aperta.

| ID | Prova | Correttore di prima (b9d4b57) | Correttore del ramo |
|---|---|---|---|
| M1 | 01 4 con `sfdisk` | 22/22 | 29/29, rc=0 |
| M1 | 01 4 con `sgdisk -R` e `-G` | 21/22, rc=1, «l'area utilizzabile arriva alla fine» | 29/29, **rc=0** |
| M1 | 01 4 che guarda la destinazione prima della sorgente | 21/22, rc=1, «sorgente senza tabella: 2» (esce con 3) | 29/29, **rc=0** |
| M1 | 01 4 che copia anche il `last-lba` della sorgente | rc=1 | 27/29, **rc=1**: l'area utilizzabile si ferma al settore 1048542 |
| M2 | 02 3 con `growpart` | 9/9 | 10/10, rc=0 |
| M2 | 02 3 con `sgdisk -e` e la partizione rifatta (stessi inizio, PARTUUID e nome) | 8/9, rc=1, «la GPT di riserva è in fondo al disco» | 10/10, **rc=0** |
| M2 | 02 3 con il solo `xfs_growfs` | 7/9, rc=1 | 7/10, **rc=1** |
| M3 | 03 1 con `UUID=… xfs` | 10/10 | 10/10, rc=0 |
| M3 | 03 1 con `/dev/disk/by-uuid/… auto` | 8/10, rc=1 | 10/10, **rc=0** |
| M3 | 03 1 con `/dev/sdb1` | 9/10, rc=1 | 9/10, **rc=1**, «(ora: /dev/sdb1)» |
| M4 | 07 1, `SystemMaxUse=150M` | 2/4, rc=1 | 4/4, **rc=0** |
| M4 | 07 1, `SystemMaxUse=200M` | 4/4 | 4/4, rc=0 |
| M4 | 07 1, `SystemMaxUse=200MiB` (journald la ignora: limite 893.6M) | 3/4: la riga della configurazione passava | 2/4, **rc=1**, anche sulla configurazione |
| M22 | 09 4 giusta, `Wants` e `After` su `network-online.target`, riavvio | 11/11 | 11/11, rc=0 |
| M22 | 09 4 con `ExecStartPre=/usr/bin/nm-online -q -t 60`, riavvio | 9/11, rc=1 | 10/10, **rc=0** |
| M22 | 09 4 con `ExecStartPre=-/usr/bin/nm-online -q -t 0`, riavvio | rc=1 | 6/11, **rc=1**: l'attesa che non ferma non conta, e lab-sincro fallisce |
| M22 | 09 4 con lo `sleep` tolto e basta, riavvio | rc=1 | 6/11, **rc=1** |
| M26 | 10 1 col servizio `http` | 17/17 | 17/17, rc=0 |
| M26 | 10 1 con `rule family="ipv4" port port="80" protocol="tcp" accept` e `--reload` | 14/17, rc=1 | 17/17, **rc=0** (col primo `regole_tranne_sito` 16/17: corretto in 944e164) |
| M26 | la stessa regola senza `--reload`: la 3306 resta aperta | rc=1 | 13/17, **rc=1** |
| M29 | swap su un LV di D1, `UUID=… none swap` in fstab, `fstab_swap_per` sul `/dev/dm-2` di `/proc/swaps` | nessuna riga | trova la riga |

**Osservazioni.**
- La prima prova con `sgdisk` è fallita per un errore del mio script: con `-q`, `sgdisk -R` esce con 0 ma non scrive niente. Senza `-q` passa.
- G8 cambia solo il testo: ticket e lezione. Non c'è niente da collaudare nel correttore.
- La 03 3, la 03 4 e la 04 1 non le ho rifatte per M3: usano la stessa `per_uuid` della 03 1.

### Collaudo lotto 5 — fatto sul banco, 28/11

Stesso banco. Le soluzioni giuste e ingenue stanno in `/root/banco/soluzioni` o sono scritte a mano nella VM, fuori dal repo.

| ID | Prova | Kit del ramo |
|---|---|---|
| M6 | `prepara 10 4`, `systemctl isolate emergency.target`, `azzera` dalla console seriale | rc=0, la macchina resta in emergency, «emergency mode: firewalld si riaccende al prossimo avvio»; dopo il riavvio firewalld e crond attivi |
| M8 | fstab senza l'a capo finale, `prepara 04 2`, `azzera` | `prepara` rc=0, nessun «parse error», `findmnt --verify` pulito; dopo `azzera` fstab uguale all'originale |
| M11 | VG `vgmisto` su D1 e su un loop estraneo, loop staccato, `prepara 03 3` | **rc=3**, «gli manca il PV …», «Non ho toccato niente»; D1 ancora PV di `vgmisto` |
| M11 | `prepara 06 3`, poi `azzera` | rc=0, `vgdati` tolto, `pv-tolti` tolto |
| M11 | 06 3 giusta, PV ricreato con il suo UUID e `vgcfgrestore` | 7/7, rc=0 |
| M11 | 06 3 ingenua, `vgreduce --removemissing --force` | **rc=1**, «con i suoi due dischi», «la sua identità di prima» |
| M12 | `prepara 04 2`, `x-systemd.automount` su `/srv/dati`, autofs attivo, `azzera` | rc=0, «fermo l'automount di /srv/dati», unità `inactive`, nessun autofs |
| M13 | `prepara 03 4`, `useradd -g sviluppo provam13`, `azzera` | **rc=1**, «è il gruppo principale di provam13», il resto tolto, `sviluppo` resta segnato del kit; tolto l'utente, `azzera` rc=0 e il segno sparisce |
| M14 | `palestra/l02/ticket-2.txt` link a `/tmp/prova-link`, `prepara 02 2` | il bersaglio del link non nasce, il ticket è un file nuovo dell'utente |
| M14 | `palestra/l02` link a `/etc`, `prepara 02 2` | rifiuto «è un link simbolico», `/etc` resta di root |
| M15 | `prepara 02 2` e `prepara 05 2`, `df -h` | `/srv/posta` 8%, «quasi vuoto»; `/srv/db` 6%, «non basterà» |
| M17 | `prepara 10 4` e riavvio, la funzione dei file cambiati | vuota dopo il riavvio e dopo `verifica.sh 10 4` |
| M17 | poi una zona di firewalld cambiata e `touch /etc/fstab` | elenca `/etc/fstab /etc/firewalld/zones/public.xml` |
| M18 | 10 4 giusta, `verifica`, riavvio, `verifica` | 11/11 prima e **11/11 dopo** il riavvio, backend attivo; `azzera` toglie il link in `multi-user.target.wants` |
| M20 | `prepara 04 3`, `vm.swappiness = 10` in `/etc/sysctl.conf`, `azzera`, `prepara 04 3`, solo `/proc` | la riga sparisce; l'ingenua **rc=1**, «e varrà 10 a ogni avvio» |
| M25 | `prepara 05 4`, `use_devicesfile = 0`, `system.devices` spostato in `-unused`, `azzera`, `prepara 05 4` | `azzera` rc=0, la riga torna commentata, `system.devices` torna; `prepara 05 4` rc=0 |

**Osservazioni.**
- M7 cambia solo il testo, M15 il testo e i titoli: non c'è niente da collaudare nel correttore.
- M17 non l'ho collaudato sull'11 1 intera: servirebbe una soluzione completa dalla console di emergenza. Lo rifaccio nel lotto 6, quando cambiano anche i messaggi.
- Il correttore di prima (b9d4b57) non l'ho rilanciato: queste prove toccano `prepara`, e la review riporta già i suoi esiti.

### Collaudo lotto 6 — fatto sul banco, 29/11

Stesso banco. La soluzione dell'11 1 (`sol111.sh`, applicata prima del riavvio finale) sta in `/root/banco/soluzioni`, fuori dal repo.

| ID | Prova | Kit del ramo |
|---|---|---|
| M16 | `prepara 03 4`, correttore senza `--dettagli` | rc=1, nessun «atteso:», nessun `nodev`/`nosuid`; in fondo il rimando a `--dettagli` |
| M16 | lo stesso con `--dettagli`, anche come primo argomento | rc=1, i due «atteso:» e «(nodev, nosuid)» |
| M16 | regressione: 07 1 (`200M`), 10 1 (servizio), 09 3, 02 3 (`growpart`), giuste | 4/4, 17/17, 20/20, 10/10, rc=0 |
| M16 | 07 1 con `200MiB` | rc=1, «in una forma che journald capisce», senza `SystemMaxUse=` |
| M17 | `prepara 11 1`, correttore subito | rc=1, sei righe per area, «Il riavvio finale: 2 controlli su 2 non passano» |
| M17 | 11 1 giusta, riavvio | 58/58, **rc=0**, sei righe «ok» |
| M17 | 11 1 giusta ma firewalld disabilitato e acceso a mano dopo il riavvio | 57/58, **rc=1**, «Il sito: 1 controllo su 14 non passa»; con `--dettagli` «firewalld parte a ogni avvio» |
| M17 | poi firewalld riabilitato e `touch /etc/fstab` | **rc=1**, «Il riavvio finale: 1 controllo su 2 non passa» |

**Osservazioni.**
- Al primo giro la giusta ha preso 57/58: SSH risponde prima che l'avvio finisca, e `is-system-running` diceva `starting` (finito dopo 115 s, sul banco emulato). Il controllo ora usa `is-system-running --wait`, con 5 minuti al massimo, e la prova dopo è passata.
- M24 cambia solo il testo delle lezioni: non c'è niente da collaudare.

### Collaudo lotto 7 — fatto sul banco, 30/11

Quasi tutto il lotto cambia il testo delle lezioni e dei ticket. Il correttore cambia solo per DP-1.

| ID | Prova | Kit del ramo |
|---|---|---|
| DP-1 | `menu_nascosto` sul banco (console seriale, niente frammento in `grub.cfg`) | «visibile» |
| DP-1 | `menu_nascosto` con `menu_auto_hide=1` e il frammento di `12_menu_auto_hide` | «nascosto» |
| DP-1 | `prepara 08 3`, correttore subito | la riga nuova «ok», 1/9, rc=1 come prima |
| DP-1 | `prepara 08 pulizia`, poi `menu_auto_hide=1` e il frammento in `grub.cfg` | NO «dopo un avvio riuscito il menu si nasconde, o si vede, come prima», «ottenuto: nascosto»; tolti, «ok» |
| DP-1 | `prepara 08 1`, `menu_auto_hide=1` (la fotografia non ce l'ha), `azzera` | rc=0, «il menu di GRUB torna a non nascondersi», tolto dal grubenv |
| F24 | XFS da 600 MiB su un loop, `xfs_growfs -D` 1000 blocchi in meno, poi metà | il primo riesce; il secondo «[EXPERIMENTAL] try to shrink unused space», rc=1 |

**Osservazioni.**
- DP-1 non l'ho provato con il menu davvero nascosto: il banco usa la console seriale, dove `12_menu_auto_hide` non scrive niente. Le prove passano dai file che il correttore legge. Il caso opposto di `azzera` (la fotografia con `menu_auto_hide`, adesso senza) usa lo stesso codice, e non l'ho provato.
- F24 è nato da una prova: la frase nuova che avevo scritto («se ridurre non si può») era falsa su questa versione, e l'ho corretta in c9aa0c1.

### Collaudo lotto 8a — fatto sul banco, 04/12

| ID | Prova | Kit del ramo | Kit di prima |
|---|---|---|---|
| m2 | `prepara.sh` senza argomenti; `-h` | rc=2; rc=0 | |
| m1 | `prepara 01 1 --a-secco` | rc=0, `atteso` con lo stesso md5, niente `palestra/l01`, nessuno scenario | |
| m4 | `prepara 01 1`, poi `dischi --rifai` | rc=2, «C'è ancora uno scenario preparato (01 1)» | |
| m6 | riga di D3 illeggibile, `prepara 03 3` | rc=2, «Non ho toccato niente», resta preparato 01 1 | |
| m6 | `passwd -l root`, `prepara 07 4` | rc=2, resta preparato 01 1 | |
| m13 | `ammesso /dev/sr0` | rc=3, «non sta su un disco o un loop» | |
| m5 | VG `rocky` (UUID diverso) su D1, `prepara 01 1` | rc=3, «c'è un VG che si chiama rocky come un altro VG» | rc=3, «usa /dev/sdb ma anche /dev/sda» |
| m8 | 01 pulizia, loop su `/srv/archivio/immagine.img` montato su `/mnt/sopra`, `azzera` | rc=0, smonta e stacca il loop | |
| m10 | `prepara 03 4`, `azzera` | caselle di anna, luca e marco tolte | |
| m7 | `prepara 07 1`, tolto `base/avvio/target`, `azzera` | rc=1 con il messaggio; rimesso, rc=0 | |
| m9 | macchina senza `/var/log/journal` simulata, `prepara 07 1`, journal su disco, `azzera` | `journal-su-disco: no`, la cartella va in `journal.prima-di-azzera.*`, rc=0 | |
| m11 | `systemctl disable crond`, `azzera` | «crond torna a partire all'avvio», enabled | |
| m11 | file del pacchetto ritoccato, `azzera` | «torna com'era», `rpm -V` senza S e 5 | |
| m11 | fotografia diversa dal file intatto (aggiornamento simulato), `azzera` | il file del pacchetto resta | |
| m12 | `dischi --rifai --loop`, poi `--rifai --seriali=…` | 3 loop; poi immagini tolte, 0 loop, bersagli come prima | |
| m14 | `RH-Satellite-6 dhcpv6-client ssh` ordinati | `en_US.UTF-8` e `C` danno ordini diversi | |
| m15 | riga mia in fstab, `prepara 03 pulizia`, pulizia giusta | rc=0, 24/24 | rc=1, NO «come al momento dell'inventario» |
| m16 | 03 3 con `x-systemd.automount`, prima dell'accesso | NO «c'è solo l'automount di systemd» | NO «atteso: /dev/sdd1» |
| m16 | dopo l'accesso | «ok montato» (resta il NO su local-fs.target) | NO sul montaggio |
| m18 | 02 2 giusta (`-N 60000`) | rc=0 | rc=0 |
| m18 | 02 2 ingenua (`-b 4096 -N 60000 -I 1024`) | **rc=1**, «147 MiB liberi, ne servono 179» | rc=0 |
| m17 | 02 3 con `growpart` | rc=0, 2046 su 2046 | rc=0 |
| m17 | 02 3, XFS 100 MiB più corto | **rc=1**, 1946 su 2046 | rc=0 |
| m17 | 02 4 giusta | rc=0, 500 su 500 | rc=0 |
| m17 | 02 4, XFS da 490 MiB | **rc=1**, 490 su 500 | rc=0 |
| m19 | 05 3 senza `lvmdevices --deldev` | **rc=1**, NO «LVM non lo cerca più» | rc=0 |
| m19 | 05 3 giusta | rc=0 | rc=0 |
| m20 | 06 2 con `lvconvert --merge` sull'origine aperta | `lvs vgapp` non mostra lo snapshot, `lvs -a` mostra `[lvapp-prima]`; rc=1 | rc=1 |
| m22 | 07 2 dopo «Remounting filesystem read-only» | NO «ci si scrive davvero» | «ok in lettura e scrittura» |
| m22 | riparato e rimontato | «ok» | |
| m26 | 04 pulizia: partizione da 512 MiB e file da 128 MiB | 640 MiB dai bersagli | 512 MiB |

**Osservazioni.**
- m11: il primo collaudo ha bocciato la mia correzione. Con `pipefail` il codice 1 di `rpm -V` spegneva la condizione e il file ritoccato restava; dopo il ripristino `rpm -V` segnala ancora la data (T), che non è un ritocco. Corretto in dd39e0d.
- m22: la prima correzione leggeva il primo campo di FS-OPTIONS. Sulla 9.9, dopo «Remounting filesystem read-only», `findmnt` dice `rw` anche lì. Ora il correttore prova a scrivere un file e lo toglie.
- m9: sulla 9.9 `/var/log/journal` è del pacchetto systemd, quindi il journal è già persistente prima della lezione. La correzione serve dove la cartella non c'era, come sulla macchina della review, e l'ho provata simulando quel caso.
- m19: `pvremove` lascia il disco nel file dei dispositivi (provato), quindi il controllo nuovo chiede un passo in più. Ticket, Compito e «Dopo» lo dicono, senza dire come.
- m3, m23 (criterio) e i ticket della m15 cambiano solo il testo. Non ho collaudato il caso di m8 con una swap su loop.
- Le soluzioni ingenue nuove (`cresci-corto.sh`, `posta-pochi-blocchi.sh`, `riduci24.sh`, `svuota53.sh`) stanno sul banco, fuori dal repo.

### Collaudo lotto 8b — fatto sul banco, 04/12

| ID | Prova | Kit del ramo | Kit di prima |
|---|---|---|---|
| m34 | `prepara` di un problema della 05, poi `/etc/lvm/archive` | nessun archivio nuovo; il backup dice `vgcfgbackup -q vgdati` | |
| m36 | `dracut-config-rescue` e `man dracut` | il pacchetto c'è, la pagina spiega la voce rescue | |
| m41 | 03 1 giusta | rc=0, 12/12 | rc=0 |
| m41 | 03 1 giusta, più una riga rotta estranea in fstab | **rc=1**, NO «findmnt --verify non trova errori in tutto /etc/fstab» | rc=0 |
| m41 | 03 1 giusta, poi un riavvio | **rc=1**, NO «senza riavviare la macchina» | rc=0 |
| m43 | `kernelopts` e `next_entry` aggiunti a grubenv, `azzera` | tolti, con il messaggio | |
| m44 | `labapp` orfano col commento del kit, `prepara 09 1` | rc=3, il messaggio dice di toglierlo con `userdel` e rilanciare | |
| m44 | `prepara 03 4`, `azzera` | normali | |
| m45 | `/etc/sysctl.d/91-misto.conf` con swappiness 30, `azzera` | 30; senza il file, 60 | |
| m46 | `azzera`, poi `verifica.sh 02 3` | rc=2, «Nessun problema preparato: lancia prima…» | |
| m48 | `verifica.sh` lanciato da un link simbolico in `/root` | trova `lib/`, dà il messaggio di m46 | |
| m50 | 09 pulizia senza azzerare l'unità fallita | rc=1, NO «systemd non conosce più lab-report.service (nemmeno come fallita)» | rc=1 |
| m50 | 09 pulizia giusta | rc=0, 32/32 | rc=0 |
| m53 | config `permissive`, `prepara 11 1`, `azzera` | «Scrivo SELINUX=enforcing…», config enforcing e getenforce Permissive; `azzera` torna alla fotografia | |

**Osservazioni.**
- Il kit di prima l'ho rilanciato solo per m41 e m50; per gli altri il difetto è quello descritto dalla review.
- m41 è `[~]`: la parte (d) della review rimanda all'Appendice B4, che non è pubblicata.
- m34: la correzione non tocca gli archivi lasciati dalle prove fatte prima di lei.
- m50: la soluzione nuova del banco (`servizi-pulizia.sh`) sta fuori dal repo. Nella prima versione cancellava anche un drop-in dell'utente del banco: corretta, e il drop-in rimesso.
- m53: `prepara 11 1` dura circa 3 minuti e mezzo sul banco.
- m29, m35, m38-m40, m42, m49, m51, m52 e s1-s4 cambiano testi o controlli già provati in altri lotti: niente collaudo a parte.

### Collaudo lotto 9 — fatto sul banco, 04/12

| ID | Prova | Kit del ramo | Kit di prima |
|---|---|---|---|
| N23 | 03 1 giusta | rc=0, 12/12 | |
| N23 | 10 1 giusta (con l'ascoltatore sulla 3306) | rc=0, 17/17, 159 s | rc=0, 175 s |
| N23 | 10 1 giusta, variabile non definita nel controllo delle sorgenti della zona | **rc=1**, «NO il correttore stesso ha avuto un errore» | rc=0, il controllo dice «ok» |
| N23 | 10 1 giusta, variabile non definita in `regole_tranne_sito` (`lib/comune.sh`) | **rc=1**, stesso messaggio | |

**Osservazioni.**
- Nei due casi iniettati il controllo colpito dice «ok»: il valore vuoto coincide con l'atteso (nessuna sorgente; l'impronta di nessuna regola ricca). È il «passa» che la review descrive.
- Gli errori degli script dello studente non contano: hanno il loro nome davanti a «line N:», non quello del kit.
