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
| `confronta.sh` | gli stessi passi in due giri, a confronto (`V=8 ./confronta.sh giro1 giro2` mostra le differenze) |
| `affermazioni.sh` | ogni esito tre volte, da connessioni nuove; gli altri `nc`; i tempi senza limite; le affermazioni del testo che i passi non provano |
| `altri.sh` | i quattro esiti dagli altri `nc` e dai programmi della Rocky |
| `fila.sh` | il sito congelato con la fila delle connessioni piena |
| `istantanee.sh` | il ritorno a `inizio-07`, e lo stato finale ripreso da un'istantanea, a confronto |
| `mini.sh`, `mini-prep.sh` | una Rocky vera da sola, per provare lo script del guasto in pochi minuti |
| `SPOILER-rip07.sh` | le riparazioni del guasto, giuste e sbagliate, una dopo l'altra |
| `SPOILER-casi07.sh` | password sbagliata, interruzioni, doppio lancio, bash 3.2, stati di partenza storti, VM spente o in pausa |

## Che cosa è stato provato

| Prova | Log |
|---|---|
| I passi 1-8 e il ritorno allo stato di partenza, due volte, con un riavvio di tutte le VM ogni volta | `giro1`, `giro2` |
| I quattro esiti, tre volte ciascuno, con `ncat` e `curl` | `affermazioni/tre.log`, `buio.log` |
| UDP: porta aperta e muta, chiusa, rifiutata dal firewall | `affermazioni/udp.log` |
| Gli stessi esiti con `nc` di OpenBSD, `nc` tradizionale, `ncat` 7.92 e 7.95, `curl` 7.76 | `affermazioni/programmi*.log`, `altri*.log` |
| Il sito congelato con la fila piena: dalla settima connessione il server tace | `affermazioni/fila.log` |
| Quanto aspettano `ncat` e `curl` senza un limite, sulla Arch e sulla Rocky | `affermazioni/senzalimite.log` |
| Il ritorno a `inizio-07`, e lo stato finale ripreso da un'istantanea | `istantanee.log` |
| Il guasto: una volta sul banco intero dopo `giro1`, poi le riparazioni giuste e sbagliate e le interruzioni su una Rocky da sola (`mini`); le VM non pronte e la connessione persa sul banco intero | `guasto/SPOILER-*.log` |

Lo stato finale della lezione è uguale a quello iniziale, anche dopo il passaggio da un'istantanea: unità, porte del firewall, rotte, nomi.

Del guasto:

- cinque riparazioni giuste diverse passano la «Verifica», subito e dopo un riavvio, e lo script riparte dopo ognuna;
- sette riparazioni sbagliate sono bocciate; due di queste solo dopo il riavvio;
- dopo ognuna lo script, rilanciato senza rimettere a posto niente, prepara il guasto o dice che cosa rifare; rifatto quello, riparte;
- password sbagliata, Ctrl+C in dieci momenti diversi, connessione SSH uccisa, due lanci insieme, VM spenta, in pausa, salvata o in avvio: la Rocky resta com'era e il messaggio dice che cosa fare.

## Tre cose sul banco

- **La Rocky si bloccava all'avvio** e `firewalld` restava spento, perché superava il suo tempo massimo. Con una CPU sola e senza accelerazione, `rep stosb` su un blocco grande teneva ferma la macchina per decine di secondi. In `VBoxManage` e `mini.sh` la CPU emulata non offre più `erms`, `fsrm`, `fzrm`, `fsrs`, `fsrc`. Chi riusa questo banco controlli `systemctl is-active firewalld` prima di cominciare: con il firewall spento il passo 3 dà un altro esito.
- **`LAV` è obbligatoria.** Senza, gli script lavoravano su una cartella vuota nella home.
- **Per far tacere una macchina non basta toglierle la strada del ritorno.** Con una rotta `blackhole` sulla Rocky verso il router smettono anche le risposte ARP, e dopo un po' il router dice da solo `No route to host`: in `altri.log` la prova «scaduta» è falsata così. Quella buona è `altri-scaduta.log`.
