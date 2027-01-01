# STATO della review di networking 08

- **PR:** https://github.com/DMGiulioRomano/formazione_sou/pull/25, testa recensita `5a04f59`.
- **Branch della review:** `review/networking-08`, da `main`. Il branch della lezione e `main` non sono stati toccati.
- **Esito:** nel commento sulla PR.

> [!WARNING]
> I file con `SPOILER` nel nome contengono la causa del guasto e le riparazioni.

## Cosa c'è qui

- `proposte.diff`: le correzioni alla lezione. `SPOILER-proposte-guasti.diff`: quella a `guasti/08.sh`. Si applicano a `5a04f59` con `git apply`.
- `SPOILER-reperti.md`: il dettaglio dei reperti sul guasto.
- `CHECKLIST-MAC.md`: che cosa guardare con VirtualBox vero.
- `banco/`: gli script di prova. `log/`: il risultato di ogni prova.

## Il banco

È quello di `collaudo-networking-08/banco/`, rifatto da zero con `dal-nulla.sh` fino alla fine della lezione 07: Arch e Rocky 9.8 dalle immagini ufficiali (somme controllate), Debian 13.8 installata dalla netinst. QEMU senza accelerazione hardware, `VBoxManage` simulato, internet finto. Prima di cominciare `firewalld` sulla Rocky era attivo (`log/firewalld-prima.log`).

Che cosa ho cambiato rispetto al banco dell'autore:

- **L'ora.** `ora.py` e `internet.sh` rispondono anche ai server NTP che Arch e Rocky interrogano da sole. Senza, `chronyd` tace e i contatori dei passi 5 e 8 sembrano più puliti di come saranno.
- **IPv6 fra le VM.** Non passava nemmeno senza regole, come dice il README del collaudo: il kernel del container non ha IPv6, e il suo `br_netfilter` scarta tutto. Con `net.bridge.bridge-nf-call-ip6tables=0` passa (`secondo-banco.sh`). Serve a chi collauda la issue 15.

| Script della review | Cosa prova |
|---|---|
| `miei-flussi.sh` | 64 flussi ricavati dall'inventario e dalla issue 13 prima di aprire `flussi.sh` |
| `miei-passi.sh` | la lezione, con i comandi letti dal testo da `blocchi.py`; dopo ogni passo i miei flussi |
| `mie-affermazioni.sh` | le frasi del testo che nessun riquadro prova |
| `stato-finale-corretto.sh` | il reperto 1: `prove.sh` prima e dopo il riquadro a cui rimanda la correzione |
| `passo9-tardi.sh` | il passo 9 di chi lascia scadere i tre minuti |
| `compat.sh`, `SPOILER-compat2.sh`, `v6.sh` | sullo «Stato finale», ciò che chiedono le issue 14, 15, 16, 17 e 19 |
| `SPOILER-miei-casi.sh` | il guasto: indizi, riparazioni giuste e sbagliate con il riavvio, rilancio |
| `SPOILER-miei-stati.sh` | gli stati del router da cui si lancia il guasto, interruzioni, password, VM non pronte, bash 3.2 |
| `SPOILER-miei-passi-a-meta.sh` | i passi 3 e 9 lasciati a metà, il rilancio dopo una regola aggiunta |

Gli altri script sono dell'autore. `LAV` è la cartella di lavoro (immagini e stato delle VM), `KIT` la copia del repo da provare.

## I log

| Log | Contenuto |
|---|---|
| `dal-nulla.log`, `prepara-banco.log`, `prep-*.log` | il banco, dalle immagini alla fine della lezione 07 |
| `firewalld-prima.log`, `indirizzi-router.log` | `firewalld` prima di cominciare; il reperto 8 |
| `giro1/00`-`09` | la lezione intera, dai riquadri del testo, con il riavvio delle tre VM |
| `giro1/17-resto.log`, `giro1/20-rifare.log` | «Tornare allo stato di partenza», il ripristino di `inizio-08` e i flussi alla 07 |
| `giro1/19-passo3-tardi.log` | il reperto 7. La riga `Invalid parameter 'reset'` è un errore dello script, poi corretto: la VM l'ho riavviata a mano |
| `confronto-flussi.md` | i miei esiti attesi contro quelli dell'autore |
| `mie-affermazioni.log`, `mie-affermazioni-2.log` | le frasi del testo che nessun riquadro prova |
| `passo9-tardi.log` | il reperto 4 |
| `solo-finale/` | lo «Stato finale» da solo su un banco fermo alla 07, prima e dopo il riavvio |
| `compat/` | le prove per le issue 14, 15, 16, 17 e 19 |
| `mermaid/` | i due schemi disegnati con tre versioni di Mermaid |
| `giro1/SPOILER-*`, `SPOILER-stati-*` | il guasto |

## Log con errori miei, lasciati per onestà

- `SPOILER-stati-2.log`: il caso `altre_forme` ha un errore di sintassi nelle mie regole, e in `SPOILER-stati-3.log` si scontra con un altro lancio. Quello buono è in `SPOILER-stati-7.log`.
- `giro1/SPOILER-13-rapide.log`: dopo `mascherato` i casi partono da un router senza firewall, perché il guasto non si era rifatto (reperto 6). `immutabile` e `collegamento` rifatti da uno stato pulito sono in `giro1/SPOILER-15-immutabile-collegamento.log`.
- `compat/15-banco-senza-ipv6.log` e `compat/17-pulizia-mancata.log`: il banco senza IPv6 e una pulizia non riuscita del mio script. Le prove buone sono accanto.
