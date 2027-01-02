# Collaudo della lezione 10 (IPv6)

Script e log delle prove fatte prima della pull request. Il banco è quello di `review/networking-08`, portato avanti fino all'inizio della 10. I file con `SPOILER` nel nome contengono la causa e le riparazioni del guasto.

| File | A cosa serve |
|---|---|
| `banco/dal-nulla.sh`, `banco/fino-a-10.sh` | dalle immagini ufficiali alla fine della 07, poi allo «Stato finale» della 08 |
| `banco/lez10.sh` | i passi della lezione, con i comandi letti dal testo |
| `banco/giro10.sh` | la lezione intera da `inizio-10` al ritorno, con il guasto, e il confronto dei file prima e dopo (`impronta.sh`) |
| `banco/annuncio.py` | un annuncio estraneo sulla `lan`, per vedere chi gli crede |
| `banco/esplora1.sh`, `esplora2.sh`, `esplora3.sh` | le prime osservazioni, prima di scrivere |
| `banco/SPOILER-casi10.sh` | il guasto con riparazioni giuste e sbagliate |
| `banco/SPOILER-stati10.sh` | il guasto lanciato da stati diversi del banco, con interruzioni |
| `banco/SPOILER-compat10.sh` | il guasto con la bash 3.2.57 di macOS e senza chiave SSH |
| `banco/secondo-banco.sh` | una copia del banco in parallelo, in una rete sua |
| `log/` | gli output |

Tre differenze rispetto al banco della 08:

- la scheda NAT di QEMU annuncia `fd17:625c:f037::/64`, come quella di VirtualBox, invece del prefisso predefinito di QEMU (`banco/VBoxManage`);
- il bridge dell'host passa IPv6 fra le VM solo con `net.bridge.bridge-nf-call-ip6tables=0`;
- l'host non ha IPv6, quindi dal «Mac» non parte nessun comando IPv6.

Per usarlo: `export LAV=<cartella di lavoro> KIT=<copia del repo>`, poi `banco/dal-nulla.sh` e `banco/fino-a-10.sh`.

Nei log dei casi la riga `ESITO` dà il verdetto di ogni riparazione. `log/giro1-*.log` è il primo giro, `log/giro2/` il secondo, intero.

## Il ritorno

`impronta.sh` confronta, prima e dopo la lezione, i file di `/etc`, `/root`, `/home` e `/usr/local` e i valori di `sysctl` per l'inoltro e gli annunci. In `log/giro2.log` restano due differenze:

- la copia `/root/prima-di-ipv6`, che l'impronta iniziale comprende e che il ritorno cancella;
- nel profilo `srv` della Rocky, la riga `timestamp=`, cioè l'ora dell'ultimo collegamento. Il resto del file è identico.

## Che cosa non è andato al primo colpo

- **Passo 4, `log/giro1-c.log`:** il mio script scriveva un file di regole vuoto, perché `ssh` si mangiava il testo su standard input. Corretto, e rifatto dalla copia dei file.
- **Passo 5, `log/giro1-d.log`:** la prima versione del testo non dava una durata al prefisso, e `ifdown` stampava un errore. Testo corretto, passo rifatto da capo.
- **Passo 3:** il testo diceva che `ping` senza scheda esce dalla prima rotta `fe80::/64`. Una cattura su tutte le schede ha mostrato che non esce niente. Testo corretto.
- **Passo 7:** `curl` senza opzioni passava a volte in IPv6 e a volte in IPv4. La prova adesso la fa `ncat`, che dà sempre lo stesso esito.
