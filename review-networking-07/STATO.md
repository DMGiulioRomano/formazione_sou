# STATO della review di networking 07

- **PR:** https://github.com/DMGiulioRomano/formazione_sou/pull/23, testa recensita `e80e11c`.
- **Branch della review:** `review/networking-07`, da `main`. Il branch della lezione e `main` non sono stati toccati.
- **Esito:** nel commento sulla PR.

> [!WARNING]
> I file con `SPOILER` nel nome contengono la causa del guasto e le riparazioni.

## Cosa c'è qui

- `proposte.diff`: le correzioni a lezione, note e glossario. `SPOILER-proposte-guasti.diff`: quelle a `guasti/07.sh`. Si applicano a `e80e11c` con `git apply`.
- `SPOILER-reperti.md`: il dettaglio dei reperti sul guasto.
- `CHECKLIST-MAC.md`: che cosa guardare con VirtualBox vero.
- `banco/`: gli script di prova. `log/`: il risultato di ogni prova.

## Il banco

È quello della review 06, rifatto da zero: Arch e Rocky 9.8 dalle immagini ufficiali (somme controllate), Debian 13.8 installata dalla netinst, poi portate alla fine della lezione 06 con i comandi delle lezioni. QEMU senza accelerazione hardware, `VBoxManage` simulato, internet finto.

| Script | Cosa prova |
|---|---|
| `lez07.sh` | la lezione, con i comandi letti dal testo da `blocchi.py` |
| `affermazioni07.sh` | le frasi del testo che nessun riquadro prova |
| `SPOILER-casi07.sh` | gli stati della Rocky da cui parte lo script del guasto |
| `SPOILER-riparazioni07.sh` | riparazioni giuste e sbagliate, con la «Verifica» prima e dopo un riavvio |
| `SPOILER-interruzioni07.sh` | password sbagliata, Ctrl+C, connessione persa, doppio lancio |
| `SPOILER-corretto07.sh` | lo script corretto, con bash 3.2 |
| `SPOILER-avvio07.sh`, `SPOILER-avvio-banco.sh` | lo script del guasto lanciato mentre la Rocky si avvia |
| `SPOILER-ultima-sbagliata.sh` | il guasto rifatto dopo l'ultima riparazione sbagliata |
| `SPOILER-banco07.sh`, `SPOILER-giro-guasto.sh` | il guasto sul banco intero: indizi, riparazioni con il riavvio delle VM, stati delle VM, poi la lezione rifatta senza ripristino e lo stato finale |
| `primo-minuto.sh` | dopo un riavvio, chi risponde prima fra SSH e il sito |
| `mini.sh`, `mini-prep.sh`, `SPOILER-m.sh` | una Rocky vera da sola, con router e DNS finti |
| `dal-nulla.sh` | il banco intero, dalle immagini alla fine della lezione 06 |

`LAV` è la cartella di lavoro (immagini e stato delle VM), `KIT` la copia del repo da provare. Senza argomenti valgono i percorsi di questa sessione.

## I log

| Log | Contenuto |
|---|---|
| `prepara-banco.log`, `prep-*.log` | il banco, dalle immagini alla fine della lezione 06 |
| `giro1.log` | la lezione 07, dalla partenza al passo 8, con due riavvii di tutte le VM |
| `giro2-senza-ripristino.log` | i passi 1, 3, 4 e 5 rifatti subito dopo il guasto, come dice «Per rifare la lezione da capo» |
| `affermazioni1.log`, `2`, `3` | le frasi del testo che nessun riquadro prova; il reperto 6 è in `affermazioni3.log` |
| `primo-minuto.log` | reperto 7: dopo un riavvio, SSH e poi il sito |
| `ritorno-inizio.log`, `stato-finale.log` | `inizio-07` dopo il guasto; lo stato finale ripreso da un'istantanea |
| `SPOILER-*.log` | il guasto |

## Difetti del mio banco

- Senza accelerazione hardware la Rocky è lenta: una volta `firewalld` ha superato i 90 secondi di systemd all'avvio ed è rimasto spento. Ho tolto alla CPU emulata `erms`, `fsrm`, `fzrm`, `fsrs` e `fsrc`, come nel banco dell'autore, e ho rifatto il giro. La prova andata male è in fondo a `SPOILER-banco-guasto1.log`: `firewalld` è `failed`.
- In `SPOILER-interruzioni.log` la prima «connessione persa» risulta diversa da prima: lo script di prova uccideva la connessione sbagliata. Rifatta in `SPOILER-rete.log`, torna tutto.
- In `SPOILER-corretto.log` un `Ctrl+C` a mezzo secondo dal lancio non è arrivato allo script, che ha finito e detto «guasto pronto», come era vero. Ripetuto quattro volte su tutti e due gli script in `SPOILER-ctrlc-presto.log`: sempre interrotti, Rocky com'era.
- In `SPOILER-avvio-corretto.log` c'è un `TIMEOUT`: è del mio `expect`, che concedeva 130 secondi allo script su una Rocky appena accesa e carica. Ora sono 300. Lo script, interrotto lì e rilanciato, ha preparato il guasto.
