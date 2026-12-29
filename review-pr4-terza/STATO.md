# Terza review della PR 4: stato

- Testa esaminata: `4de1cf7` (branch `ccr-3fb0cb12-u6ejlf`). Merge provato con `main` a `3f6d1be`.
- Consegna: un commento sulla PR 4 (testo in `commento.md`) e `proposte.diff`, collaudato. Il 29 dicembre, con il via del proprietario, è stato applicato al branch della PR in tredici commit (`d437369`..`b18e3a7`): i file sono identici a quelli collaudati.
- Verdetto: si può unire dopo le correzioni dei reperti 1-5.

## Cosa c'è nella cartella

- `proposte.diff`: correzioni per tutti i reperti, da applicare su `4de1cf7` con `git apply`.
- `prove/casi/`: casi su guardia, `azzera`, `--a-secco` e sui 16 commit. `c` = commit, `g` = guardia, `r` = regressione.
- `log/`: esiti. Il suffisso `_prop` indica il kit con `proposte.diff`.
- `banco/`: macchine virtuali QEMU (Rocky 9.9 e 9.8).
- **`prove/SPOILER/`, `log/SPOILER/` e i casi con SPOILER nel nome contengono le soluzioni dei problemi.** Chi sta studiando non li apra. Lì c'è anche `diario_di_lavoro.md`, con la cronologia della review.

## Stato

- [x] Lettura del codice, poi confronto con le due review precedenti
- [x] Guardia, `azzera`, `--a-secco` (50 scenari e `azzera`)
- [x] I 16 commit, uno per uno
- [x] Correttori: 39 problemi e le pulizie di 01 e 05
- [x] Lezioni 01, 05 e 11 dall'inizio alla fine
- [x] Merge con `main`
- [x] `proposte.diff` collaudato, con regressione su otto scenari
- [x] Riavvio dopo il reperto 1 (`prove/boot_riavvio.sh`): `/boot` non montata
- [x] Commento pubblicato: https://github.com/DMGiulioRomano/formazione_sou/pull/4#issuecomment-8130649273
- [x] Correzioni applicate alla PR
- [ ] Conflitto con `main` a `ff4920b` in `studio/00-home.md` (due voci dell'elenco), indipendente dalle correzioni: da decidere
