# STATO — seconda review della PR 6

## Testa recensita

- PR 6 `DMGiulioRomano/formazione_sou`, da `pino/funny-bardeen-556phc` a `main`.
- Testa attesa: `7e01a60`. Testa osservata: `7e01a60f928620467503987d1a846c3110a8294c`. **Coincide.**
- Base del confronto: `main` = `6cea461`.
- Branch di lavoro: `review/pr6-seconda`, creato da `origin/main`.

## Task corrente

T003 ⏳

## Decisioni (D-nn)

- **D-02** — I commit con messaggio su più paragrafi passati via heredoc o concatenati con `&&` vengono rifiutati dal controllo automatico dei permessi. Uso `git add`, poi `git commit -m "..." -m "Claude-Session: ..."`, poi `git push`, come tre chiamate separate. Senza nome del modello, come chiede il prompt.
- **D-01** — Il branch di lavoro è `review/pr6-seconda` creato da `origin/main`, come chiede il prompt, e non il branch di sviluppo indicato dall'ambiente. Il prompt è esplicito e più recente.

## Ricostruire gli strumenti in un container nuovo

Da riempire in T003 e T004. Per ora:

1. `git fetch origin review/pr6-seconda && git checkout review/pr6-seconda`
2. Leggere solo questo file.
3. Gli strumenti stanno in `review-pr6-seconda/banco/`; i download fuori dal repo, in `/var/tmp/review-pr6-v2/`.

## Tabella dei task

Stati: vuoto = da fare, ⏳ in corso, ✅ fatto, ⏭️ saltato, ✂️ spezzato.

### F0 — Preparazione

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T001 Branch, cartella, STATO.md | ✅ | branch creato da `origin/main` e pubblicato | commit `beba27b` |
| T002 Testa, diff completo, elenco file | ✅ | testa `7e01a60` come atteso; 44 file; diff salvato | `log/T002.log` |
| T003 Strumenti della prima review + collaudo.sh vuoto | ⏳ | | |
| T004 Sorgente e manuale VirtualBox 7.2.22 | | | |

### F1 — Lettura

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T101 `lab/networking/config.sh` | | | |
| T102 `lab/networking/crea-banco.sh` | | | |
| T103 `rete.sh`: comuni, stato, avvia, spegni, nat | | | |
| T104 `rete.sh`: istantanee, pronto, guasto, distruggi, dispatch | | | |
| T105 `lab/networking/guasti/01.sh` | | | |
| T106 `lab/vm/lab.sh` e `lab/vm/config.sh` | | | |
| T107 `Makefile` | | | |
| T108 `00-percorso.md`: topologia e preparazione | | | |
| T109 `00-percorso.md`: mappa, lezioni, fonti | | | |
| T110 `01-un-cavo.md`: testa e passi 1-4 | | | |
| T111 `01-un-cavo.md`: passi 5-7 | | | |
| T112 `01-un-cavo.md`: guasto, ritorno, «Da verificare», fonti | | | |
| T113 Confronto con `review-pr6/REPERTI.md` | | | |

### F2 — Sorgente e manuale

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T201 `list vms`, `list runningvms`, `list hostonlynets` | | | |
| T202 `showvminfo --machinereadable` | | | |
| T203 `snapshot list/take/restore/delete` | | | |
| T204 `modifyvm` e `controlvm` | | | |
| T205 `hostonlynet`, `discardstate`, `clonevm`, `unregistervm --delete`, `startvm` | | | |
| T206 Sezioni del manuale citate dai testi | | | |

### F3 — Simulatore

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T301 Formati del simulatore confrontati con F2 | | | |
| T302 Estensioni del simulatore | | | |
| T303 `rete-crea` | | | |
| T304 `rete-stato`, `rete-avvia`, `rete-spegni`, `MAX_ACCESE` | | | |
| T305 `rete-nat` | | | |
| T306 `rete-pronto` | | | |
| T307 `rete-istantanea` e `rete-ripristina` | | | |
| T308 `rete-guasto` | | | |
| T309 `rete-distruggi` e le VM fuori dal banco | | | |
| T310 `lab-clona` | | | |
| T311 Le correzioni di `7e01a60` (R01-R06) | | | |

### F4 — macOS

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T401 `bash` 3.2 compilata | | | |
| T402 Il kit sotto `bash` 3.2 | | | |
| T403 `sed`, `awk`, `grep`, `make` di macOS | | | |
| T404 Percorsi con spazi e variabili vuote | | | |

### F5 — Namespace

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T501 Banco in namespace e collaudo della rete | | | |
| T502 Lezione 01, passi 1-4 | | | |
| T503 Lezione 01, passi 5-7 | | | |
| T504 Guasto, caso A | | | |
| T505 Guasto, caso B | | | |
| T506 Riparazione, Verifica, ritorno | | | |

### F6 — QEMU

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T601 Rocky 9.9: immagine, avvio, nomi schede | | | |
| T602 Rocky: preparazione del percorso | | | |
| T603 Rocky: passi 2-6 | | | |
| T604 Rocky: riavvio e attesa della rete | | | |
| T605 Arch: tentativo | | | |
| T606 Debian: tentativo | | | |

### F7 — Contorno e coerenza

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T701 Link Obsidian | | | |
| T702 Mappa, home, glossario | | | |
| T703 `CLAUDE.md`, regole, `README.md` | | | |
| T704 28 lezioni di scripting + port-scanner | | | |
| T705 Help Makefile vs `rete.sh help`; messaggi vs testi | | | |

### F8 — Sintesi

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T801 `CORREZIONI.md` | | | |
| T802 `PER-FILE.md`: kit | | | |
| T803 `PER-FILE.md`: testi e contorno | | | |
| T804 `CHECKLIST-MAC.md` | | | |
| T805 `REVIEW.md` | | | |
| T806 `collaudo.sh` da stato pulito | | | |
| T807 Controllo spoiler | | | |

### F9 — Pubblicazione

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T901 Commento sulla PR 6 | | | |
