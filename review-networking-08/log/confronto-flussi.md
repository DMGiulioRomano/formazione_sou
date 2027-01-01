# I flussi: esiti della review contro quelli dell'autore

I miei (`banco/miei-flussi.sh`, 64 righe) li ho ricavati dall'inventario della lezione e dalla issue 13, e li ho provati in tutte le fasi prima di aprire `flussi.sh` dell'autore (49 righe).

| Fase | Esito dei miei flussi sul banco |
|---|---|
| 07, prima della lezione | 61 su 64: le tre righe diverse erano errori miei (sotto) |
| fine del passo 4 | 64 su 64 |
| fine del passo 5 | 64 su 64 |
| fine del passo 7 | 64 su 64 |
| fine del passo 9 | 64 su 64 |
| dopo il riavvio (passo 10) | 64 su 64 |
| «Stato finale» da solo, su un banco fermo alla 07 | 64 su 64 |
| «Stato finale» da solo, dopo il riavvio delle tre VM | 64 su 64 |
| «Stato finale» dopo le prove per le altre issue | 64 su 64 |
| 07, dopo `NOME=inizio-08 make rete-ripristina` | 64 su 64, con le tre righe corrette |

**Le mie tre correzioni.** Alla 07 avevo previsto male tre righe, e il banco mi ha smentito:

- UDP 67 del router visto da `srv`: avevo scritto «silenzio», è `rifiutata`. `dnsmasq` tiene il socket legato a `enp0s9`, quindi da `enp0s10` non ascolta nessuno. L'autore ha `rifiutata`.
- La gestione che prova ad arrivare alla Rocky attraverso il router (80 e 22): avevo scritto «riuscita», è `scaduta` anche senza filtro. La scarta la Rocky (`rp_filter`), non il router.

**Il confronto.** Sui flussi che abbiamo provato tutti e due gli esiti coincidono, fase per fase. Solo nei miei: 443 della Rocky, 53 e 80 del router viste dalla gestione, UDP 67 dalla `lan`, 22 del router sull'indirizzo `10.0.2.15`, UDP verso internet, l'indirizzo di `enp0s3`. Solo nei suoi: UDP 5000 della Rocky dalla Arch e la gestione verso la `lan` attraverso il router, aperta fino al passo 5 e chiusa dopo. Gli esiti attesi dell'autore sono giusti.
