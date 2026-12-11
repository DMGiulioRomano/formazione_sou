# STATO — terza review della PR 6

## Testa recensita

- PR 6 `DMGiulioRomano/formazione_sou`, da `pino/funny-bardeen-556phc` a `main`.
- Testa attesa: `6502079`. Testa osservata (API, 2026-12-11): `6502079a6a9ac80e89c92a1d11b194733b7c9328`. **Coincide.**
- Testa della seconda review: `7e01a60`. Commit di correzione sopra: `da9f32e`, `9254a06`, `0918cf4`.
- Base: `main` = `a0395d5` (avanzato dopo la seconda review, che partiva da `6cea461`).
- Branch di lavoro: `review/pr6-terza`, creato da `origin/main`.

## Task corrente

T003.

## Sospetti aperti

- **S-01** e **S-02**: ereditati dalla seconda review, da chiudere in F3.

## Azioni rifiutate

Nessuna finora.

## Decisioni (D-nn)

- **D-01** — Il branch di lavoro è `review/pr6-terza` da `origin/main`, come chiede il prompt, e non il branch di sviluppo indicato dall'ambiente. Il prompt è esplicito.
- **D-02** — Worktree in `/var/tmp/review-pr6-v3/`: `pr` (testa `6502079`) e `old` (`7e01a60`). Tutto ciò che si scarica va in `/var/tmp/review-pr6-v3/`.

## Ricostruire gli strumenti in un container nuovo

1. `git fetch origin review/pr6-terza pino/funny-bardeen-556phc && git checkout review/pr6-terza`, poi leggere solo questo file.
2. Worktree: `git worktree add /var/tmp/review-pr6-v3/pr 6502079` e `git worktree add /var/tmp/review-pr6-v3/old 7e01a60`.
3. Il resto è in T003 (si completa quando il task è chiuso).

## Tabella dei task

Stati: vuoto = da fare, ⏳ in corso, ✅ fatto, ⏭️ saltato, ✂️ spezzato.

### F0 — Preparazione

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T001 Branch, cartella, STATO.md | ✅ | branch da `origin/main` (`a0395d5`), pubblicato | commit `08b2a4f` |
| T002 Testa, diff `7e01a60..6502079` fuori dalla cartella della review, merge di prova su `main` attuale | ✅ | testa `6502079` come attesa; sopra `7e01a60` 95 commit, solo i tre di correzione toccano file fuori dalla cartella (8 file, +157 −76); `main` è avanzato di 18 commit, 4 file in comune; merge di prova pulito, nessun link `[[00-percorso` nudo dopo il merge | `log/T002.log` |
| T003 Strumenti della seconda review: pacchetti, simulatore, sorgente e manuale di VirtualBox 7.2.22 | ⏳ | | |

### F1 — I tre commit di correzione

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T101 `da9f32e`: `crea-banco.sh` (R04, R05, R16) | | | |
| T102 `da9f32e`: `rete.sh` (R06-R09, R17, R19) | | | |
| T103 `da9f32e`: `guasti/01.sh` (R10) e `lab.sh` (R11) | | | |
| T104 `9254a06`: `config.sh` e `Makefile` (R01-R03, R20) | | | |
| T105 `0918cf4`: percorso e lezione 01 (R02, R12, R14, R15, R18, R21-R23) | | | |
| T106 Regressioni: le prove della seconda review su `7e01a60` e su `6502079` a confronto | | | |
| T107 `VERIFICA-CORREZIONI.md` | | | |

### F2 — Il resto della PR

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T201 `PER-FILE.md` e «Limiti delle prove»: che cosa resta scoperto | | | |

### F3 — Sospetti aperti

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T301 S-02: `${#a[@]}` di un array vuoto con `set -u` in bash 3.2 | | | |
| T302 S-01: lock della VM dopo `controlvm poweroff` | | | |

### F4 — La cartella della seconda review dentro la PR

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T401 Che cosa comporta `review-pr6-seconda/` in `main`, e alternative | | | |

### F8 — Sintesi

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T801 `CHECKLIST-MAC.md` | | | |
| T802 `REVIEW.md` | | | |
| T803 `banco/collaudo.sh` da stato pulito | | | |
| T804 Controllo spoiler | | | |

### F9 — Pubblicazione

| Task | Stato | Esito | Evidenze |
|---|---|---|---|
| T901 Un solo commento sulla PR 6 | | | |
