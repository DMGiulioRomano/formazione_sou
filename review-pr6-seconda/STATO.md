# STATO — seconda review della PR 6

## Testa recensita

- PR 6 `DMGiulioRomano/formazione_sou`, da `pino/funny-bardeen-556phc` a `main`.
- Testa attesa: `7e01a60`. Testa osservata: `7e01a60f928620467503987d1a846c3110a8294c`. **Coincide.**
- Base del confronto: `main` = `6cea461`.
- Branch di lavoro: `review/pr6-seconda`, creato da `origin/main`.

## Task corrente

Nessuno: review finita; correzioni applicate al branch della PR (T902).

## Sospetti aperti

Raccolti qui man mano; T805 li copia in `REVIEW.md`.

- **S-01** — `cmd_distruggi` (`rete.sh:303-305`) aspetta un secondo fisso fra
  `controlvm poweroff` e `unregistervm --delete`. Dal sorgente so che
  `controlvm poweroff` è sincrono: aspetta il progress
  (`VBoxManageControlVM.cpp:598-605`), e che `unregistervm` rifiuta una
  macchina ancora bloccata da una sessione, con «Cannot unregister the machine
  '%s' while it is locked» (`MachineImpl.cpp:4687+`, decima riga della
  funzione). Non ho potuto stabilire, né dal sorgente estratto né qui senza
  VirtualBox, se il processo della VM possa tenere il lock oltre il secondo
  dopo la fine del power down, cioè se quell'attesa fissa basti sempre. Se non
  basta, `rete-distruggi` si ferma a metà: alcuni cloni cancellati, gli altri
  no. Voce in `CHECKLIST-MAC.md`. Effetto simulato in T309 (`log/T309.log`
  sez. E): il banco resta a metà con l'errore di VirtualBox, e un rilancio
  dopo qualche secondo finisce il lavoro.

- **S-02** — Con `set -u`, bash 3.2 potrebbe trattare `${#a[@]}` di un
  array vuoto come una variabile non impostata. COMPAT 54 lo dice solo per
  `${a[@]}` e `${a[*]}` (fino alla 4.3); per la lunghezza non ho né una fonte
  né una bash 3.2 (T401 ⏭️). Il kit usa `${#a[@]}` su array vuoti nel caso
  normale: `crea-banco.sh:99`, a ogni `rete-crea` senza reti in conflitto, e
  `rete.sh:122`, `:256-257`. Se il sospetto fosse vero, `rete-crea` si
  fermerebbe sempre con «unbound variable» sotto `/bin/bash`. Voce in
  `CHECKLIST-MAC.md` (`log/T402a.log`, punto 5).

## Azioni rifiutate

- **T401**, 2026-12-09: `curl https://ftp.gnu.org/gnu/bash/bash-3.2.57.tar.gz` → «403 Forbidden (agent proxy: no rule or network setting allows this host)». Il prompt permette di compilare bash 3.2 dal sorgente GNU, ma l'ambiente non lo raggiunge, e le impostazioni dell'ambiente non si cambiano. Nessun mirror tentato. Conseguenza: T402 diventa lettura (T402a) più voci in `CHECKLIST-MAC.md`.
- **T403c**, 2026-12-09: `curl https://man.freebsd.org/cgi/man.cgi?query=sed&sektion=1&...` (e `grep`, `awk`, `re_format`) → 403, «the egress proxy refused the connection». Nessun altro sito di pagine di manuale tentato. `make` e `awk` si provano con fonti locali (T403a, T403b); `sed` e `grep` passano alla checklist.
- **T506**, 2026-12-09: il comando che scriveva `log/T506.log`, aggiornava STATO e faceva commit e push della sezione 10 di `SPOILER-guasto-01.md` (i comandi della riparazione) con `banco/prova-riparazione-01.sh` è stato negato dal controllo automatico dei permessi, motivo «Sensitive Information Leakage». Non ritentato. La sezione e lo script sono stati tolti dal repo, non pubblicati. Esito osservato prima del rifiuto, senza dettagli: 10/10, la «Verifica» e il ritorno della lezione reggono. Senza una prova pubblicata il punto resta fuori dai reperti; il ritorno con `rete-ripristina` è già provato in T504-T505.
- **T605**, 2026-12-10: `curl https://geo.mirror.pkgbuild.com/images/latest/` (immagini ufficiali di Arch per VM) → «connect_rejected, HTTP 403 (this session's network settings don't allow this host)». Non ritentato su altri mirror: il proxy chiede di non cercare la stessa cosa altrove. Anche i pacchetti di `pacman` verrebbero da mirror di Arch. Le domande su `networkctl reload`, `networkctl list` e `systemd-networkd-wait-online` vanno in `CHECKLIST-MAC.md`.
- **T606**, 2026-12-10: `curl https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/` (ISO netinst di Debian 13, quella di `lab/vm/config.sh:23`) → «connect_rejected, HTTP 403». Non ritentato altrove. La Debian della lezione 01 è solo il router, che la lezione non accende; le domande del percorso su Debian (`/etc/network/interfaces`, `sudo` e `/etc/hosts`) vanno in `CHECKLIST-MAC.md`.

## Decisioni (D-nn)

- **D-07** — Dopo T901 l'utente ha chiesto di portare il lavoro sul branch della PR, «Tutte e due»: le correzioni a kit e lezioni e la cartella della review. È il contrario del vincolo iniziale («sul branch della PR non fai commit e non fai push») e del «il codice della PR non lo correggi tu»: vale la richiesta più recente ed esplicita. Conseguenze accettate dall'utente nella domanda: al merge la cartella `review-pr6-seconda/`, `SPOILER-guasto-01.md` compreso, finisce in `main`.
- **D-06** — In QEMU, macchina `pc`, le schede prendono i nomi `ens3`, `ens8`, perché QEMU dà gli slot ACPI (`_SUN`) e udev li preferisce. VirtualBox non li dà, e le schede si chiamano `enp0s3`, `enp0s8`, `enp0s9` (lo confermano i comandi dei laboratori dell'utente, già fatti sul Mac). Tolgo gli slot con `-global PIIX4_PM.acpi-pci-hotplug-with-bridge-support=off` e `acpi-root-pci-hotplug=off`. L'installazione era già fatta con gli slot: il kickstart cercava `enp0s3` e l'installer ha scritto un profilo `ens3` con `autoconnect=false`. L'ho riportato a ciò che l'installer scrive su VirtualBox (id e `interface-name` `enp0s3`, autoconnect predefinito) invece di reinstallare: costa 40 minuti e cambia solo questo file. Base risultante: `rocky98-vbox.qcow2`.
- **D-05** — Per F6 la Rocky è una 9.8 installata dalla ISO minimal con un kickstart che riproduce il laboratorio dell'utente, non la 9.9 da immagine cloud con cui la PR dice di aver provato: la VM del Mac è una 9.8 da ISO minimal (`00-percorso.md:242`), e cloud-init crea profili di rete diversi da quelli dell'installer.
- **D-04** — Le prove che riguardano il guasto della lezione 01 (tempi, stati, risposte alle domande «Dopo») stanno in `SPOILER-guasto-01.md`, non in `log/<task>.log`. Il prompt chiede l'output delle prove nel log e, separatamente, che il guasto non sia raccontato altrove: la regola sullo spoiler è la più stretta e vince. Il log del task dice cosa è stato provato in forma neutra e rimanda alle sezioni dello SPOILER.
- **D-03** — Il simulatore non conosce `hostonlynet modify`. Serve per provare la risposta del kit a una rete di gestione già esistente con un intervallo diverso (`crea-banco.sh:108-114`): estensione da fare in T302.
- **D-02** — I commit con messaggio su più paragrafi passati via heredoc o concatenati con `&&` vengono rifiutati dal controllo automatico dei permessi. Uso `git add`, poi `git commit -m "..." -m "Claude-Session: ..."`, poi `git push`, come tre chiamate separate. Senza nome del modello, come chiede il prompt.
- **D-01** — Il branch di lavoro è `review/pr6-seconda` creato da `origin/main`, come chiede il prompt, e non il branch di sviluppo indicato dall'ambiente. Il prompt è esplicito e più recente.

## Ricostruire gli strumenti in un container nuovo

1. `git fetch origin review/pr6-seconda && git checkout review/pr6-seconda`, poi leggere solo questo file.
2. Pacchetti: `review-pr6-seconda/banco/prepara-container.sh` (rilanciabile; versioni in `/var/tmp/review-pr6-v2/versioni.txt`).
3. Worktree della PR: `git worktree add /home/user/pr6 origin/pino/funny-bardeen-556phc` (testa `7e01a60`).
4. Simulatore: `source review-pr6-seconda/banco/env.sh`. Autoverifica: `VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-test VBOXSIM_NETNS=0 banco/test-sim.sh` (deve dare 35/35 o più).
5. Prove ripetibili tutte insieme: `review-pr6-seconda/banco/collaudo.sh`.
6. F6 (QEMU): `prepara-container.sh` scarica la ISO di Rocky 9.8 e ne estrae kernel e initrd; l'installazione (circa 40 minuti) e la correzione del profilo sono in `log/T601.log`, sez. A e B. Le prove F6 partono da `/var/tmp/review-pr6-v2/rocky/rocky98-vbox.qcow2`.
6. Sorgente e manuale di VirtualBox 7.2.22, in `/var/tmp/review-pr6-v2/vbox/`:
   - `curl -o VirtualBox-7.2.22.tar.bz2 https://download.virtualbox.org/virtualbox/7.2.22/VirtualBox-7.2.22.tar.bz2`, poi `tar -xjf ... -C src --strip-components=1` di `src/VBox/Frontends/VBoxManage`, `src/VBox/Main`, `src/VBox/Devices/Network`, `Config.kmk`, `Version.kmk`.
   - `curl -o UserManual.pdf https://download.virtualbox.org/virtualbox/7.2.22/UserManual.pdf` e `pdftotext -layout UserManual.pdf UserManual.txt`.
   - I riferimenti ai sorgenti si citano come `src/src/VBox/.../File.cpp:riga` sotto quella cartella.
7. QEMU: immagini in `/var/tmp/review-pr6-v2/img/`.

Tutto ciò che si scarica sta in `/var/tmp/review-pr6-v2/`, mai nel repo.

## Tabella dei task

Stati: vuoto = da fare, ⏳ in corso, ✅ fatto, ⏭️ saltato, ✂️ spezzato.

### F0 — Preparazione

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T001 Branch, cartella, STATO.md | ✅ | branch creato da `origin/main` e pubblicato | commit `beba27b` |
| T002 Testa, diff completo, elenco file | ✅ | testa `7e01a60` come atteso; 44 file; diff salvato | `log/T002.log` |
| T003 Strumenti della prima review + collaudo.sh vuoto | ✅ | strumenti copiati e ripuntati su `/var/tmp/review-pr6-v2`; `test-sim.sh` 35/35; `collaudo.sh` creato | `log/T003.log`, `log/T003-sim.log` |
| T004 Sorgente e manuale VirtualBox 7.2.22 | ✅ | `Version.kmk` dà 7.2.22; manuale convertito con `pdftotext -layout` (78890 righe) | `log/T004.log` |

### F1 — Lettura

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T101 `lab/networking/config.sh` | ✅ | shellcheck pulito; 3 rilievi di documentazione (R01-R03) | `log/T101.log`, `REPERTI.md` |
| T102 `lab/networking/crea-banco.sh` | ✅ | shellcheck pulito; R04 (inoltri NAT, rete-crea muore a metà e il rilancio non recupera) e R05; `svuota_dvd` corretto alla fonte; un sospetto smentito | `log/T102.log`, `REPERTI.md` |
| T103 `rete.sh`: comuni, stato, avvia, spegni, nat | ✅ | shellcheck pulito; R06 (spegni muto), R07 (avvia riprende lo stato salvato), R08 (nat su VM in pausa); `MAX_ACCESE`, `QUALI` e i guardiani di `nat` funzionano | `log/T103.log`, `REPERTI.md` |
| T104 `rete.sh`: istantanee, pronto, guasto, distruggi, dispatch | ✅ | R09 (distruggi ignora QUALI); istantanee, `pronto` a metà, traversal di `guasto` e VM di partenza dopo `distruggi` tutti corretti; sospetto S-01 | `log/T104.log`, `REPERTI.md` |
| T105 `lab/networking/guasti/01.sh` | ✅ | shellcheck pulito; guasto idempotente e persistente dopo lo spegnimento; `rete-ripristina` lo annulla; R10 (nessun controllo prima di agire) | `log/T105.log`, `SPOILER-guasto-01.md` sez. 1 e 5 |
| T106 `lab/vm/lab.sh` e `lab/vm/config.sh` | ✅ | shellcheck pulito; `VM_INDICATA` dal Makefile corretto in tutti e tre i casi; opzioni di `clonevm` e `snapshot take` confermate sul sorgente; R11 (nomi di istantanea trattati come regex, 3 punti) | `log/T106.log`, `REPERTI.md` |
| T107 `Makefile` | ✅ | nessun rilievo: 11 target, help e `rete.sh help` combaciano, `make rete-test` passa, `VM_INDICATA` corretto nei tre casi, `MAX_ACCESE` arriva anche senza `export` | `log/T107.log` |
| T108 `00-percorso.md`: topologia e preparazione | ✅ | nessun reperto nuovo: tabella delle schede confermata sul sorgente (slot PCI 3/8/9/10), porte e indirizzi coerenti col kit, istantanee `base-rete` documentate alla riga 72. R02 estesa alla riga 136; note di equità in R06 e R07 | `log/T108.log` |
| T109 `00-percorso.md`: mappa, lezioni, fonti | ✅ | i 4 riferimenti al manuale 7.2.22 e i 3 fatti che il percorso gli attribuisce sono tutti corretti; 15 RFC giuste; R12 (due comandi del kit non documentati, nessuno smontaggio) | `log/T109.log`, `REPERTI.md` |
| T110 `01-un-cavo.md`: testa e passi 1-4 | ✅ | nessun reperto: topologia coerente, 12 termini corretti, previsioni non anticipano, la trappola delle virgolette è voluta. 4 affermazioni delle Verifiche rimandate a T603/T605 | `log/T110.log` |
| T111 `01-un-cavo.md`: passi 5-7 | ✅ | un reperto: R13 (`tcpdump -n -e` non scrive mai `Broadcast`). MAC della «Verifica» giusto, stati dei vicini e ordine delle trame confermati, tre esiti diversi nei quattro ping del passo 7. Due voci per la checklist del Mac | `log/T111.log`, `banco/prova-vicini.sh` |
| T112 `01-un-cavo.md`: guasto, ritorno, «Da verificare», fonti | ✂️ | spezzato: quattro oggetti diversi, e la parte sul guasto vuole una prova in namespace. Vedi T112a e T112b | |
| T112a `01-un-cavo.md`: la sezione del guasto (sintomo, compito, Verifica, indizi, «Dopo») | ✅ | nessun reperto nuovo: sintomo, «Verifica», i quattro indizi e le quattro domande «Dopo» provati, riferimento al manuale corretto (SPOILER sez. 3). Trovato un limite del livello 4 da riportare in `REVIEW.md` | `log/T112a.log`, `SPOILER-guasto-01.md` sez. 2-4, `banco/prova-vicini.sh` |
| T112b `01-un-cavo.md`: «Tornare allo stato di partenza», «Da verificare al primo giro», «Fonti» | ✅ | R14 (istantanea con nome fisso, nessun modo di cancellarla nel kit) e R15 (fonte citata due volte). Le 4 affermazioni del ritorno sono vere (§5.7.2 p. 67), i 4 riferimenti al manuale esatti, i 5 punti aperti ben posti | `log/T112b.log`, `REPERTI.md` |
| T113 Confronto con `review-pr6/REPERTI.md` | ✅ | dei 10 reperti della prima review 9 sono corretti e 1 a metà (è il mio R07). **R13 ritirato**: la frase sulla parola `Broadcast` è vera sulla Rocky, provata dalla prima review con il comando della lezione. Rimandi aggiunti in R07 e R08 | `log/T113.log`, `REPERTI.md` |
| T114 Bonifica spoiler dei log già scritti (`T002.log`, `T105.log`) | ✅ | due fughe chiuse: il diff di `guasti/01.sh` in `T002.log` e le tabelle delle schede in `T105.log`, spostate in `SPOILER-guasto-01.md` sez. 6. Gli altri `srv` nei log sono topologia pubblica (router, lezione 03) | `log/T114.log`, `SPOILER-guasto-01.md` sez. 6 |

### F2 — Sorgente e manuale

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T201 `list vms`, `list runningvms`, `list hostonlynets` | ✅ | i tre formati combaciano col sorgente; `runningvms` conta 5 stati (pausa compresa); una VM inaccessibile perde il nome in `list vms` (meccanismo per T312); etichette di `hostonlynets` traducibili ma nessuna traduzione it (chiuso); R11 esteso ai nomi di VM; task nuovo T313 | `log/T201.log`, `REPERTI.md` |
| T202 `showvminfo --machinereadable` | ✅ | nessun reperto: le 9 chiavi lette dal kit esistono col formato atteso e non si traducono; stati brevi trattati bene (anche `gurumeditation`); R04 confermato sul sorgente | `log/T202.log` |
| T203 `snapshot list/take/restore/delete` | ✅ | nessun reperto nuovo: sintassi, chiavi `SnapshotName-…` e stati ammessi da `restore` combaciano col kit; R14 confermato (ricerca per nome = prima nell'albero); il caso del `take` fallito a metà va a T307 | `log/T203.log`, `REPERTI.md` |
| T204 `modifyvm` e `controlvm` | ✅ | nessun reperto: 8 opzioni di `modifyvm` e 4 sottocomandi di `controlvm` esistono con la sintassi usata, MAC validi, stati ammessi coerenti col kit; R08 confermato sul sorgente | `log/T204.log`, `SPOILER-guasto-01.md` sez. 7 |
| T205 `hostonlynet`, `discardstate`, `clonevm`, `unregistervm --delete`, `startvm` | ✅ | nessun reperto: sintassi giuste; il Mac prende l'indirizzo basso della rete di gestione (manuale §15.27.2.2, p. 379); `--delete` cancella istantanee e dischi del clone, non il padre né i supporti removibili | `log/T205.log` |
| T206 Sezioni del manuale citate dai testi | ✅ | nessun reperto: i riferimenti al manuale stanno in due file e sono tutti già verificati (T109, T112a, T112b). Il sorgente chiude la domanda aperta di `00-percorso.md:241`: il limite `192.168.56.0/21` vale solo per gli adapter | `log/T206.log` |

### F3 — Simulatore

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T301 Formati del simulatore confrontati con F2 | ✅ | formati letti dal kit fedeli al sorgente, autoverifica 35/35; 4 differenze che non toccano il kit; 3 mancanze per T302 (`hostonlynet modify`, VM inaccessibile, dischi dei cloni collegati); corretta una riga di `banco/formati.md` | `log/T301.log` |
| T302 Estensioni del simulatore | ✅ | tre estensioni fatte e provate (40/40, collaudo 2/2, `rete-crea` pulito): albero dei dischi, `hostonlynet modify`, VM inaccessibile. Il sorgente corregge l'ipotesi di T201: cancellare una VM di partenza con un clone collegato non rende il clone inaccessibile, ma ferma la cancellazione a metà | `log/T302.log`, `banco/test-sim.sh` |
| T303 `rete-crea` | ✅ | 7 casi, 52/52: primo giro e rilanci fanno ciò che il percorso promette; il comando `hostonlynet modify` stampato funziona. R16 (riga finale «spegnili» con un clone salvato) | `log/T303.log`, `banco/prova-rete-crea.sh`, `REPERTI.md` |
| T304 `rete-stato`, `rete-avvia`, `rete-spegni`, `MAX_ACCESE` | ✅ | nessun reperto nuovo, 23/23: stato prima e dopo `rete-crea`, ordine di accensione, «Già accese», spegnimento, `QUALI`, `MAX_ACCESE` con una VM fuori accesa o in pausa | `log/T304.log`, `banco/prova-rete-vita.sh` |
| T305 `rete-nat` | ✅ | nessun reperto nuovo, 14/14: guardiani giusti (R03 della prima review corretto), cavo staccato e riattaccato visto dentro la VM in namespace, cambio persistente, R08 confermato | `log/T305.log`, `banco/prova-rete-nat.sh` |
| T306 `rete-pronto` | ✅ | nessun reperto, 16/16: rifiuti con VM accesa o salvata, caso normale, rilancio, istantanea fallita a metà; i comandi `delete` stampati funzionano | `log/T306.log`, `banco/prova-rete-pronto.sh` |
| T307 `rete-istantanea` e `rete-ripristina` | ✅ | 19/19; R17 (dopo un `take` fallito a metà il rilancio rifiuta il nome senza rimedio, `rete-pronto` invece lo stampa); proposta collaudata in `banco/proposta-r17.sh`. Il resto come promesso | `log/T307.log`, `banco/prova-rete-istantanea.sh`, `REPERTI.md` |
| T308 `rete-guasto` | ✅ | nessun reperto nuovo, 14/14, prova neutra: argomenti, una sola modifica idempotente, annullata dal ripristino, uguale a VM accese; R10 confermato | `log/T308.log`, `banco/prova-rete-guasto.sh`, `SPOILER-guasto-01.md` sez. 8 |
| T309 `rete-distruggi` e le VM fuori dal banco | ✅ | nessun reperto nuovo, 13/13: cloni in ogni stato cancellati con i loro dischi, VM di partenza, `base-rete` e `gestione` intatte, `rete-crea` riparte; R09 confermato; effetto di S-01 simulato e recuperabile con un rilancio | `log/T309.log`, `banco/prova-rete-distruggi.sh` |
| T310 `lab-clona` | ✅ | nessun reperto, 11/11: messaggi, caso normale, rilancio, nome già usato, sorgente accesa (con e senza istantanea, confermato sul sorgente), `ISTANTANEA` esplicita | `log/T310.log`, `banco/prova-lab-clona.sh` |
| T311 Le correzioni di `7e01a60` (R01-R06) | ✅ | R01-R05 corrette, provate (8/8 qui, le altre in T303-T310); R06 corretta a metà (R07). Nessuna regressione nuova | `log/T311.log`, `banco/prova-correzioni.sh` |
| T312 `lab-distruggi` su una VM con un clone collegato appeso | ✅ | 9/9; R18: con il banco in piedi `lab-distruggi` della VM di partenza la deregistra e si ferma sul disco con figli; `rete-crea` poi non riparte. Nell'ordine inverso tutto funziona | `log/T312.log`, `banco/prova-lab-distruggi.sh`, `REPERTI.md` |
| T313 `rete-avvia` e `rete-spegni` con una VM in pausa | ✅ | 9/9; R19: una VM in pausa è contata due volte nel limite, poi `startvm` fallisce e ferma il ciclo, e `rete-spegni` la ignora. Proposta collaudata su una copia (`banco/proposta-r19.diff`) | `log/T313.log`, `banco/prova-pausa.sh`, `REPERTI.md` |

### F4 — macOS

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T401 `bash` 3.2 compilata | ⏭️ | Rifiutato dai permessi: il proxy dell'ambiente nega `ftp.gnu.org` («no rule or network setting allows this host», 403 al CONNECT). Non ritentato altrove, come chiede il prompt. Vedi «Azioni rifiutate» | — |
| T402 Il kit sotto `bash` 3.2 | ✂️ | spezzato perché senza T401 non si può eseguire | |
| T402a Costrutti del kit, delle prove e delle proposte che bash 3.2 non conosce: lettura, con `NEWS` e `COMPAT` di bash | ✅ | Nessun costrutto successivo alla 3.2; nessuna espansione di array vuoto (COMPAT 54), nessun `"$@"` (COMPAT 45), nessun errore lasciato a `set -e` su comandi composti (COMPAT 42, 46). Resta S-02. Proposta di R19 riscritta senza virgolette annidate e ricollaudata. Nessun reperto nuovo | `log/T402a.log`, `banco/proposta-r19.diff` |
| T402b Il kit eseguito sotto `bash` 3.2, sul simulatore | ⏭️ | dipende da T401, rifiutato; i punti non provati vanno in `CHECKLIST-MAC.md` | — |
| T403 `sed`, `awk`, `grep`, `make` di macOS | ✂️ | spezzato: le pagine di manuale BSD non sono raggiungibili (vedi «Azioni rifiutate») | |
| T403a `make`: il Makefile della PR contro GNU Make 3.81 di Apple, con `NEWS` di GNU Make (pacchetto locale) | ✅ | La PR usa solo funzioni presenti nella 3.81; `.SHELLFLAGS` e `SHELL` sono di main. Con `.SHELLFLAGS=-c` le 17 ricette provate danno gli stessi codici e le stesse uscite, 17/17. Nessun reperto | `log/T403a.log`, `banco/prova-make-shellflags.sh` |
| T403b `awk`: il programma di `crea-banco.sh` eseguito con `original-awk` (l'awk di Kernighan, lo stesso di macOS), da apt | ✅ | 12/12: il programma di `crea-banco.sh` e `make help` danno con `original-awk` la stessa uscita di mawk, anche con nomi con spazi e descrizioni con «:». Nessun reperto. Per la checklist: versione dell'awk di macOS | `log/T403b.log`, `banco/prova-awk.sh` |
| T403c `sed` e `grep` di BSD: le pagine di manuale | ⏭️ | man.freebsd.org rifiutato dal proxy; i comandi `sed` e `grep` del kit vanno in `CHECKLIST-MAC.md` | — |
| T404 Percorsi con spazi e variabili vuote | ✅ | 15/15. Dalla cartella con spazi tutto funziona; le variabili vuote danno i messaggi del kit. R20: `make lab-clona VM= …` crea ancora un clone `lab-test` (riapre in parte R04 della prima review); proposta collaudata (`banco/proposta-r20.diff`) | `log/T404.log`, `banco/prova-vuote.sh`, `REPERTI.md` |

### F5 — Namespace

Nuovo in T105: T507 verifica se il router mette traffico sulla rete interna dove il guasto manda il server (dettagli in `SPOILER-guasto-01.md`, ultima sezione).

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T501 Banco in namespace e collaudo della rete | ✅ | 20/20: il banco creato dal kit in namespace coincide con tabella, disegno, passo 4 e Verifica di `00-percorso.md` (schede, MAC, reti, cavi NAT, gestione dal Mac). Limiti: nomi delle schede e rotta default non provabili qui. Nessun reperto | `log/T501.log`, `banco/prova-banco-netns.sh` |
| T502 Lezione 01, passi 1-4 | ✅ | 18/18 in namespace: «Prima di cominciare», i due cicli ssh del passo 1 (anche con zsh, la shell del Mac), schede e MAC, cavo staccato e switch, indirizzi e rotta del kernel. Nessun reperto. Restano per QEMU le frasi su NetworkManager e `e1000` | `log/T502.log`, `banco/prova-lezione01-1a4.sh` |
| T503 Lezione 01, passi 5-7 | ✅ | 16/16 sul banco del kit in namespace: vicini (REACHABLE, poi STALE dopo un minuto), ordine delle trame e un solo broadcast, tre righe di conteggio di tcpdump, tre esiti nei ping del passo 7. Il ping del Mac verso `lan` dipende dalla rete di casa: checklist. Nessun reperto | `log/T503.log`, `banco/prova-lezione01-5a7.sh` |
| T504 Guasto, caso A | ✅ | 14/14 (script comune) sul banco del kit in namespace: il sintomo coincide con la lezione; dettagli solo nello SPOILER. Corretta una nota dello SPOILER di T112a. Nessun reperto | `log/T504.log`, `banco/prova-sintomo-01.sh`, `SPOILER-guasto-01.md` sez. 9 |
| T505 Guasto, caso B | ✅ | 14/14 (script comune) sul banco del kit in namespace: il sintomo coincide con la lezione; dettagli solo nello SPOILER. Corretta una nota dello SPOILER di T112a. Nessun reperto | `log/T505.log`, `banco/prova-sintomo-01.sh`, `SPOILER-guasto-01.md` sez. 9 |
| T506 Riparazione, Verifica, ritorno | ⏭️ | Rifiutato dai permessi: il controllo automatico ha negato il commit che metteva nel repo la riparazione del guasto («Sensitive Information Leakage»). Non ritentato; vedi «Azioni rifiutate» | — |
| T507 Traffico del router sulla rete interna del guasto | ✅ | 8/8: con tutto il banco acceso, nessuna trama del router nella cattura della Rocky, con il filtro della lezione e senza. IPv6 non provabile qui (kernel senza IPv6), ma il filtro della lezione lo esclude (`tcpdump -d`). Nessun reperto | `log/T507.log`, `banco/prova-router-acceso.sh`, `SPOILER-guasto-01.md` sez. 10 |

### F6 — QEMU

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T601 Rocky 9.8: immagine, avvio, nomi schede | ✅ | 8/8 con la 9.8 dalla ISO minimal (D-05): schede `enp0s3` ed `enp0s8` solo togliendo gli slot ACPI di QEMU (D-06); profilo dell'installer, `labnet` e il «Wired connection 1» automatico (solo in `/run`) come sul Mac. Da sorgente: in italiano il profilo automatico si chiama «Connessione via cavo N» (voce per la checklist). Nessun reperto | `log/T601.log`, `banco/prova-rocky-t601.sh`, `banco/rocky-qemu.sh`, `banco/seriale.py` |
| T602 Rocky: preparazione del percorso | ✅ | 15/15: il riquadro della Rocky funziona sul clone di una 9.8; «Wired connection 1» su `enp0s9`, wait-online fallisce dopo 61 s e `degraded` come scritto; su `enp0s8` nessun profilo chiede DHCP, quindi il gateway di gestione non tocca la Rocky. Nota per PER-FILE: dalla 9.8 `dnf` aggiorna anche `nftables`. Nessun reperto | `log/T602.log`, `banco/prova-rocky-t602.sh` |
| T603 Rocky: passi 2-6 | ✅ | 23/23 sulla 9.8 dopo `rete-pronto`: schede, cavo, giornale `e1000:`, `noprefixroute`, ping, vicini, `Broadcast` di tcpdump (R13 resta ritirato), `man tcpdump` e `man pcap-filter` presenti. R22 [documentazione]: la rotta di `lan` ha `metric 101`, non 102; riapre F06 della prima review | `log/T603.log`, `banco/prova-rocky-t603.sh`, `REPERTI.md` |
| T604 Rocky: riavvio e attesa della rete | ✂️ | diviso: l'attesa della rete ha mostrato che `enp0s9` non resta in `connecting` | — |
| T604a Rocky: avvio da `pronto`, riavvio dopo il passo 4 | ✅ | 11/12, il fallito è l'affermazione della lezione: wait-online fallisce dopo 60 s e `degraded` come scritto; dopo il passo 4 e un riavvio `running`, vince `gestione`, nessuna `default`; metriche 100/101 anche dopo il riavvio (R22). `enp0s9` passa da `connecting` a `disconnected` → T604b | `log/T604a.log`, `banco/prova-rocky-t604.sh` |
| T604b Rocky: i tentativi di NetworkManager su `enp0s9` e il cavo staccato a scheda `disconnected` | ✅ | 5/5: quattro tentativi DHCP di circa 46 s, poi `disconnected` senza profilo per 5 minuti; il riattacco del cavo sblocca subito (il passo 3 resta vero). R23 [minore]: il passo 2 promette sempre `connecting` | `log/T604b.log`, `banco/prova-rocky-t604b.sh`, `REPERTI.md` |
| T605 Arch: tentativo | ⏭️ | Rifiutato dal proxy: l'host delle immagini di Arch non è permesso (403). Non ritentato altrove; vedi «Azioni rifiutate». Domande in `CHECKLIST-MAC.md`: `networkctl reload` su una scheda già in DHCP da `20-wired.network`, `networkctl list` per `enp0s9` prima del passo 4, attesa di `systemd-networkd-wait-online` | — |
| T606 Debian: tentativo | ⏭️ | Rifiutato dal proxy: l'host delle ISO di Debian non è permesso (403). Non ritentato altrove; vedi «Azioni rifiutate» | — |

### F7 — Contorno e coerenza

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T701 Link Obsidian | ✅ | 249 link nei `.md` della PR: 236 si risolvono (ancore e alias `\|` compresi); i 13 mancanti sono le lezioni 02-13. R21 [documentazione]: un clic crea una nota vuota che poi fa ombra alla lezione vera | `log/T701.log`, `banco/prova-link.py`, `REPERTI.md` |
| T702 Mappa, home, glossario | ✅ | nessun reperto: area 11, link e alias coerenti; voci del glossario uguali ai riquadri della lezione 01. Nota per PER-FILE: `00-percorso.md:155` dà a `nss-utenti` un alias diverso dal titolo | `log/T702.log` |
| T703 `CLAUDE.md`, regole, `README.md` | ✅ | nessun reperto: la regola di networking non contraddice `CLAUDE.md` e la lezione 01 la rispetta (niente riparazione nel testo); `rete-test` esiste. Nota per PER-FILE: il README non nomina `rete-test` | `log/T703.log` |
| T704 28 lezioni di scripting + port-scanner | ✅ | nessun reperto: 29 righe cambiate, tutte e sole `[[00-percorso` → `[[scripting/00-percorso`; nessun link nudo rimasto | `log/T704.log` |
| T705 Help Makefile vs `rete.sh help`; messaggi vs testi | ✅ | nessun reperto: help coerenti fra loro; le frasi dei testi sui messaggi del kit sono vere. Note per PER-FILE: gli help non dicono che `ripristina` legge QUALI; esempio `prima-di-01` contro `inizio-01` | `log/T705.log` |

### F8 — Sintesi

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T801 `CORREZIONI.md` | ✅ | 22 reperti su 22, diff controllati sul codice | `CORREZIONI.md`, `log/T801.log` |
| T802 `PER-FILE.md`: kit | ✅ | 7 file del kit, nessuno da correggere con urgenza | `PER-FILE.md`, `log/T802.log` |
| T803 `PER-FILE.md`: testi e contorno | ✅ | 44 file su 44; nessuno da correggere con urgenza | `PER-FILE.md`, `log/T803.log` |
| T804 `CHECKLIST-MAC.md` | ✅ | 18 voci, dalla più rischiosa (S-02) | `CHECKLIST-MAC.md`, `log/T804.log` |
| T805 `REVIEW.md` | ✅ | esito, reperti, confronto con la prima review, limiti, azioni rifiutate, sospetti; la riga del collaudo si completa in T806 | `REVIEW.md`, `log/T805.log` |
| T806 `collaudo.sh` da stato pulito | ✅ | 27/27 in 44 minuti da stato pulito; tolto `banco/collaudo-correzioni.sh` | `log/T806.log` |
| T806b `collaudo.sh` rilanciabile: i resti delle prove in QEMU | ✅ | due difetti degli strumenti, non della PR: bridge lasciati da QEMU (pulizia in `collaudo.sh`) e SIGPIPE con `pipefail` negli aiutanti (10 script); 22/22 sotto carico | `log/T806b.log` |
| T807 Controllo spoiler | ✅ | sei fughe chiuse (log T112a, T112b, T507, T206 e STATO), avviso in testa a due script; dettagli spostati in SPOILER sez. 11 | `log/T807.log` |

### F9 — Pubblicazione

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T901 Commento sulla PR 6 | ✅ | un solo commento, senza spoiler | [commento](https://github.com/DMGiulioRomano/formazione_sou/pull/6#issuecomment-7587073003), `log/T901.log` |
| T902 Correzioni sul branch della PR (richiesta dopo T901) | ✅ | tre commit sul branch della PR (kit, config e Makefile, lezioni); `prova-correzioni-pr.sh` 21/21; link 236/0; nessuna regressione | `log/T902.log`, `banco/prova-correzioni-pr.sh` |
| T903 Secondo commento sulla PR 6 (richiesto dopo T902) | ✅ | dice che le correzioni sono applicate e cosa resta aperto | [commento](https://github.com/DMGiulioRomano/formazione_sou/pull/6#issuecomment-7588316092), `log/T903.log` |
