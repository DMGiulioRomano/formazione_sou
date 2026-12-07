# Review della PR 6 — stato

- **Testa della PR verificata:** `53c8ced` (branch `pino/funny-bardeen-556phc`), 2026-12-07.
- **Base:** `origin/main` a `6cea461` (la PR ha fuso main a `ce0e565`; i due commit nuovi di main toccano solo il ripasso).
- **Blocco corrente:** Z
- **Worktree della PR:** `git worktree add ../pr6 origin/pino/funny-bardeen-556phc` (sola lettura).

## Ricostruire in un container nuovo

1. `review-pr6/banco/prepara-container.sh` (pacchetti, versioni in `/var/tmp/review-pr6/versioni.txt`).
2. Worktree della PR in `../pr6`.
3. Sorgente di VirtualBox: `curl -o /var/tmp/review-pr6/VirtualBox-7.2.22.tar.bz2 https://download.virtualbox.org/virtualbox/7.2.22/VirtualBox-7.2.22.tar.bz2`, estratti `Frontends/VBoxManage`, `Main`, `Devices/Network/DevE1000.cpp`, `Config.kmk`. Manuale: `UserManual.pdf` della stessa cartella, `pdftotext -layout`.

4. Simulatore: `source review-pr6/banco/env.sh`, poi `banco/test-sim.sh` e `banco/test-netns.sh` (livelli 2 e 3).

5. QEMU: immagine `Rocky-9-GenericCloud-Base.latest.x86_64.qcow2` da `dl.rockylinux.org` in `/var/tmp/review-pr6/img/rocky9.qcow2`; `banco/qemu-rocky.sh seed`, `avvia` (con `smm=off`, `-cpu Nehalem`, senza hotplug ACPI dei PCI per avere `enp0sN`); dentro: `grubby --remove-args=net.ifnames=0`, rete di cloud-init disattivata, profilo `System eth0` tolto, riavvio.

## Decisioni

- D-01: il branch di review non esisteva: creato da `origin/main` (6cea461).
- D-03: F03 — l'immagine cloud usa `net.ifnames=0` e QEMU espone gli slot PCI in ACPI (`ens3`…): tolti tutti e due per avere i nomi di VirtualBox; differenze annotate in REVIEW, «Limiti».
- D-02: il commit (e quindi il push) su `review/pr6-networking` è stato rifiutato dal controllo dei permessi della sessione. Il lavoro resta nel container, non committato; lo segnalo all'utente alla fine. Se il container si perde, si riparte da A01. Poi l'utente ha consentito commit, push e commento: tutto pubblicato in Z03-Z04.

## Sospetti dalla lettura (A04-A06), con il task che li prova

- L1 (B03, D02): il controllo dei conflitti in `crea-banco.sh:63` guarda solo `LowerIP` nella stessa /24 di `list hostonlynets`; ignora `hostonlyifs`, maschere più larghe e interfacce del Mac (S1).
- L2 (B02, D01): `svuota_dvd` dipende dalla chiave `"<ctl>-IsEjected-<porta>-<disp>"`: va verificato quando viene stampata (anche a lettore vuoto?).
- L3 (B02, D01, D03): gli inoltri si leggono da `Forwarding(N)="nome,..."`: formato da verificare.
- L4 (B02, D05): `rete-stato` cerca il nome della rete con `(intnet|hostonly[a-z-]*)N=`: chiave della host-only network da verificare.
- L5 (D14): `*_ID` non è controllato (oltre 255 il MAC esce di 7 byte?); `mac()` stampa maiuscole.
- L6 (B03, D12): `spento` accetta `aborted` ma non `saved`; `tutte_spente` rifiuta solo `running` e `paused`.
- L7 (B02, D04): `list runningvms` conta anche le VM in pausa? Il conteggio di `MAX_ACCESE` ne dipende.
- L8 (D06): `rete-nat` accetta qualunque VM (S3).
- L9 (D10): `fai_istantanea` a metà lascia `pronto` su alcune VM e cavi già staccati (S5).
- L10 (B03, D13): `distruggi` fa `poweroff`, aspetta 1 s e chiama `unregistervm --delete`: la sessione può essere ancora bloccata; con istantanee (S9).
- L11 (D04): `cmd_spegni` ignora le VM in pausa; `cmd_avvia` su una VM in pausa chiama `startvm`.
- L12 (B03): `controlvm` salva la configurazione? (S8) Determina il comportamento del guasto dopo lo spegnimento.
- L13 (D07): `make lab-clona` senza `VM` usa `lab-test` del Makefile (S2); se `lab-test` esiste esce con 0 dicendo «salto».
- L14 (D07): `lab.sh clona` con la `VM` già esistente esce con 0 anche se non è un clone di `SORGENTE` (in `crea-banco` è voluto).
- L15 (D07): il nome dell'istantanea entra nella regex senza escape.

## Task

| Task | Stato | Esito | Log |
|---|---|---|---|
| A01 | ✅ | branch, worktree, testa 53c8ced confermata | — |
| A02 | ✅ | strumenti installati; versioni in log | log/A02.log |
| A03 | ✅ | rete-test passa; lab-test si ferma al passo 5 (VBoxManage assente): rilanciare dopo C02; nessun marcatore di conflitto | log/A03.log |
| A04 | ✅ | letti crea-banco.sh e config.sh: sospetti nuovi L1-L6 sotto | — |
| A05 | ✅ | letto rete.sh: sospetti L7-L12 sotto | — |
| A06 | ✅ | letti lab.sh clona, Makefile, lab/vm/config.sh: L13-L15 | — |
| A07 | ✅ | guasto letto: note solo in SPOILER | — |
| A08 | ✅ | link: mancano solo le lezioni 02-13 (atteso); nessun `[[00-percorso` nudo rimasto; home, CLAUDE.md, rules, glossario e tabelle coerenti con config.sh | log/A08.log |
| B01 | ✅ | sorgente 7.2.22 in /var/tmp/review-pr6/src; LATEST.TXT = 7.2.22 | — |
| B02 | ✅ | formati in banco/formati.md; le letture del kit corrispondono | banco/formati.md |
| B03 | ✅ | sintassi giusta; S8: controlvm salva la configurazione; S9: --delete toglie anche i differenziali delle istantanee; S1: su macOS niente host-only adapter (manuale), resta il caso di un'altra interfaccia del Mac → checklist | banco/formati.md |
| B04 | ✅ | manuale 7.2.22 (19/10/2026): §9.3 p.145, tab. 6 p.146, §9.8 p.153, §15.12.2.13-14 p.313, §15.8, §15.27, §13.7.9: tutto come citato | — |
| C01 | ✅ | banco/sim/VBoxManage (Python), stato in $VBOXSIM_DIR/state.json | — |
| C02 | ✅ | 35 prove su 35 (banco/test-sim.sh); lab-test con il simulatore passa (resto di A03) | log/C02.log, log/A03-bis.log |
| C03 | ✅ | 13 prove su 13 (banco/test-netns.sh): accensione, nomi, MAC, cavo, cambio di rete, spegnimento, ripristino | log/C03.log |
| D01 | ✅ | rc 0; base-rete sulle tre VM di partenza (per il resto invariate); cloni come la tabella: tipi, reti, cavi, MAC, sola regola ssh sulla porta giusta, RAM, 1 CPU, DVD vuoti | log/D01.log |
| D02 | ✅ | rifiuta un'altra rete con LowerIP su .56; non vede una rete più larga (R01) né controlla una GESTIONE esistente (R02); host-only adapter: non esistono su macOS | log/D02.log |
| D03 | ✅ | rilancio: rc 0, niente ricreato, schede identiche, 1 sola regola per clone (S10 no); deriva corretta; clone acceso saltato con messaggio e rc 1 | log/D03.log |
| D04 | ✅ | avvio, MAX_ACCESE (rifiuta senza accendere), «Già accese», QUALI vuota/spazi/inesistente/una: come previsto; una VM in pausa conta due volte (nota in R06/D12) | log/D04.log |
| D05 | ✅ | tipo, rete (anche host-only), cavo e MAC giusti, spente e accese; MAC senza «:» e maiuscoli | log/D05.log |
| D06 | ✅ | off/on a VM spenta e accesa, visti da rete-stato e dal namespace; usi sbagliati rifiutati; VM fuori dal banco accettata → R03 | log/D06.log |
| D07 | ✅ | casi d'errore giusti; senza VM nasce lab-test → R04 | log/D07.log |
| D08 | ✅ | il cambio con controlvm si vede subito e resta dopo lo spegnimento (come da sorgente, S8) | log/D08.log |
| D09 | ✅ | torna subito; rete-stato mostra running e poi poweroff; rete-pronto intanto rifiuta | log/D09.log |
| D10 | ✅ | cavi e pronto giusti; secondo lancio «già chiusa»; rete-crea non tocca le schede; fallimento a metà → R05 | log/D10.log |
| D11 | ✅ | messaggi d'uso, nome già usato, ripristino rifiutato a VM accesa e con nome mancante senza toccare niente; caso buono | log/D11.log |
| D12 | ✅ | saved passa per spenta → R06; paused: errori grezzi di VBoxManage ma nessuna modifica | log/D12.log |
| D13 | ✅ | n annulla; y toglie i cloni e i loro dischi, restano base-rete, VM di partenza e gestione (S9 no); con sblocco lento della sessione si ferma a metà → checklist | log/D13.log |
| D14 | ✅ | secondo banco: rifiuta su .56, funziona su .57, distruggi tocca solo il secondo | log/D14.log |
| E01 | ✅ | pronto, inizio-01 e avvio come nel testo; sshd nei namespace con il nome della VM | log/E01.log |
| E02 | ✅ | il primo ciclo stampa due volte il nome del Mac (espansione locale), il secondo nome e schede | log/E02.log |
| E03 | ✅ | 4 righe; enp0s3 DOWN con NO-CARRIER; MAC come nel testo (nei namespace i nomi hanno il suffisso @ifN) | log/E02.log |
| E04 | ✅ | ip monitor: NO-CARRIER poi LOWER_UP; la Arch resta UP; giornale del kernel → F/checklist | log/E04.log |
| E05 | ✅ | indirizzi e rotte proto kernel, nessuna default (metrica e noprefixroute di NM → F) | log/E05.log |
| E06 | ✅ | vuota → REACHABLE con 08:00:27:00:14:03 → STALE dopo 34 s; la Rocky ha la Arch STALE | log/E06.log |
| E07 | ✅ | 8 trame: 1 broadcast ARP, risposta, 2 coppie ICMP, a +5 s richiesta ARP unicast della Rocky e risposta; tre righe di conteggio | log/E07.log |
| E08 | ❌ | il sintomo del testo non è sempre quello osservato: vedi SPOILER, R07; gli indizi portano alla causa | log/E08.log |
| E09 | ❌ | riparazione e ping giusti; la Verifica chiede uno stato che arriva dopo qualche secondo: R08; persistenza e Dopo in SPOILER | log/E09.log |
| E10 | ✅ | a VM spenta funziona; LEZIONE vuota, 1, «01 » → uso; 99 → «non ha un guasto»; rc 1 (make 2) | log/E10.log |
| E11 | ✅ | rete-spegni; ripristino rifiutato finché le VM non sono spente, poi inizio-01 su tutte e due, indirizzi del passo 4 tolti | log/E11.log |
| R01 | ✅ | REVIEW.md e CHECKLIST-MAC.md provvisori; commit e push non possibili (D-02) | — |
| F01 | ✅ | Rocky 9.9 (immagine cloud) in QEMU TCG: 1° approccio fermo nel BIOS (SMM, -cpu max), 2° (smm=off, -cpu Nehalem) ok; SSH dopo 195-200 s | log/F01.log |
| F02 | ✅ | cloud.debian.org, deb.debian.org, geo.mirror.pkgbuild.com: nessuna risposta (000) → Debian e Arch saltati (F04, F05) | log/F02.log |
| F03 | ✅ | nomi enp0s3/8/9 (dopo D-03); NM: System enp0s3, labnet, Wired connection 1 su enp0s9; dnf solo installazioni; labnet: rc 10 se manca; gestione vince al riavvio, nessuna default da enp0s8; wait-online 1 min e failed → R09 | log/F03.log, log/F03-dnf.log |
| F04 | ⏭️ | host di Debian bloccati (F02): voci in CHECKLIST-MAC.md | — |
| F05 | ⏭️ | host di Arch bloccati (F02): voci in CHECKLIST-MAC.md | — |
| F06 | ✅ | Rocky vera + Arch nel namespace sul bridge lan: giornale del driver e reazione di NM come previsto; metrica 102 e noprefixroute; tcpdump scrive «Broadcast» → R10 | log/F06.log |
| Z01 | ✅ | CHECKLIST-MAC.md definitiva: 17 voci, dal più rischioso | — |
| Z02 | ✅ | REVIEW.md definitivo | — |
| Z03 | ✅ | nessuno spoiler in REVIEW, REPERTI, CHECKLIST e STATO; commit e push fatti dopo il consenso dell'utente (D-02) | — |
| Z04 | ✅ | un commento sulla PR 6 | — |

## Correzioni (dopo la review)

Su richiesta dell'utente, R01-R10 corretti sul branch `review/pr6-correzioni`, partito dalla testa della PR (`53c8ced`), commit `7e01a60`; worktree in `/home/user/fix-pr6`. Collaudo sul simulatore: `banco/collaudo-correzioni.sh`, uscita in `log/correzioni.log` (tutti i casi dei reperti R01-R06 si comportano come atteso; `make rete-test` passa). R09 è corretto nel testo del percorso (comportamento atteso), non con un profilo in più sulla Rocky, che non è stato provato.
