# Collaudo della lezione 07, «Porte, TCP e UDP»

> [!WARNING]
> I file con `SPOILER` nel nome contengono la causa del guasto e le riparazioni.

Script e log delle prove della lezione `studio/lezioni/networking/07-porte-tcp-udp.md`, dal branch `feat/networking-07`. Qui non c'è niente da unire a `main`.

## Il banco

È quello del branch `review/networking-06`, esteso fino all'inizio della 07: tre VM con i sistemi veri accese da QEMU senza accelerazione hardware, un `VBoxManage` simulato, internet finto. `LAV` sceglie la cartella di lavoro, `KIT` la copia del repo da provare.

| Script | Cosa fa |
|---|---|
| `installa-deb.sh`, `prep-*.sh`, `dal-nulla.sh`, `prepara-banco.sh` | dalle immagini ufficiali alla fine della lezione 05 |
| `prepara-07.sh` | dalla fine della 05 all'inizio della 07, con i comandi della 06; lascia l'istantanea `banco-07` |
| `lez07.sh`, `giro.sh` | la lezione, con i comandi letti dal testo da `blocchi.py` |
| `istantanee.sh` | il ritorno a `inizio-07`, e lo stato finale ripreso da un'istantanea, a confronto |
| `mini.sh`, `mini-prep.sh` | una Rocky vera da sola, per provare lo script del guasto in pochi minuti |
| `SPOILER-rip07.sh` | le riparazioni del guasto, giuste e sbagliate, una dopo l'altra |
| `SPOILER-casi07.sh` | password sbagliata, interruzioni, doppio lancio, bash 3.2, stati di partenza storti, VM spente o in pausa |

