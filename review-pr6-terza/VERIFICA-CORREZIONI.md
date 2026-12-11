# Verifica delle correzioni R01-R23

Testa della PR: `6502079`. Base del confronto: `7e01a60`, la testa della
seconda review. Commit di correzione: `da9f32e` (kit), `9254a06` (`config.sh`
e `Makefile`), `0918cf4` (percorso e lezione 01).

Esiti: **corretto** (il difetto non c'è più e la correzione non ne apre altri),
**incompleto** (il difetto resta in parte), **regressione** (la correzione
rompe qualcosa che prima funzionava). I numeri T01-T07 sono i reperti di
questa review, in `REPERTI.md`.

Livelli: 1 lettura, 2 sorgente o manuale di VirtualBox 7.2.22, 3 simulatore,
4 namespace di rete, 5 QEMU.

`prova-correzioni-pr.sh` è la prova della seconda review per le correzioni:
sulla testa passa 21/21 (`log/T106.log`). Le altre prove sono in `banco/`.

| R | Dove | Esito | Prova | Livello |
|---|---|---|---|---|
| R01 | `config.sh` | corretto: `MAC_PREFISSO` ora si sovrascrive da ambiente, come dice il commento | `prova-correzioni-pr.sh`, due casi; `log/T104.log` | 1, 3 |
| R02 | `config.sh`, `00-percorso.md:139` | corretto: il DHCP di `gestione` è attribuito a `vmnet` | `ConsoleImplConfigCommon.cpp:3284`, `DrvVMNet.m:362-364`; `log/T104.log`, `log/T105a.log` | 2 |
| R03 | `config.sh` | corretto: il vincolo `/21` è attribuito agli host-only adapter | `HostOnlyNetworkImpl.cpp:229-239`; `log/T104.log` | 2 |
| R04 | `crea-banco.sh` | corretto: le regole del banco si cancellano su ogni scheda, il rilancio finisce | `prova-terza.sh` B1, B2; `NATEngineImpl.cpp:312-318` per il nome uguale su due schede; `log/T101.log` | 2, 3 |
| R05 | `crea-banco.sh:51-55` | **incompleto** dopo il merge con `main`: non suggerisce più Debian, ma per `lab-arch` rimanda al port scanner, che in `main` non la usa più (T01) | `prova-terza.sh` H1 (fallisce sulla testa, passa con la proposta); `log/T101.log` | 3 |
| R06 | `rete.sh`, `rete-spegni` | corretto: dice quali VM non spegne ed esce con un errore. Nel codice nuovo, un bordo: a una VM in `gurumeditation` consiglia di riprovare, e riprovare non serve (T03) | `prova-correzioni-pr.sh`; `prova-stuck.sh` S1; `ConsoleImpl.cpp:2333-2335`; `log/T102.log` | 2, 3 |
| R07 | `rete.sh`, `rete-avvia` | corretto: avvisa che la VM salvata riprende dov'era | `prova-correzioni-pr.sh`; `log/T102.log` | 3 |
| R08 | `rete.sh`, `rete-nat` | corretto: rifiuta una VM in pausa con un messaggio del kit | `prova-correzioni-pr.sh`; `log/T102.log` | 3 |
| R09 | `rete.sh:335-350`, `rete-distruggi` | **regressione**: `QUALI` ora conta, ma accetta VM fuori dal banco, e con «y» le cancella; su una VM di partenza si ferma a metà e rompe `rete-crea` (T02). Per le VM del banco è corretto | `prova-terza.sh` A1, A2 (falliscono sulla testa, passano su `7e01a60` e con la proposta), A4; `log/T102.log` | 3 |
| R10 | `guasti/01.sh` | corretto: controlla lo stato prima di agire, con messaggi che non rivelano il guasto | `prova-terza.sh` D; il ramo «in pausa» sul sorgente, in `SPOILER-guasto-01.md` sez. 1; `log/T103.log` | 2, 3 |
| R11 | `rete.sh`, `crea-banco.sh`, `lab.sh` | corretto: i nomi si confrontano alla lettera. La `sed` nuova va provata sul `sed` di macOS (checklist) | `prova-correzioni-pr.sh` (`pronto.1`, `net.arch`); `prova-terza.sh` G1, G2; `log/T103.log` | 1, 3 |
| R12 | `00-percorso.md` | corretto: `rete-nat`, `rete-distruggi` e lo smontaggio sono documentati, e i comandi funzionano nell'ordine scritto | `prova-testi.sh` R12; `SnapshotImpl.cpp:3736-3740`, manuale §15.27.2.4; `log/T105a.log` | 2, 3 |
| R13 | — | ritirato nella seconda review | — | — |
| R14 | `01-un-cavo.md:44` | **incompleto**: al secondo giro la lezione dà due strade; «toglila e rilancia» rifà `inizio-01` da uno stato che non è quello di partenza, «riparti da quella vecchia» non dà il comando (T06) | `prova-testi.sh` R14; `log/T105a.log` | 3 |
| R15 | `01-un-cavo.md:403` | corretto: `ip-neighbour(8)` una volta sola | lettura; `log/T105a.log` | 1 |
| R16 | `crea-banco.sh` | corretto: con un clone salvato o in pausa la riga del clone dice che cosa fare, la riga finale è neutra | `prova-terza.sh` C2, C3; `log/T101.log` | 3 |
| R17 | `rete.sh`, `rete-istantanea` | corretto: dopo un fallimento a metà stampa il rimedio. Nota: i comandi stampati non hanno virgolette, sbagliati solo per nomi con spazi, che kit e lezioni non usano | `prova-correzioni-pr.sh`; `log/T102.log` | 3 |
| R18 | `00-percorso.md:76-77` | corretto come testo: il riquadro avvisa che i cloni dipendono dalle VM di partenza. Il codice non ha guardie, come proposto dalla seconda review; T02 apre un'altra strada allo stesso danno | lettura; `log/T105a.log` | 1 |
| R19 | `rete.sh`, `rete-avvia` e `rete-spegni` | corretto: una VM in pausa non conta due volte e non ferma il ciclo | `prova-correzioni-pr.sh`; `prova-pausa.sh` della seconda review; `log/T102.log`, `log/T106.log` | 3 |
| R20 | `Makefile:92` | corretto: `VM` vuota o di soli spazi è rifiutata | `prova-terza.sh` E1-E3; `$(and)` nelle NEWS di GNU Make 3.81; `log/T104.log` | 1, 3 |
| R21 | `00-percorso.md`, `01-un-cavo.md` | corretto: nessun link a lezioni che non esistono | `prova-link.py` della seconda review sul merge di prova, 238 link, 0 problemi; `log/T105a.log` | 1 |
| R22 | `01-un-cavo.md:210` | corretto: «101 se hai seguito il percorso»; la Rocky dà `metric 101` al passo 4 e dopo il riavvio | `prova-rocky-t603.sh`, `prova-rocky-t604.sh` della seconda review, su una Rocky 9.8 reinstallata (D-04); `log/T105b.log` | 5 |
| R23 | `01-un-cavo.md:123` | corretto: la riga descrive `connecting` con il profilo, oppure `disconnected` senza, e il ciclo dei tentativi; la Rocky mostra i due stati, quattro tentativi da circa 46 s e la ripresa dopo il riattacco | `prova-rocky-t603.sh`, `t604.sh`, `t604b.sh` della seconda review; giornale di NetworkManager in `log/T105b.log` | 5 |
