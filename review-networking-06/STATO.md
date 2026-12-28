# STATO della review di networking 06

- **PR:** https://github.com/DMGiulioRomano/formazione_sou/pull/22, testa recensita `b209a08`.
- **Branch della review:** `review/networking-06`, da `main`. Il branch della lezione e `main` non sono stati toccati.
- **Esito:** nel commento sulla PR.

> [!WARNING]
> I file con `SPOILER` nel nome contengono la causa del guasto e le riparazioni.

## Cosa c'è qui

- `proposte.diff`: le correzioni a lezione, note e glossario. `SPOILER-proposte-guasti.diff`: quelle a `guasti/06.sh`. Si applicano a `b209a08` con `git apply`, e anche all'unione con `main` `7cbbac4`.
- `SPOILER-reperti.md`: il dettaglio dei reperti sul guasto.
- `CHECKLIST-MAC.md`: che cosa guardare con VirtualBox vero.
- `banco/`: gli script di prova. `log/`: il risultato di ogni prova.

## Il banco

È quello dell'autore (`collaudo/networking-06`), rifatto da zero: Arch e Rocky 9.8 dalle immagini ufficiali, Debian 13.8 installata dalla netinst, poi portate alla fine della lezione 05. QEMU senza accelerazione hardware, `VBoxManage` simulato, internet finto.

| Script | Cosa prova |
|---|---|
| `lez06.sh`, `giro-review.sh` | la lezione, con i comandi letti dal testo da `blocchi.py` |
| `giro-bloccato.sh`, `giro-bloccato2.sh` | i riquadri per rifare la lezione, due volte, poi la lezione senza spegnere e con `1.1.1.1` bloccato |
| `affermazioni.sh` | le frasi del testo che nessun riquadro prova |
| `istantanee.sh` | il ritorno a `inizio-06` e lo stato finale |
| `SPOILER-guasto06.sh` | le prove dell'autore sul guasto, rifatte |
| `SPOILER-guasto06-review.sh` | i casi che l'autore non ha provato |
| `mini.sh`, `mini-prep.sh` | una Rocky vera da sola, con router e DNS finti: i casi dello script in pochi minuti |
| `secondo-banco.sh`, `banco2.sh`, `in2.sh` | un secondo banco in parallelo, da una copia dei dischi |

### Il banco controllato

Gli output dell'autore sono riproducibili: i miei log coincidono con i suoi. I difetti trovati nel banco, che non sono difetti della lezione:

1. **Il caso `doppio` guardava la cosa sbagliata.** Dopo i due lanci insieme ne faceva un terzo, e controllava solo quello. Così il reperto 4 non si vedeva.
2. **Fra le riparazioni sbagliate mancava la più vicina a quella buona**, e fra gli stati di partenza la lezione interrotta a metà del passo 7: sono i reperti 1 e 3.
3. **Gira solo sulla macchina dell'autore.** Percorsi fissi della sua sessione in `amb.sh`, `prep-disco.sh`, `internet.sh`, `internet.py`, `VBoxManage`, `kit.sh` e `ssh-conferma.exp`. Qui passano tutti da `LAV`.
4. **`secondo-banco.sh` non partiva più**: percorsi vecchi e una variabile che `VBoxManage` non legge. Riscritto. Attenzione: `VBoxManage` sul secondo banco va lanciato solo da dentro, con `in2.sh`. Da fuori non ne vede i processi, segna spente le VM accese e toglie le schede virtuali con lo stesso nome, che sono quelle del primo banco. A me è successo a metà del passo 7 del secondo giro: i log interrotti sono in `log/giro2/interrotto/`, e i passi dal 6 in poi li ho rifatti.
5. **`mostra` nasconde righe della cattura** (le risposte `NXDomain` del DNS del NAT e le domande dell'orologio) senza dirlo nei log. Chi confronta la cattura con il testo deve saperlo.
6. **Il NAT non annuncia un DNS IPv6**, cosa che VirtualBox può fare: è il reperto 5. `affermazioni.sh dns6` lo accende.

Limiti che restano, ereditati dalla 05: `savestate` non conserva la memoria della VM, SSH non controlla le chiavi degli host, la Arch si apre come root da SSH invece che con `su -`.

## Avanzamento

- [x] Lettura di issue #9 e #11, regole, lezione 05, lezione 06, kit
- [x] Script del guasto su una Rocky vera, da sola: casi non provati dall'autore
- [x] Banco intero fino alla fine della lezione 05
- [x] Lezione rifatta da studente, con il riavvio delle VM
- [x] Lezione rifatta senza spegnere, con `1.1.1.1` bloccato
- [x] Guasto sul banco intero, con lo script della PR e con quello corretto
- [x] Fatti su RFC, manuali e sorgenti
- [x] Confronto con «Da verificare al primo giro» e con i log dell'autore
- [x] Ritorno a `inizio-06` e stato finale da un'istantanea
- [x] Commento sulla PR
