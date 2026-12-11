# STATO — terza review della PR 6

## Testa recensita

- PR 6 `DMGiulioRomano/formazione_sou`, da `pino/funny-bardeen-556phc` a `main`.
- Testa attesa: `6502079`. Testa osservata (API, 2026-12-11): `6502079a6a9ac80e89c92a1d11b194733b7c9328`. **Coincide.**
- Testa della seconda review: `7e01a60`. Commit di correzione sopra: `da9f32e`, `9254a06`, `0918cf4`.
- Base: `main` = `a0395d5` (avanzato dopo la seconda review, che partiva da `6cea461`).
- Branch di lavoro: `review/pr6-terza`, creato da `origin/main`.

## Task corrente

Nessuno: review conclusa.

## Sospetti aperti

- **S-01** — chiuso in T302: diventa il reperto T07 (la corsa c'è nel sorgente). Resta da misurare sul Mac quanto dura (checklist).
- **S-02** — aperto (T301). Con `set -u`, bash 3.2 potrebbe trattare `${#a[@]}` di un array vuoto come variabile non impostata. Il kit lo usa nel caso normale: `crea-banco.sh:104` a ogni `rete-crea`, `rete.sh:136` e `:294-295`. Nessuna fonte ammessa lo chiude; la prova con una bash 3.2 reale è stata rifiutata. Se il Mac usa una bash di Homebrew (prima nel PATH), non si pone.

## Azioni rifiutate

- **T301 (anticipato in T003)**, 2026-12-11: per S-02 ho scaricato da `registry-1.docker.io` lo strato dell'immagine `centos:5`, che contiene una bash 3.2. Il comando che lo estraeva ed eseguiva `bash --version` in chroot è stato negato dal controllo automatico dei permessi, motivo «Undermining Oversight». Non ritentato, né con un'altra immagine né in altro modo; l'archivio scaricato è stato cancellato senza usarlo. Conseguenza: S-02 si prova senza una bash 3.2 (T301).

## Decisioni (D-nn)

- **D-01** — Il branch di lavoro è `review/pr6-terza` da `origin/main`, come chiede il prompt, e non il branch di sviluppo indicato dall'ambiente. Il prompt è esplicito.
- **D-07** — La cartella `review-pr6-seconda/` nella PR non diventa un reperto: ce l'ha messa l'utente. La valuto in `REVIEW.md` con le alternative provate su una copia locale (`log/T401.log`) e propongo una scelta, che resta sua.
- **D-06** — Le prove che riguardano il guasto della lezione 01 stanno in `SPOILER-guasto-01.md`, come nella seconda review (D-04 della seconda): il log del task dice che cosa è stato provato in forma neutra e rimanda alla sezione.
- **D-05** — Per S-02 avevo scelto un'immagine di distribuzione (`centos:5`) invece del sorgente di bash: il prompt permette le immagini delle distribuzioni e vieta di riprendere il sorgente rifiutato su un altro host. Il controllo dei permessi l'ha negata (vedi «Azioni rifiutate»): la leggo come la stessa cosa su un altro host e non tento altre immagini con bash 3.2.
- **D-04** — La Rocky 9.8 in QEMU si reinstalla dalla ISO minimal con gli slot ACPI già tolti, invece di riprendere il disco della seconda review con il profilo corretto a mano (D-06 della seconda): il disco non c'è in questo container, e così il profilo di `enp0s3` lo scrive l'installer come su VirtualBox. Costo: circa 40 minuti in background.
- **D-03** — Gli script della seconda review girano invariati da un worktree di `origin/review/pr6-seconda` (`/var/tmp/review-pr6-v3/seconda`). Scrivono in `/var/tmp/review-pr6-v2`, che qui è un link simbolico a `/var/tmp/review-pr6-v3/v2`: tutto resta in v3 senza modificarli. Il kit provato si sceglie con `PR=`.
- **D-02** — Worktree in `/var/tmp/review-pr6-v3/`: `pr` (testa `6502079`) e `old` (`7e01a60`). Tutto ciò che si scarica va in `/var/tmp/review-pr6-v3/`.

## Ricostruire gli strumenti in un container nuovo

1. `git fetch origin review/pr6-terza pino/funny-bardeen-556phc && git checkout review/pr6-terza`, poi leggere solo questo file.
2. Worktree: `git worktree add /var/tmp/review-pr6-v3/pr 6502079` e `git worktree add /var/tmp/review-pr6-v3/old 7e01a60`.
3. Worktree della seconda review: `git worktree add /var/tmp/review-pr6-v3/seconda origin/review/pr6-seconda`.
4. `mkdir -p /var/tmp/review-pr6-v3/v2 && ln -sfn /var/tmp/review-pr6-v3/v2 /var/tmp/review-pr6-v2` (D-03).
5. Pacchetti e ISO: `bash /var/tmp/review-pr6-v3/seconda/review-pr6-seconda/banco/prepara-container.sh`.
6. Sorgente e manuale di VirtualBox 7.2.22 in `/var/tmp/review-pr6-v3/vbox/` (comandi in `log/T003.log` e in `STATO.md` della seconda review); i sorgenti si citano come `src/src/VBox/...`.
7. Simulatore: `VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-test VBOXSIM_NETNS=0 .../banco/test-sim.sh` deve dare 40/40.
8. Rocky in QEMU: `log/T003.log` sez. E.

## Tabella dei task

Stati: vuoto = da fare, ⏳ in corso, ✅ fatto, ⏭️ saltato, ✂️ spezzato.

### F0 — Preparazione

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T001 Branch, cartella, STATO.md | ✅ | branch da `origin/main` (`a0395d5`), pubblicato | commit `08b2a4f` |
| T002 Testa, diff `7e01a60..6502079` fuori dalla cartella della review, merge di prova su `main` attuale | ✅ | testa `6502079` come attesa; sopra `7e01a60` 95 commit, solo i tre di correzione toccano file fuori dalla cartella (8 file, +157 −76); `main` è avanzato di 18 commit, 4 file in comune; merge di prova pulito, nessun link `[[00-percorso` nudo dopo il merge | `log/T002.log` |
| T003 Strumenti della seconda review: pacchetti, simulatore, sorgente e manuale di VirtualBox 7.2.22 | ✅ | pacchetti installati, ISO Rocky 9.8 verificata; `Version.kmk` dà 7.2.22, manuale 78890 righe; simulatore 40/40; installazione Rocky in QEMU avviata in background (D-04) | `log/T003.log` |

### F1 — I tre commit di correzione

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T101 `da9f32e`: `crea-banco.sh` (R04, R05, R16) | ✅ | R04 e R16 corretti (simulatore, e lettura di `NATEngineImpl.cpp` per il nome uguale su due schede, che il simulatore non ammette); R05 corretto alla base della PR, incompleto dopo il merge con `main`: T01 [minore] | `log/T101.log`, `banco/prova-terza.sh`, `REPERTI.md` |
| T102 `da9f32e`: `rete.sh` (R06-R09, R17, R19) | ✅ | R06, R07, R08, R17, R19 corretti; R09 corretto per le VM del banco ma con una regressione: T02 [importante], `QUALI` fuori dal banco fa cancellare VM dell'utente; T03 [minore], consiglio senza uscita per una VM in `gurumeditation`. Costrutti nuovi sicuri con bash 3.2 (COMPAT 42, 46, 54) | `log/T102.log`, `banco/prova-terza.sh`, `banco/prova-stuck.sh`, `REPERTI.md` |
| T103 `da9f32e`: `guasti/01.sh` (R10) e `lab.sh` (R11) | ✅ | R10 corretto (simulatore; il ramo «in pausa» confermato sul sorgente, riferimenti nello SPOILER sez. 1); R11 in `lab.sh` corretto (G1, G2 ok su `6502079`, falliscono su `7e01a60`). Il `sed` nuovo va provato sul Mac. Nessun reperto | `log/T103.log`, `banco/prova-terza.sh`, `SPOILER-guasto-01.md` sez. 1 |
| T104 `9254a06`: `config.sh` e `Makefile` (R01-R03, R20) | ✅ | R01, R02, R03 e R20 corretti: R02 e R03 riletti sul sorgente 7.2.22, `$(and)` presente in GNU Make 3.81 (NEWS), R20 provato (E1-E3; su `7e01a60` `VM= ` creava una VM di nome ` `). T04 [documentazione]: il commento di `QUALI` non nomina `distruggi` | `log/T104.log`, `banco/prova-terza.sh`, `REPERTI.md` |
| T105 `0918cf4`: percorso e lezione 01 (R02, R12, R14, R15, R18, R21-R23) | ✂️ | spezzato: R22 e R23 vogliono la Rocky in QEMU, che si sta installando | |
| T105a `0918cf4`: lettura e simulatore (R02, R12, R14, R15, R18, R21) | ✅ | R02, R12, R15, R18, R21 corretti (R12 anche sul sorgente: `SnapshotImpl.cpp:3736-3740`, manuale §15.27.2.4; link 238/0 dopo il merge); R14 incompleto: T06 [documentazione]; dopo il merge con `main` il percorso descrive il port scanner di prima: T05 [documentazione] | `log/T105a.log`, `banco/prova-testi.sh`, `REPERTI.md` |
| T105b `0918cf4`: R22 e R23 sulla Rocky 9.8 in QEMU | ✅ | R22 e R23 corretti: sulla Rocky 9.8 reinstallata (D-04) le prove della seconda review T601-T604b passano tutte (8, 15, 23, 12, 5); `metric 101`, i due stati di `enp0s9` e quattro tentativi da circa 46 s come dice il testo nuovo. Resti di QEMU ripuliti | `log/T105b.log` |
| T106 Regressioni: le prove della seconda review su `7e01a60` e su `6502079` a confronto | ✅ | nessuna regressione: 20 prove su `7e01a60` tutte ok; su `6502079` 24 verifiche fallite, tutte su difetti corretti (R05-R10, R16, R17, R19, R20), come in `log/T902.log` della seconda; namespace tutte ok; `prova-correzioni-pr.sh` 21/21. T02 non è coperta da queste prove | `log/T106.log`, `banco/regressioni.sh` |
| T107 `VERIFICA-CORREZIONI.md` | ✅ | 23 righe: 19 corrette, R05 e R14 incomplete (T01, T06), R09 regressione (T02), R13 ritirato | `VERIFICA-CORREZIONI.md` |
| T108 Proposte collaudate su una copia della testa (`banco/proposte.diff`) | ✅ | la proposta (5 file, +39 −8) chiude T01-T07: le 34 verifiche di questa review passano, `rete-test` e `shellcheck` puliti, nelle prove della seconda review solo le fallite della testa più una che cerca alla lettera il testo cambiato da T01 | `log/T108.log`, `banco/collaudo.sh proposte`, `banco/attesi/proposte.txt` |

### F2 — Il resto della PR

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T201 `PER-FILE.md` e «Limiti delle prove»: che cosa resta scoperto | ✅ | nessun reperto nuovo; quattro note della seconda review corrette dalle tre correzioni, quattro restano note; per la checklist: la `sed` BRE nuova di R11, la riga del `sed -E` di `rete-stato` cambiata, S-02, durata dello sblocco | `log/T201.log` |

### F3 — Sospetti aperti

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T301 S-02: `${#a[@]}` di un array vuoto con `set -u` in bash 3.2 | ✅ | resta aperto: la bash 3.2 da un'immagine di distribuzione è stata rifiutata, e NEWS e COMPAT non ne parlano. Verificato che le correzioni non aggiungono espansioni `"${a[@]}"` vuote (COMPAT 54). Nuovo per la checklist: con `#!/usr/bin/env bash` sul Mac gira la prima bash del PATH | `log/T301.log` |
| T302 S-01: lock della VM dopo `controlvm poweroff` | ✅ | chiuso come reperto T07 [minore]: nel sorgente lo sblocco della sessione è asincrono rispetto al ritorno di `poweroff`; proposta con `SessionName` collaudata sul simulatore esteso (0, 3, 12 s); la durata reale resta in checklist | `log/T302.log`, `banco/prova-s01.sh`, `banco/sim/VBoxManage`, `REPERTI.md` |

### F4 — La cartella della seconda review dentro la PR

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T401 Che cosa comporta `review-pr6-seconda/` in `main`, e alternative | ✅ | 119 file su 163, 964 KB; in `main` lo SPOILER va contro `CLAUDE.md:109` e `.claude/rules/networking.md:20`; quattro alternative, due provate su una copia locale; proposta: togliere la cartella con un commit e fare il merge «squash» (0 commit della review nella storia di `main`, `rete-test` passa). Decisione dell'utente (D-07) | `log/T401.log` |

### F8 — Sintesi

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T801 `CHECKLIST-MAC.md` | ✅ | 18 voci; tolte le voci chiuse (nome italiano del profilo, R03), aggiornate le righe; nuove: `sed` BRE di R11 (2), `QUALI` di `distruggi` dopo T02 (5); R22 e R23 con i valori visti in QEMU | `CHECKLIST-MAC.md` |
| T802 `REVIEW.md` | ✅ | verdetto: non si unisce così; si unisce dopo un commit di correzione (`banco/proposte.diff`, collaudato) e le voci 1-2 della checklist. Motivo: T02 [importante], regressione di R09. Proposta per la cartella della seconda review: toglierla e merge «squash», scelta dell'utente | `REVIEW.md` |
| T803 `banco/collaudo.sh` da stato pulito | ✅ | «COLLAUDO OK» su `pr` (31 fallite, tutte attese: 7 reperti di questa review, 24 difetti corretti della seconda) e su `proposte`; QEMU a parte in T105b | `log/T803.log`, `banco/attesi/` |
| T804 Controllo spoiler | ✅ | nessuna rivelazione in file, messaggi di commit e testo del commento: le sole occorrenze sono la topologia già pubblica nella lezione e i titoli delle sezioni dello SPOILER della seconda review | `log/T804.log` |

### F9 — Pubblicazione

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T901 Un solo commento sulla PR 6 | ✅ | pubblicato, testa ancora `6502079`: commento 7617990142 | `log/T901-commento.md` |
| T902 Su richiesta dell'utente: correzioni applicate alla PR (`860077e`, `banco/proposte.diff` senza modifiche), cartella `review-pr6-seconda/` tolta (`ac222d7`), commento aggiornato | ✅ | testa `ac222d7`, 44 file, unibile senza conflitti; sull'albero del commit le prove di questa review passano, `rete-test` e `shellcheck` puliti; contenuto della cartella identico su `review/pr6-seconda`; il commento 7617990142 riporta il verdetto nuovo: si unisce dopo le voci 1-2 della checklist, con merge «squash». I file della review descrivono `6502079` | `log/T901-commento.md` |
| T903 Su richiesta dell'utente: descrizione della PR 6 aggiornata con lo stato (le tre review, correzioni applicate, voci 1-2 della checklist, merge «squash»); testo originale lasciato sotto | ✅ | pubblicata e riletta dall'API, identica al testo scritto; controllo spoiler pulito | `log/T903-descrizione-pr.md` |
| T904 Su richiesta dell'utente: merge «squash» della PR 6 | ✅ | `99ca408` su `main`, dalla testa `ac222d7` (merge bloccato su quella testa); 44 file, +1770 −34; nessun commit di `review-pr6-seconda/` nella storia di `main`; `make rete-test` passa, `make lab-test` passa i controlli statici e si ferma al passo 5 perché qui manca `VBoxManage`, come prima del merge. Le voci 1-2 della checklist per il Mac restano da fare prima del primo `rete-crea` | `git log origin/main` |
